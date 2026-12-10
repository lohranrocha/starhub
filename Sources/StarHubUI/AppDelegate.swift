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
        guard !store.running.isEmpty || model.hasUnsavedDrafts else { return .terminateNow }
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
        guard !store.running.isEmpty else { return .terminateNow }
        if !systemIsQuitting {
            let count = store.running.count
            let alert = NSAlert()
            alert.messageText = "Sair e encerrar \(count == 1 ? "1 sessão" : "\(count) sessões")?"
            alert.informativeText = "O trabalho em andamento para. As conversas podem ser retomadas depois."
            alert.addButton(withTitle: "Sair e encerrar")
            alert.addButton(withTitle: "Cancelar")
            if alert.runModal() != .alertFirstButtonReturn { return .terminateCancel }
        }
        Task {
            await store.terminateAll()
            sender.reply(toApplicationShouldTerminate: true)
        }
        return .terminateLater
    }
}
