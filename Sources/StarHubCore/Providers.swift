import Foundation

public struct InstallHint: Equatable, Sendable {
    public let command: String
    public let docsURL: URL
    public let note: String
}

public struct Installation: Equatable, Sendable {
    public let version: String
    public let pinnedVersion: String
    public let executable: URL
    /// Login ausente ou que não usa a assinatura.
    public let loginWarning: String?

    public init(version: String, pinnedVersion: String, executable: URL, loginWarning: String?) {
        self.version = version
        self.pinnedVersion = pinnedVersion
        self.executable = executable
        self.loginWarning = loginWarning
    }

    public var matchesPin: Bool { version == pinnedVersion }

    /// Só versão mais antiga que a testada pede atenção: mais nova é o normal para quem acabou de instalar.
    public var isOutdated: Bool { version.compare(pinnedVersion, options: .numeric) == .orderedAscending }
}

public enum DetectResult: Equatable, Sendable {
    case installed(Installation)
    case missing(InstallHint)
    /// O executável existe, mas `--version` falhou.
    case failed(String, InstallHint)
}

/// O que o terminal embutido precisa para abrir uma CLI.
public struct TerminalLaunch: Equatable, Sendable {
    public let executable: URL
    public let arguments: [String]
    public let environment: [String: String]
    public let directory: URL

    public init(executable: URL, arguments: [String], environment: [String: String], directory: URL) {
        self.executable = executable
        self.arguments = arguments
        self.environment = environment
        self.directory = directory
    }

    /// Entrada na pasta e só então a CLI. O SwiftTerm ignora uma pasta que não abre.
    /// Caminho e argumentos vão como parâmetros do shell, nunca dentro do texto do comando.
    public var guarded: (executable: String, arguments: [String]) {
        ("/bin/sh", [
            "-c", #"cd -- "$1" || { echo "Akale Hub: a pasta do projeto não abriu."; exit 1; }; shift; exec "$@""#, "sh",
            directory.path(percentEncoded: false), executable.path(percentEncoded: false),
        ] + arguments)
    }
}

public protocol Provider: Sendable {
    var id: ProviderID { get }
    func detect() async -> DetectResult
    /// `prompt` é a primeira mensagem, enviada assim que a CLI abre.
    /// `readOnly` usa o modo de leitura da própria CLI, para revisar sem alterar.
    func launch(in project: URL, resume: Bool, prompt: String?, readOnly: Bool) throws -> TerminalLaunch
}

public struct ProviderMissing: Error, Equatable, LocalizedError {
    public let id: ProviderID
    public var errorDescription: String? { "\(id.displayName) não está instalado." }
}

public struct CLIProvider: Provider {
    public let id: ProviderID
    private let settings: HubConfig.Provider
    private let environment: [String: String]

    /// `environment` é o do shell do usuário.
    public init(id: ProviderID, config: HubConfig, environment: [String: String]) {
        self.id = id
        self.settings = config[id]
        self.environment = ShellEnvironment.forCLI(environment)
    }

    public var installHint: InstallHint {
        let version = settings.pinnedVersion
        return switch id {
        case .claude:
            InstallHint(
                command: "curl -fsSL https://claude.ai/install.sh | bash -s \(version)",
                docsURL: URL(string: "https://code.claude.com/docs/en/setup")!,
                note: "Depois rode `claude` uma vez para entrar com a assinatura.")
        case .codex:
            InstallHint(
                command: "npm install -g @openai/codex@\(version)",
                docsURL: URL(string: "https://developers.openai.com/codex")!,
                note: "Depois rode `codex login` e entre com o ChatGPT.")
        case .gemini:
            InstallHint(
                command: "curl -fsSL https://antigravity.google/cli/install.sh | bash",
                docsURL: URL(string: "https://antigravity.google/docs")!,
                note: "Depois rode `agy` uma vez para entrar com a conta Google.")
        }
    }

    var executable: URL? {
        let candidates: [String]
        if let command = settings.command, !command.isEmpty {
            candidates = [(command as NSString).expandingTildeInPath]
        } else {
            candidates = (environment["PATH"] ?? "").split(separator: ":")
                .map { ($0 as NSString).appendingPathComponent(id.executableName) }
        }
        return candidates
            .first { $0.hasPrefix("/") && FileManager.default.isExecutableFile(atPath: $0) }
            .map { URL(filePath: $0) }
    }

    public func detect() async -> DetectResult {
        guard let executable else { return .missing(installHint) }
        guard let output = await ask(executable, ["--version"]), output.status == 0,
              let version = output.stdout.firstMatch(of: /\d+\.\d+\.\d+/)
        else { return .failed("\(id.executableName) --version não respondeu.", installHint) }
        return .installed(Installation(
            version: String(version.output), pinnedVersion: settings.pinnedVersion,
            executable: executable, loginWarning: await loginWarning(executable)))
    }

    private func ask(_ executable: URL, _ arguments: [String]) async -> Command.Output? {
        try? await Command.run(executable, arguments, environment: environment, timeout: .seconds(10))
    }

    /// O `agy` não tem comando que informe o login.
    private func loginWarning(_ executable: URL) async -> String? {
        switch id {
        case .claude:
            guard let output = await ask(executable, ["auth", "status"]),
                  let status = try? JSONSerialization.jsonObject(with: Data(output.stdout.utf8)) as? [String: Any]
            else { return nil }
            if status["loggedIn"] as? Bool == false { return "Sem login: rode `claude` e entre com a assinatura." }
            let method = status["authMethod"] as? String
            return method == nil || method == "claude.ai" ? nil : "O login não é o da assinatura e pode cobrar por uso."
        case .codex:
            guard let output = await ask(executable, ["login", "status"]) else { return nil }
            let text = (output.stdout + output.stderr).lowercased()
            if text.contains("not logged in") { return "Sem login: rode `codex login`." }
            return text.contains("api key") ? "O login usa chave de API e pode cobrar por uso." : nil
        case .gemini:
            return nil
        }
    }

    public func launch(in project: URL, resume: Bool, prompt: String? = nil, readOnly: Bool = false) throws -> TerminalLaunch {
        guard let executable else { throw ProviderMissing(id: id) }
        let arguments: [String] = switch id {
        case .claude: resume ? ["--continue"] : []
        // Sem o servidor compartilhado, que sobreviveria ao app e se atualiza sozinho.
        // Sem a pergunta de atualização, que vem com "atualizar agora" selecionado.
        case .codex: (resume ? ["resume", "--last"] : []) + ["--no-daemon", "-c", "check_for_update_on_startup=false"]
        // O config.json já recusa modelo que não seja Gemini.
        case .gemini: ["--model", settings.model ?? "gemini-4-neon-high"] + (resume ? ["--continue"] : [])
        }
        let readOnlyFlags: [String] = switch id {
        case .claude: ["--permission-mode", "plan"]
        case .codex: ["--sandbox", "read-only"]
        case .gemini: ["--mode", "plan"]
        }
        let guardrail = readOnly ? readOnlyFlags : []
        // O texto vai como um argumento único, nunca dentro de um comando.
        let first: [String] = prompt.map { id == .gemini ? ["--prompt-interactive", $0] : [$0] } ?? []
        return TerminalLaunch(
            executable: executable, arguments: arguments + guardrail + first, environment: environment, directory: project)
    }
}
