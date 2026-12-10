import AppKit

@MainActor
package final class AppDelegate: NSObject, NSApplicationDelegate {
    package var model: AppModel?

    /// Fechar a janela não é sair: o app continua no Dock e as IAs continuam.
    package func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    package func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard let model else { return .terminateNow }
        let store = model.store
        // Sessão já encerrada ainda pode ter deixado processo: também passa pela limpeza.
        guard !store.sessions.isEmpty || model.hasUnsavedDrafts || model.pendingWork > 0 else { return .terminateNow }
        // Desligamento e fim de sessão trazem o motivo no evento: não se pergunta, para não travar.
        let systemIsQuitting = NSAppleEventManager.shared().currentAppleEvent?
            .attributeDescriptor(forKeyword: AEKeyword(kAEQuitReason)) != nil
        if !systemIsQuitting, model.hasUnsavedDrafts {
            let alert = NSAlert()
            alert.messageText = "Sair sem salvar o contexto?"
            alert.informativeText = "O texto não salvo será perdido."
            alert.addButton(withTitle: "Cancelar")
            alert.addButton(withTitle: "Sair sem salvar")
            if alert.runModal() != .alertSecondButtonReturn { return .terminateCancel }
        }
        if !systemIsQuitting, !store.running.isEmpty {
            let count = store.running.count
            let alert = NSAlert()
            alert.messageText = "Sair e encerrar \(count == 1 ? "1 sessão" : "\(count) sessões")?"
            alert.informativeText = "O trabalho em andamento para. As conversas podem ser retomadas depois."
            alert.addButton(withTitle: "Sair e encerrar")
            alert.addButton(withTitle: "Cancelar")
            if alert.runModal() != .alertFirstButtonReturn { return .terminateCancel }
        }
        Task {
            // Cada comando do git tem limite de tempo, então isto termina.
            while model.pendingWork > 0 { try? await Task.sleep(for: .milliseconds(200)) }
            await store.terminateAll()
            sender.reply(toApplicationShouldTerminate: true)
        }
        return .terminateLater
    }
}
