import AppKit
import StarHubCore
import SwiftUI

/// O rascunho fica no `AppModel`: trocar de aba ou de projeto não perde o texto.
struct ContextDraft: Equatable {
    var original: String
    var text: String
    var isDirty: Bool { text != original }
}

struct ContextEditorView: View {
    let model: AppModel
    let project: ProjectSummary
    @State private var problem: ContextSaveError?

    var body: some View {
        Group {
            if let draft = model.drafts[project.url] {
                editor(draft)
            } else {
                ContentUnavailableView("Sem hub/contexto.md", systemImage: "doc.questionmark")
            }
        }
        .task(id: project.url) { model.loadDraft(project) }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            model.loadDraft(project)
        }
        .alert(
            title, isPresented: Binding(get: { problem != nil }, set: { if !$0 { problem = nil } }), presenting: problem
        ) { problem in
            switch problem {
            case .conflict:
                Button("Recarregar do disco", role: .destructive) { model.loadDraft(project, discarding: true) }
                Button("Manter meu texto", role: .cancel) {}
            case .generatedEdited:
                Button("Sobrescrever", role: .destructive) { save(overwriteEdited: true) }
                Button("Copiar conteúdo editado") { copy(problem) }
                Button("Cancelar", role: .cancel) {}
            case .writeFailed:
                Button("OK") {}
            }
        } message: { problem in
            Text(message(problem))
        }
    }

    private func editor(_ draft: ContextDraft) -> some View {
        VStack(spacing: 0) {
            HStack {
                Text("hub/contexto.md").font(.system(.callout, design: .monospaced))
                Text(draft.isDirty ? "Não salvo" : "Salvo")
                    .foregroundStyle(draft.isDirty ? Theme.warning : .secondary)
                Spacer()
                Text("Atualiza CLAUDE.md e AGENTS.md").foregroundStyle(.secondary)
                Button("Salvar") { save() }
                    .keyboardShortcut("s")
                    .disabled(!draft.isDirty)
            }
            .controlSize(.small)
            .padding(.horizontal, 12)
            .padding(.vertical, 5)
            MarkdownEditor(text: Binding(
                get: { model.drafts[project.url]?.text ?? "" },
                set: { model.drafts[project.url]?.text = $0 }))
                .id(project.url)
        }
        .background(Theme.background)
    }

    private func save(overwriteEdited: Bool = false) {
        do {
            try model.saveDraft(project, overwriteEdited: overwriteEdited)
        } catch {
            problem = error
        }
    }

    private var title: String {
        switch problem {
        case .conflict: "O contexto mudou em disco"
        case .generatedEdited: "Arquivos gerados foram editados à mão"
        default: "Não foi possível salvar"
        }
    }

    private func message(_ problem: ContextSaveError) -> String {
        switch problem {
        case .conflict:
            "Alguém (talvez uma IA) alterou o contexto.md depois que você abriu. Nada foi gravado."
        case .generatedEdited(let files):
            "\(files.map(\.name).joined(separator: " e ")) mudou fora do StarHub. Nada foi gravado. "
                + "Para não perder, copie o conteúdo e leve o que quiser para o contexto antes de sobrescrever."
        case .writeFailed(let name):
            "Falha ao gravar \(name)."
        }
    }

    private func copy(_ problem: ContextSaveError) {
        guard case .generatedEdited(let files) = problem else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(
            files.map { "== \($0.name) ==\n\($0.content)" }.joined(separator: "\n"), forType: .string)
    }
}
