import Foundation

/// O `gh`, a CLI oficial do GitHub, com o login que o usuário já fez nela.
public struct GitHub: Sendable {
    public struct Failure: Error, Equatable, LocalizedError {
        public let message: String
        public var errorDescription: String? { message }
    }

    private let environment: [String: String]

    public init(environment: [String: String] = ProcessInfo.processInfo.environment) {
        var environment = environment
        // Sem perguntas: não há onde respondê-las.
        environment["GH_PROMPT_DISABLED"] = "1"
        self.environment = environment
    }

    private var executable: URL? {
        (environment["PATH"] ?? "").split(separator: ":")
            .map { ($0 as NSString).appendingPathComponent("gh") }
            .first { FileManager.default.isExecutableFile(atPath: $0) }
            .map { URL(filePath: $0) }
    }

    /// Cria o repositório **privado** e o define como `origin`. O envio fica com o Salvar sessão.
    public func createPrivateRepository(named name: String, for project: URL) async throws {
        guard let executable else {
            throw Failure(message: "O gh não está instalado. Rode `brew install gh` e depois `gh auth login`.")
        }
        guard Projects.isValid(slug: name) else { throw ProjectError.invalidSlug }
        let output = try await Command.run(
            executable,
            ["repo", "create", name, "--private", "--source", project.path(percentEncoded: false), "--remote", "origin"],
            in: project, environment: environment, timeout: .seconds(60))
        guard output.status == 0 else {
            let detail = output.stderr.trimmingCharacters(in: .whitespacesAndNewlines)
            throw Failure(message: "O GitHub não criou o repositório. \(detail)")
        }
    }
}
