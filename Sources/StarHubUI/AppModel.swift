import Foundation
import Observation
import StarHubCore

@MainActor @Observable
package final class AppModel {
    private(set) var root: RootLocation
    private(set) var config = HubConfig()
    private(set) var warnings: [String] = []
    private(set) var projects: [ProjectSummary] = []
    var selectedProject: ProjectSummary.ID?
    package var showingNewProject = false
    private(set) var clis: [ProviderID: DetectResult] = [:]
    private var shell: Task<ShellEnvironment, Never>?
    private var environment: [String: String]?
    let store = SessionStore()
    /// Aba escolhida em cada projeto; sem entrada, a visão geral.
    var tab: [URL: WorkspaceTab] = [:]
    var drafts: [URL: ContextDraft] = [:]
    var sessionError: String?

    private let home = FileManager.default.homeDirectoryForCurrentUser
    private let processEnvironment: [String: String]
    private let loadShell: @Sendable () async -> ShellEnvironment

    /// Os parâmetros existem para os testes apontarem para uma pasta e um shell próprios.
    package init(
        processEnvironment: [String: String] = ProcessInfo.processInfo.environment,
        loadShell: @escaping @Sendable () async -> ShellEnvironment = { await ShellEnvironment.load() }
    ) {
        self.processEnvironment = processEnvironment
        self.loadShell = loadShell
        root = Self.resolveRoot(environment: processEnvironment, home: home)
        reload()
        Task { await detectCLIs() }
    }

    /// `nil` volta para a pasta padrão.
    func chooseRoot(_ url: URL?) {
        UserDefaults.standard.set(url?.path(percentEncoded: false), forKey: RootLocation.preferencesKey)
        root = Self.resolveRoot(environment: processEnvironment, home: home)
        reload()
        Task { await detectCLIs() }
    }

    func detectCLIs() async {
        // O ambiente do shell é lido uma vez e reaproveitado, inclusive pelo git.
        let loading = shell ?? Task { [loadShell] in await loadShell() }
        shell = loading
        let loaded = await loading.value
        environment = loaded.variables
        if let warning = loaded.warning, !warnings.contains(warning) { warnings.append(warning) }

        clis = [:]
        let providers = ProviderID.allCases.map { CLIProvider(id: $0, config: config, environment: loaded.variables) }
        await withTaskGroup(of: (ProviderID, DetectResult).self) { group in
            for provider in providers {
                group.addTask { (provider.id, await provider.detect()) }
            }
            for await (id, result) in group { clis[id] = result }
        }
    }

    var saver: SessionSaver {
        SessionSaver(git: environment.map { Git(environment: $0) } ?? Git())
    }

    private var catalog: Projects {
        Projects(root: root.url, git: environment.map { Git(environment: $0) } ?? Git())
    }

    func refreshProjects() {
        projects = catalog.list()
        if !projects.contains(where: { $0.id == selectedProject }) { selectedProject = nil }
    }

    func createProject(name: String, slug: String, remote: String) async throws {
        let project = try await catalog.create(name: name, slug: slug, remote: remote)
        refreshProjects()
        selectedProject = project.id
    }

    func branch(of project: ProjectSummary) async -> String? {
        await catalog.branch(of: project)
    }

    func open(_ id: ProviderID, in project: ProjectSummary, resume: Bool) {
        // Sem o ambiente do shell as CLIs ainda não foram detectadas, e o menu não as oferece.
        guard let environment else { return }
        let provider = CLIProvider(id: id, config: config, environment: environment)
        do {
            try store.open(.init(project: project.url, kind: .ai(id)), projectName: project.name, config: config) {
                try provider.launch(in: project.url, resume: resume)
            }
            tab[project.url] = .session(.ai(id))
        } catch {
            sessionError = error.localizedDescription
        }
    }

    func openShell(in project: ProjectSummary) {
        guard let environment else { return }
        do {
            try store.open(.init(project: project.url, kind: .shell), projectName: project.name, config: config) {
                SessionKind.shellLaunch(in: project.url, environment: environment)
            }
            tab[project.url] = .session(.shell)
        } catch {
            sessionError = error.localizedDescription
        }
    }

    var github: GitHub {
        environment.map { GitHub(environment: $0) } ?? GitHub()
    }

    func createRepository(_ options: RepositoryOptions, for project: ProjectSummary) async throws {
        let git = environment.map { Git(environment: $0) } ?? Git()
        let author = (try? await git.check(["config", "user.name"], in: project.url)) ?? ""
        try await github.createRepository(options, for: project.url, author: author, git: git)
    }

    func close(_ id: TerminalSession.ID) async {
        await store.close(id)
        if tab[id.project] == .session(id.kind) { tab[id.project] = nil }
    }

    var hasUnsavedDrafts: Bool { drafts.values.contains(where: \.isDirty) }

    /// Texto digitado e não salvo nunca é trocado, a não ser que o usuário peça.
    func loadDraft(_ project: ProjectSummary, discarding: Bool = false) {
        if !discarding, drafts[project.url]?.isDirty == true { return }
        drafts[project.url] = ProjectContext.read(project.url).map { ContextDraft(original: $0, text: $0) }
    }

    func saveDraft(_ project: ProjectSummary, overwriteEdited: Bool) throws(ContextSaveError) {
        guard let draft = drafts[project.url] else { return }
        try ProjectContext.save(draft.text, original: draft.original, in: project.url, overwriteEdited: overwriteEdited)
        drafts[project.url] = ContextDraft(original: draft.text, text: draft.text)
        // O título do contexto é o nome do projeto.
        refreshProjects()
    }

    private static func resolveRoot(environment: [String: String], home: URL) -> RootLocation {
        RootLocation.resolve(
            environment: environment,
            preference: UserDefaults.standard.string(forKey: RootLocation.preferencesKey),
            home: home
        )
    }

    private func reload() {
        refreshProjects()
        warnings = []
        if let service = SyncedFolder.service(containing: root.url, home: home) {
            warnings.append("A pasta do StarHub está em \(service). Escolha outra nos Ajustes (⌘,): quem sincroniza é o GitHub.")
        }
        do {
            config = try HubConfig.load(root: root.url)
        } catch {
            config = HubConfig()
            warnings.append("\(error.message) O app está usando os valores padrão e não alterou o arquivo.")
        }
    }
}
