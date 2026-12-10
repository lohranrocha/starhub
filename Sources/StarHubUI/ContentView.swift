import AppKit
import StarHubCore
import SwiftUI

/// Janela principal; o visual do protótipo entra na F1-17.
package struct ContentView: View {
    let model: AppModel

    package init(model: AppModel) { self.model = model }

    package var body: some View {
        @Bindable var model = model
        NavigationSplitView {
            List(selection: $model.selectedProject) {
                Section("Projetos") {
                    ForEach(model.projects) { project in
                        Label(project.name, systemImage: project.hasHub && project.isGitRepo ? "folder" : "exclamationmark.triangle")
                            .badge(model.store.sessions(of: project.url).filter(\.isRunning).count)
                            .tag(project.id)
                    }
                }
            }
            .navigationSplitViewColumnWidth(232)
            .safeAreaInset(edge: .bottom, spacing: 0) { CLIStatusView(model: model) }
            .toolbar {
                Button("Novo projeto", systemImage: "plus") { model.showingNewProject = true }
            }
        } detail: {
            detail
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Theme.background)
                .safeAreaInset(edge: .top, spacing: 0) { warningBanner }
        }
        .tint(Theme.accent)
        .sheet(isPresented: $model.showingNewProject) { NewProjectSheet(model: model) }
        // Pastas podem ter mudado enquanto o app estava em segundo plano.
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            model.refreshProjects()
        }
    }

    @ViewBuilder
    private var detail: some View {
        if let project = model.projects.first(where: { $0.id == model.selectedProject }) {
            WorkspaceView(model: model, project: project)
        } else {
            ContentUnavailableView {
                Label(model.projects.isEmpty ? "Nenhum projeto ainda" : "Escolha um projeto", systemImage: "sparkle")
            } actions: {
                Button("Novo projeto") { model.showingNewProject = true }
            }
        }
    }

    /// Avisos fixos: ficam até a causa ser resolvida.
    private var warningBanner: some View {
        VStack(spacing: 0) {
            ForEach(model.warnings, id: \.self) { warning in
                Label(warning, systemImage: "exclamationmark.triangle")
                    .foregroundStyle(Theme.warning)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(10)
                    .background(Theme.chrome)
            }
        }
    }
}
