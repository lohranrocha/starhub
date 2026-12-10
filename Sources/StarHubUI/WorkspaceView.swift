import StarHubCore
import SwiftUI

enum WorkspaceTab: Hashable {
    case context
    case session(SessionKind)
}

/// Abas do projeto: a visão geral, o contexto e uma por sessão.
struct WorkspaceView: View {
    let model: AppModel
    let project: ProjectSummary
    @State private var closing: TerminalSession.ID?
    @State private var saving = false

    private var selected: TerminalSession? {
        guard case .session(let kind) = model.tab[project.url] else { return nil }
        return model.store.session(.init(project: project.url, kind: kind))
    }

    var body: some View {
        VStack(spacing: 0) {
            tabBar
            Divider()
            if let selected {
                sessionView(selected)
            } else if model.tab[project.url] == .context {
                ContextEditorView(model: model, project: project)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ProjectView(model: model, project: project)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .sheet(isPresented: $saving) { SaveSessionSheet(model: model, project: project) }
        .confirmationDialog(
            "Encerrar \(closing?.kind.displayName ?? "")?",
            isPresented: Binding(get: { closing != nil }, set: { if !$0 { closing = nil } }),
            presenting: closing
        ) { id in
            Button("Encerrar", role: .destructive) { Task { await model.close(id) } }
        } message: { _ in
            Text("O que estiver rodando nela para agora. A conversa de uma IA pode ser retomada com \"Continuar última\".")
        }
        .alert(
            "Não foi possível abrir",
            isPresented: Binding(get: { model.sessionError != nil }, set: { if !$0 { model.sessionError = nil } })
        ) {} message: {
            Text(model.sessionError ?? "")
        }
    }

    private var tabBar: some View {
        HStack(spacing: 6) {
            tab(selected: selected == nil && model.tab[project.url] != .context) { model.tab[project.url] = nil } label: {
                Label("Projeto", systemImage: "folder")
            }
            tab(selected: model.tab[project.url] == .context) { model.tab[project.url] = .context } label: {
                Label(model.drafts[project.url]?.isDirty == true ? "Contexto •" : "Contexto", systemImage: "doc.text")
            }
            ForEach(model.store.sessions(of: project.url)) { session in
                HStack(spacing: 2) {
                    tab(selected: session === selected) { model.tab[project.url] = .session(session.id.kind) } label: {
                        HStack(spacing: 6) {
                            Circle().fill(Theme.color(of: session.id.kind)).frame(width: 7, height: 7)
                            Text(session.id.kind.displayName)
                            if !session.isRunning { Text("encerrada").foregroundStyle(.secondary) }
                        }
                    }
                    Button("Fechar", systemImage: "xmark") { requestClose(session) }
                        .labelStyle(.iconOnly)
                        .buttonStyle(.borderless)
                }
            }
            newSessionMenu
            Spacer()
            Button("Salvar sessão", systemImage: "square.and.arrow.up") { saving = true }
                .keyboardShortcut("s", modifiers: [.command, .shift])
                .buttonStyle(.borderedProminent)
                .disabled(!project.isGitRepo)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(Theme.chrome)
    }

    private func tab(selected: Bool, action: @escaping () -> Void, @ViewBuilder label: () -> some View) -> some View {
        Button(action: action) {
            label()
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(selected ? Theme.elevated : .clear, in: .rect(cornerRadius: 7))
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    private var newSessionMenu: some View {
        Menu("Nova sessão", systemImage: "plus") {
            ForEach(ProviderID.allCases, id: \.self) { id in
                if model.store.session(.init(project: project.url, kind: .ai(id)))?.isRunning == true {
                    Button("\(id.displayName): ir para a sessão") { model.tab[project.url] = .session(.ai(id)) }
                } else if case .installed = model.clis[id] {
                    Section(id.displayName) {
                        Button("Abrir nova") { model.open(id, in: project, resume: false) }
                        Button("Continuar última conversa") { model.open(id, in: project, resume: true) }
                    }
                } else {
                    Button("\(id.displayName): ausente") {}.disabled(true)
                }
            }
            Divider()
            Button("Terminal") { model.openShell(in: project) }
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
    }

    private func sessionView(_ session: TerminalSession) -> some View {
        VStack(spacing: 0) {
            HStack {
                Text(session.isRunning ? "Rodando" : "Encerrada")
                    .foregroundStyle(session.isRunning ? Theme.gemini : Theme.warning)
                if let failure = session.failure { Text(failure).foregroundStyle(Theme.warning) }
                Spacer()
                if session.isRunning {
                    Button("Encerrar", role: .destructive) { closing = session.id }
                } else if case .ai(let id) = session.id.kind {
                    Button("Continuar última conversa") { model.open(id, in: project, resume: true) }
                } else {
                    Button("Abrir de novo") { model.openShell(in: project) }
                }
            }
            .controlSize(.small)
            .padding(.horizontal, 12)
            .padding(.vertical, 5)
            TerminalContainer(terminal: session.view)
        }
        .background(Theme.background)
    }

    private func requestClose(_ session: TerminalSession) {
        if session.isRunning {
            closing = session.id
        } else {
            Task { await model.close(session.id) }
        }
    }
}
