import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    var model: AppModel?

    /// Fechar a janela não é sair: o app continua no Dock e as IAs continuam.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard let store = model?.store, !store.running.isEmpty else { return .terminateNow }
        // Desligamento e fim de sessão trazem o motivo no evento: não se pergunta, para não travar.
        let systemIsQuitting = NSAppleEventManager.shared().currentAppleEvent?
            .attributeDescriptor(forKeyword: AEKeyword(kAEQuitReason)) != nil
        if !systemIsQuitting {
            let count = store.running.count
            let alert = NSAlert()
            alert.messageText = "Sair e encerrar \(count == 1 ? "1 IA" : "\(count) IAs")?"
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
