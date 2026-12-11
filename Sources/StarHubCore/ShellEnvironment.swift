import Foundation

/// Um app aberto pelo Dock não recebe o `PATH` do terminal (docs/arquitetura.md, seção 3).
public struct ShellEnvironment: Sendable {
    public let variables: [String: String]
    public let warning: String?

    public init(variables: [String: String], warning: String?) {
        self.variables = variables
        self.warning = warning
    }

    private static let marker = "__STARHUB_ENV__"

    public static func load(
        base: [String: String] = ProcessInfo.processInfo.environment, timeout: Duration = .seconds(5)
    ) async -> ShellEnvironment {
        let shell = URL(filePath: base["SHELL"] ?? "/bin/zsh")
        let script = "echo \(marker); /usr/bin/env -0; echo \(marker)"
        for flags in ["-ilc", "-lc"] {
            if let output = try? await Command.run(shell, [flags, script], environment: base, timeout: timeout),
               let variables = parse(output.stdout) {
                return ShellEnvironment(variables: variables, warning: nil)
            }
        }
        let home = base["HOME"] ?? NSHomeDirectory()
        var variables = base
        variables["PATH"] = ["\(home)/.local/bin", "/opt/homebrew/bin", "/usr/local/bin", base["PATH"] ?? "/usr/bin:/bin"]
            .joined(separator: ":")
        return ShellEnvironment(
            variables: variables,
            warning: "Não consegui ler o ambiente do terminal; procurando as CLIs só nos lugares comuns.")
    }

    /// Só o que está entre os marcadores: o shell pode imprimir mensagens antes e depois.
    static func parse(_ output: String) -> [String: String]? {
        let parts = output.components(separatedBy: marker + "\n")
        guard parts.count >= 3 else { return nil }
        var variables: [String: String] = [:]
        for entry in parts[1].split(separator: "\0") {
            guard let equals = entry.firstIndex(of: "=") else { continue }
            variables[String(entry[..<equals])] = String(entry[entry.index(after: equals)...])
        }
        return variables["PATH"] == nil ? nil : variables
    }

    /// Variáveis que fariam uma CLI cobrar por token em vez de usar a assinatura.
    public static let billingKeys = [
        "ANTHROPIC_API_KEY", "ANTHROPIC_AUTH_TOKEN", "ANTHROPIC_BASE_URL", "OPENAI_API_KEY", "OPENAI_BASE_URL",
        "CODEX_API_KEY", "GEMINI_API_KEY", "GOOGLE_API_KEY", "GOOGLE_GENAI_USE_VERTEXAI", "GOOGLE_CLOUD_PROJECT",
        "CLAUDE_CODE_USE_BEDROCK", "CLAUDE_CODE_USE_VERTEX",
    ]

    /// Marcas de uma sessão do Claude Code em andamento. Se o Akale Hub for aberto de dentro de uma,
    /// as CLIs dele não podem se achar filhas dela.
    public static let sessionMarkers = [
        "CLAUDECODE", "CLAUDE_PID", "CLAUDE_EFFORT", "CLAUDE_CODE_ENTRYPOINT", "CLAUDE_CODE_SSE_PORT",
        "CLAUDE_CODE_SESSION_ID", "CLAUDE_CODE_CHILD_SESSION", "CLAUDE_CODE_SESSION_ATTENDED",
        "CLAUDE_CODE_MESSAGING_SOCKET", "CLAUDE_CODE_MESSAGING_TOKEN", "CLAUDE_CODE_CHILD_NOTES_DIR",
        "CLAUDE_CODE_EXECPATH",
    ]

    /// O ambiente com que uma CLI é aberta: sem chaves de API e sem atualização automática.
    public static func forCLI(_ variables: [String: String]) -> [String: String] {
        var result = variables.filter {
            !billingKeys.contains($0.key) && !sessionMarkers.contains($0.key) && !$0.key.hasPrefix("STARHUB_")
        }
        // Sem USER, o Claude Code não acha o login no chaveiro.
        if result["USER"] == nil { result["USER"] = NSUserName() }
        result["DISABLE_AUTOUPDATER"] = "1"
        result["AGY_CLI_DISABLE_AUTO_UPDATE"] = "true"
        result["TERM"] = "xterm-256color"
        result["COLORTERM"] = "truecolor"
        return result
    }
}
