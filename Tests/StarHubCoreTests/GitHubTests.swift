import Foundation
import StarHubCore
import Testing

/// Um `gh` falso que anota o que recebeu.
private func fakeGH(_ body: String) throws -> (folder: URL, github: GitHub) {
    let folder = FileManager.default.temporaryDirectory.appending(path: "starhub-\(UUID().uuidString)", directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let url = folder.appending(path: "gh")
    try Data("#!/bin/sh\n\(body)\n".utf8).write(to: url)
    try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: url.path(percentEncoded: false))
    return (folder, GitHub(environment: ["PATH": folder.path(percentEncoded: false)]))
}

@Test func criaSempreRepositorioPrivado() async throws {
    let (folder, github) = try fakeGH(#"echo "$@" > args"#)
    defer { try? FileManager.default.removeItem(at: folder) }

    try await github.createPrivateRepository(named: "meu-projeto", for: folder)

    let arguments = try String(contentsOf: folder.appending(path: "args"), encoding: .utf8)
    #expect(arguments.hasPrefix("repo create meu-projeto --private --source "))
    #expect(!arguments.contains("--public"))
}

@Test func mostraOMotivoQuandoOGitHubRecusa() async throws {
    let (folder, github) = try fakeGH("echo 'Name already exists' >&2; exit 1")
    defer { try? FileManager.default.removeItem(at: folder) }

    let error = await #expect(throws: GitHub.Failure.self) {
        try await github.createPrivateRepository(named: "um", for: folder)
    }
    #expect(error?.message.contains("Name already exists") == true)
}

@Test func terminalComumAbreSemChaveDeAPI() {
    let launch = SessionKind.shellLaunch(
        in: URL(filePath: "/tmp/p"), environment: ["SHELL": "/bin/zsh", "OPENAI_API_KEY": "segredo"])
    #expect(launch.arguments == ["-l"])
    #expect(launch.environment["OPENAI_API_KEY"] == nil)
}
