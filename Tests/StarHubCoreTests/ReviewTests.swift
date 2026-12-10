import Foundation
import StarHubCore
import Testing

// Um teste para cada problema achado na revisão do Codex (F1-16).

private func temporaryFolder() throws -> URL {
    let url = FileManager.default.temporaryDirectory.appending(path: "starhub-\(UUID().uuidString)", directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    return url
}

/// Projeto com um repositório local no lugar do GitHub.
private func repository() async throws -> (root: URL, project: URL, remote: URL, git: Git) {
    let root = try temporaryFolder()
    let config = root.appending(path: "gitconfig")
    try Data("[user]\n\tname = T\n\temail = t@example.com\n[push]\n\tdefault = matching\n".utf8).write(to: config)
    var environment = ProcessInfo.processInfo.environment
    environment["GIT_CONFIG_GLOBAL"] = config.path(percentEncoded: false)
    environment["GIT_CONFIG_NOSYSTEM"] = "1"
    let git = Git(environment: environment)
    let project = try await Projects(root: root, git: git).create(name: "Um", slug: "um", remote: nil).url
    let remote = root.appending(path: "remoto.git", directoryHint: .isDirectory)
    try await git.check(["init", "--bare", "-b", "main", remote.path(percentEncoded: false)], in: root)
    try await git.check(["remote", "add", "origin", remote.path(percentEncoded: false)], in: project)
    return (root, project, remote, git)
}

@Test func segredoApagadoDepoisAindaPedeConfirmacao() async throws {
    let (root, project, remote, git) = try await repository()
    defer { try? FileManager.default.removeItem(at: root) }
    // Uma CLI commitou o token e removeu em seguida: a pasta fica limpa.
    try Data("token".utf8).write(to: project.appending(path: ".npmrc"))
    try await git.check(["add", "-A"], in: project)
    try await git.check(["commit", "-m", "com token"], in: project)
    try await git.check(["rm", "-q", ".npmrc"], in: project)
    try await git.check(["commit", "-m", "sem token"], in: project)

    let saver = SessionSaver(git: git)
    #expect(try await saver.preview(project).riskyPaths == [".npmrc"])
    await #expect(throws: SessionSaver.Refusal.riskyFiles([".npmrc"])) { try await saver.save(project, message: "") }
    #expect(try await git.run(["rev-parse", "--verify", "-q", "main"], in: remote).status != 0)
}

@Test func enviaSoABranchAtualMesmoComConfiguracaoPerigosa() async throws {
    let (root, project, remote, git) = try await repository()
    defer { try? FileManager.default.removeItem(at: root) }
    try await git.check(["config", "remote.origin.mirror", "true"], in: project)
    try await git.check(["branch", "rascunho"], in: project)
    try await git.check(["tag", "-a", "v1", "-m", "v1"], in: project)
    try await git.check(["config", "push.followTags", "true"], in: project)

    let saver = SessionSaver(git: git)
    #expect(try await saver.preview(project).destination == remote.path(percentEncoded: false))
    #expect(try await saver.save(project, message: "").push == .pushed)
    #expect(try await git.check(["for-each-ref", "--format=%(refname)"], in: remote) == "refs/heads/main")
    // O upstream fica definido, e não há nada pendente.
    #expect(try await saver.save(project, message: "").push == .nothingToPush)
}

@Test func pastaQueSumiuNaoRodaACLIEmOutroLugar() throws {
    let folder = try temporaryFolder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let launch = TerminalLaunch(
        executable: URL(filePath: "/usr/bin/touch"), arguments: ["rodou"], environment: [:],
        directory: folder.appending(path: "nao-existe"))
    let process = Process()
    process.executableURL = URL(filePath: launch.guarded.executable)
    process.arguments = launch.guarded.arguments
    process.currentDirectoryURL = folder
    process.standardOutput = FileHandle.nullDevice
    process.standardError = FileHandle.nullDevice
    try process.run()
    process.waitUntilExit()

    #expect(process.terminationStatus != 0)
    #expect(!FileManager.default.fileExists(atPath: folder.appending(path: "rodou").path(percentEncoded: false)))
}

@Test func cancelarQuemEsperaNaoDerruba() async throws {
    let task = Task {
        try await Command.run(URL(filePath: "/bin/sleep"), ["1"], environment: [:], timeout: .seconds(10))
    }
    try await Task.sleep(for: .milliseconds(100))
    task.cancel()
    #expect(try await task.value.status == 0)
}

@Test func encerraFilhoQueSobrouDepoisDaCLISair() async throws {
    // Um líder de sessão, como a CLI no terminal, que sai e deixa um filho teimoso.
    let process = Process()
    let pipe = Pipe()
    process.executableURL = URL(filePath: "/usr/bin/perl")
    process.arguments = [
        "-MPOSIX", "-e",
        "if (fork) { wait; exit } setsid; $| = 1; my $c = fork; if (!$c) { $SIG{HUP} = 'IGNORE'; close STDOUT; exec '/bin/sleep', '60' } print \"$$ $c\"; exit",
    ]
    process.standardOutput = pipe
    try process.run()
    process.waitUntilExit()
    let ids = String(decoding: pipe.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
        .split(separator: " ").compactMap { pid_t($0) }
    let (leader, child) = (try #require(ids.first), try #require(ids.last))
    try await Task.sleep(for: .milliseconds(200))
    #expect(kill(child, 0) == 0)

    await ProcessTree.terminate(leader, grace: .milliseconds(300))
    try await Task.sleep(for: .milliseconds(200))
    #expect(kill(child, 0) != 0)
}

@Test func falhaNumGeradoDeixaSalvarDeNovo() async throws {
    let (root, project, _, _) = try await repository()
    defer { try? FileManager.default.removeItem(at: root) }
    let original = try #require(ProjectContext.read(project))
    // Um gerado impossível de gravar.
    let agents = project.appending(path: "AGENTS.md")
    try FileManager.default.removeItem(at: agents)
    try FileManager.default.createDirectory(at: agents, withIntermediateDirectories: false)
    try Data().write(to: agents.appending(path: "x"))

    #expect(throws: ContextSaveError.writeFailed("AGENTS.md")) {
        try ProjectContext.save("# Novo\n", original: original, in: project, overwriteEdited: true)
    }
    #expect(ProjectContext.read(project) == original)

    try FileManager.default.removeItem(at: agents)
    try ProjectContext.save("# Novo\n", original: original, in: project)
    #expect(ProjectContext.read(project) == "# Novo\n")
}
