import Foundation

/// Salvar sessão: commit e push do projeto (docs/arquitetura.md, seção 6). Nunca `--force`.
public struct SessionSaver: Sendable {
    public struct ChangedFile: Equatable, Sendable, Identifiable {
        public let path: String
        /// Por que pede confirmação separada; `nil` se não pede.
        public let risk: String?
        public var id: String { path }
    }

    public struct Preview: Equatable, Sendable {
        public let branch: String
        public let files: [ChangedFile]
        public let pendingCommits: Int
        public let hasRemote: Bool

        public var riskyPaths: Set<String> { Set(files.filter { $0.risk != nil }.map(\.path)) }
    }

    public enum Commit: Equatable, Sendable {
        case committed(hash: String)
        case nothingToCommit
    }

    public enum Push: Equatable, Sendable {
        case pushed, nothingToPush, noRemote
        case failed(String)
    }

    public struct Result: Equatable, Sendable {
        public let commit: Commit
        public let push: Push

        public init(commit: Commit, push: Push) {
            self.commit = commit
            self.push = push
        }
    }

    public enum Refusal: Error, Equatable, LocalizedError {
        case notRepository, detachedHead
        case inProgress(String)
        case riskyFiles([String])

        public var errorDescription: String? {
            switch self {
            case .notRepository: "Esta pasta não é um repositório git."
            case .detachedHead: "O repositório não está em nenhuma branch."
            case .inProgress(let operation): "Há um \(operation) pela metade. Termine ou desfaça antes de salvar."
            case .riskyFiles(let paths): "Estes arquivos pedem confirmação: \(paths.joined(separator: ", "))."
            }
        }
    }

    private let git: Git
    private let sizeLimit: Int

    public init(git: Git = Git(), sizeLimit: Int = 50_000_000) {
        self.git = git
        self.sizeLimit = sizeLimit
    }

    // MARK: Antes de salvar

    public func preview(_ project: URL) async throws -> Preview {
        let gitDir = try await git.run(["rev-parse", "--absolute-git-dir"], in: project)
        let top = try await git.run(["rev-parse", "--show-prefix"], in: project)
        // Prefixo não vazio: a pasta está dentro de outro repositório, não é o dela.
        guard gitDir.status == 0, top.stdout.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw Refusal.notRepository
        }
        let folder = URL(filePath: gitDir.stdout.trimmingCharacters(in: .whitespacesAndNewlines), directoryHint: .isDirectory)
        for (marker, operation) in [
            ("MERGE_HEAD", "merge"), ("rebase-merge", "rebase"), ("rebase-apply", "rebase"),
            ("CHERRY_PICK_HEAD", "cherry-pick"), ("REVERT_HEAD", "revert"),
        ] where FileManager.default.fileExists(atPath: folder.appending(path: marker).path(percentEncoded: false)) {
            throw Refusal.inProgress(operation)
        }

        let branch = try await git.run(["symbolic-ref", "--short", "-q", "HEAD"], in: project)
        guard branch.status == 0 else { throw Refusal.detachedHead }

        // Sem `check`: ele apararia o espaço que faz parte do primeiro estado.
        let status = try await git.run(["status", "--porcelain=v1", "-z", "--untracked-files=all"], in: project)
        guard status.status == 0 else { throw GitError(message: "git status falhou: \(status.stderr)") }

        let upstream = try await git.run(["rev-parse", "--abbrev-ref", "@{upstream}"], in: project).status == 0
        let count = try await git.run(["rev-list", "--count", upstream ? "@{upstream}..HEAD" : "HEAD"], in: project)
        let hasOrigin = try await git.run(["remote", "get-url", "origin"], in: project).status == 0

        return Preview(
            branch: branch.stdout.trimmingCharacters(in: .whitespacesAndNewlines),
            files: Self.paths(fromStatus: status.stdout).map { ChangedFile(path: $0, risk: risk(of: $0, in: project)) },
            pendingCommits: Int(count.stdout.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0,
            hasRemote: upstream || hasOrigin)
    }

