import AppKit
import SwiftUI

@main
struct StarHubApp: App {
    @NSApplicationDelegateAdaptor private var delegate: AppDelegate

    var body: some Scene {
        // Janela única (docs/arquitetura.md, seção 4).
        Window("StarHub", id: "principal") {
            ContentView()
                .preferredColorScheme(.dark)
                .frame(minWidth: 960, minHeight: 600)
        }
        .defaultSize(width: 1440, height: 900)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    /// Fechar a janela não é sair: o app continua no Dock.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }
}
