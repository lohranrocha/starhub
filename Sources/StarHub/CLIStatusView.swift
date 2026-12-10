import AppKit
import StarHubCore
import SwiftUI

/// Rodapé "CLIs no Mac" da barra lateral.
struct CLIStatusView: View {
    let model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("CLIs no Mac").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                Spacer()
                Button("Verificar de novo", systemImage: "arrow.clockwise") { Task { await model.detectCLIs() } }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.borderless)
            }
            ForEach(ProviderID.allCases, id: \.self) { id in
                CLIRow(id: id, result: model.clis[id])
            }
        }
        .padding(12)
    }
}

private struct CLIRow: View {
    let id: ProviderID
    let result: DetectResult?
    @State private var showingDetails = false

    var body: some View {
        Button { showingDetails = true } label: {
            HStack(spacing: 8) {
                Circle().fill(dot).frame(width: 7, height: 7)
                Text(id.executableName)
                Spacer()
                Text(summary).foregroundStyle(needsAttention ? Theme.warning : .secondary)
            }
            .font(.system(.callout, design: .monospaced))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(result == nil)
        .popover(isPresented: $showingDetails, arrowEdge: .trailing) { details }
    }

    private var dot: Color {
        switch id {
        case .claude: Theme.claude
        case .codex: Theme.codex
        case .gemini: Theme.gemini
        }
    }

    private var needsAttention: Bool {
        switch result {
        case .installed(let installation): !installation.matchesPin || installation.loginWarning != nil
        case .missing, .failed: true
        case nil: false
        }
    }

    private var summary: String {
        switch result {
        case .installed(let installation): installation.version
        case .missing: "ausente"
        case .failed: "erro"
        case nil: "…"
        }
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(id.displayName).font(.headline)
            switch result {
            case .installed(let installation):
                Text(installation.executable.path(percentEncoded: false)).font(.system(.callout, design: .monospaced))
                if installation.matchesPin {
                    Text("Versão \(installation.version), a testada.")
                } else {
                    Text("Instalada \(installation.version); testada \(installation.pinnedVersion). Funciona, mas pode se comportar diferente.")
                }
                if let warning = installation.loginWarning {
                    Text(warning).foregroundStyle(Theme.warning)
                }
            case .missing(let hint):
                install(hint, message: "Não encontrada. Para instalar, rode no Terminal:")
            case .failed(let message, let hint):
                install(hint, message: "\(message) Se precisar reinstalar:")
            case nil:
                EmptyView()
            }
        }
        .textSelection(.enabled)
        .padding()
        .frame(width: 360, alignment: .leading)
    }

    @ViewBuilder
    private func install(_ hint: InstallHint, message: String) -> some View {
        Text(message)
        Text(hint.command).font(.system(.callout, design: .monospaced))
        Button("Copiar comando") {
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(hint.command, forType: .string)
        }
        Text(hint.note).foregroundStyle(.secondary)
        Link("Documentação", destination: hint.docsURL)
    }
}