    static func paths(fromStatus output: String) -> [String] {
        var fields = output.split(separator: "\0").map(String.init).makeIterator()
        var paths: [String] = []
        while let field = fields.next() {
            guard field.count > 3 else { continue }
            paths.append(String(field.dropFirst(3)))
            // Renomeado ou copiado traz o nome antigo no campo seguinte.
            if field.prefix(2).contains(where: { $0 == "R" || $0 == "C" }) { _ = fields.next() }
        }
        return paths
    }

    private func risk(of path: String, in project: URL) -> String? {
        let name = (path as NSString).lastPathComponent.lowercased()
        let secret = name == ".env" || (name.hasPrefix(".env.") && name != ".env.example")
            || name.hasSuffix(".pem") || name.hasSuffix(".key") || name == "credentials.json" || name == ".npmrc"
        // Apagar um segredo do repositório não precisa de confirmação.
        guard let size = try? project.appending(path: path).resourceValues(forKeys: [.fileSizeKey]).fileSize else {
            return nil
        }
        if secret { return "pode conter senha ou chave" }
        return size > sizeLimit ? "arquivo muito grande" : nil
    }

    // MARK: Salvar

    /// `approvedRisks` são os caminhos que o usuário viu e confirmou.
    public func save(_ project: URL, message: String, approvedRisks: Set<String> = [], date: Date = .now) async throws -> Result {
        // Relido agora: uma IA pode ter criado arquivos desde que a lista foi mostrada.
        let current = try await preview(project)
        let unapproved = current.riskyPaths.subtracting(approvedRisks)
        guard unapproved.isEmpty else { throw Refusal.riskyFiles(unapproved.sorted()) }

        var commit = Commit.nothingToCommit
        if !current.files.isEmpty {
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.dateFormat = "yyyy-MM-dd HH:mm"
            let text = message.trimmingCharacters(in: .whitespacesAndNewlines)
            try await git.check(["add", "-A"], in: project)
            try await git.check(["commit", "-m", text.isEmpty ? "Salva sessão de \(formatter.string(from: date))" : text], in: project)
            commit = .committed(hash: try await git.check(["rev-parse", "--short", "HEAD"], in: project))
        }
        return Result(commit: commit, push: try await push(project, branch: current.branch, hasRemote: current.hasRemote))
    }

    private func push(_ project: URL, branch: String, hasRemote: Bool) async throws -> Push {
        guard hasRemote else { return .noRemote }
        let upstream = try await git.run(["rev-parse", "--abbrev-ref", "@{upstream}"], in: project).status == 0
        if upstream, try await git.check(["rev-list", "--count", "@{upstream}..HEAD"], in: project) == "0" {
            return .nothingToPush
        }
        let output = try await git.run(upstream ? ["push"] : ["push", "-u", "origin", branch], in: project)
        return output.status == 0 ? .pushed : .failed(Self.explain(output))
    }

    static func explain(_ output: Command.Output) -> String {
        let detail = output.stderr.trimmingCharacters(in: .whitespacesAndNewlines)
        let lower = detail.lowercased()
        let reason = if output.status == SIGTERM || output.status == SIGKILL {
            "O GitHub demorou demais para responder."
        } else if ["authentication failed", "could not read username", "permission denied", "repository not found"]
            .contains(where: lower.contains) {
            "O GitHub recusou o acesso: confira o login e o endereço do repositório."
        } else if lower.contains("[rejected]") || lower.contains("fetch first") {
            "O GitHub tem commits que não estão no Mac. É preciso trazê-los (git pull) antes."
        } else if lower.contains("could not resolve host") || lower.contains("unable to access") {
            "Sem conexão com o GitHub."
        } else {
            "O envio falhou."
        }
        return detail.isEmpty ? reason : "\(reason)\n\(detail)"
    }

    /// Define o `origin` de um projeto que ainda não tem.
    public func setRemote(_ url: String, in project: URL) async throws {
        let url = url.trimmingCharacters(in: .whitespacesAndNewlines)
        guard Projects.isValid(remote: url) else { throw ProjectError.invalidRemote }
        try await git.check(["remote", "add", "origin", url], in: project)
    }
}
