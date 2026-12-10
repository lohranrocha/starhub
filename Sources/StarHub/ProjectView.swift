import AppKit
import StarHubCore
import SwiftUI

/// Resumo do projeto aberto; abas e terminais entram na F1-09 e na F1-17.
struct ProjectView: View {
    let model: AppModel
    let project: ProjectSummary
    @State private var branch: String?

    var body: some View {
        VStack(spacing: 14) {
            Text(project.name).font(.title2.weight(.semibold))
            Text(project.url.path(percentEncoded: false))
                .font(.system(.callout, design: .monospaced))
                .foregroundStyle(.secondary)
                .textSelection(.enabled)
            if let branch {
                Label(branch, systemImage: "arrow.triangle.branch")
                    .font(.system(.callout, design: .monospaced))
            }
            if !project.hasHub { Label("Sem hub/", systemImage: "exclamationmark.triangle").foregroundStyle(Theme.warning) }
            if !project.isGitRepo { Label("Sem git", systemImage: "exclamationmark.triangle").foregroundStyle(Theme.warning) }
            Button("Mostrar no Finder") {
                NSWorkspace.shared.activateFileViewerSelecting([project.url])
            }
        }
        .padding()
        .task(id: project) { branch = await model.branch(of: project) }
    }
}
