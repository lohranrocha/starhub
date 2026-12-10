import Foundation

public struct GitError: Error, Equatable, Sendable {
    public let message: String
}

/// O git do sistema, sempre com lista de argumentos e sem pedir senha.
public struct Git: Sendable {
    private let environment: [String: String]

    public init(environment: [String: String] = ProcessInfo.processInfo.environment) {
        var environment = environment
        // Variáveis herdadas que fariam o git agir em outro repositório.
        for key in ["GIT_DIR", "GIT_WORK_TREE", "GIT_INDEX_FILE"] { environment[key] = nil }
        environment["GIT_TERMINAL_PROMPT"] = "0"
        self.environment = environment
    }

    public struct Output: Sendable {
        public let status: Int32
        public let stdout: String
        public let stderr: String
    }

    public func run(_ arguments: [String], in directory: URL, timeout: Duration = .seconds(60)) async throws -> Output {
        let files = FileManager.default
        // Saída em arquivo: um pipe cheio travaria o git.
        let scratch = files.temporaryDirectory.appending(path: "starhub-git-\(UUID().uuidString)")
        try files.createDirectory(at: scratch, withIntermediateDirectories: false)
        defer { try? files.removeItem(at: scratch) }
        let out = scratch.appending(path: "out")
        let err = scratch.appending(path: "err")
        _ = files.createFile(atPath: out.path(percentEncoded: false), contents: nil)
        _ = files.createFile(atPath: err.path(percentEncoded: false), contents: nil)

        let process = Process()
        process.executableURL = URL(filePath: "/usr/bin/git")
        process.arguments = arguments
        process.currentDirectoryURL = directory
        process.environment = environment
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = try FileHandle(forWritingTo: out)
        process.standardError = try FileHandle(forWritingTo: err)

        let finished = AsyncStream<Void> { continuation in
            process.terminationHandler = { _ in continuation.finish() }
        }
        try process.run()
        let pid = process.processIdentifier
        let watchdog = Task {
            try await Task.sleep(for: timeout)
            kill(pid, SIGTERM)
        }
        for await _ in finished {}
        watchdog.cancel()

        return Output(
            status: process.terminationStatus,
            stdout: (try? String(contentsOf: out, encoding: .utf8)) ?? "",
            stderr: (try? String(contentsOf: err, encoding: .utf8)) ?? ""
        )
    }

    /// Roda e devolve a saída sem espaços nas pontas; falha vira `GitError`.
    @discardableResult
    public func check(_ arguments: [String], in directory: URL) async throws -> String {
        let output = try await run(arguments, in: directory)
        guard output.status == 0 else {
            let detail = output.stderr.trimmingCharacters(in: .whitespacesAndNewlines)
            throw GitError(message: "git \(arguments.first ?? "") falhou: \(detail)")
        }
        return output.stdout.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
