import AppKit
import SwiftUI

@main
struct StarHubApp: App {
    @NSApplicationDelegateAdaptor private var delegate: AppDelegate
    @State private var model = AppModel()

    var body: some Scene {
        // Janela única (docs/arquitetura.md, seção 4).
        Window("StarHub", id: "principal") {
            ContentView(model: model)
                .preferredColorScheme(.dark)
                .frame(minWidth: 960, minHeight: 600)
        }
        .defaultSize(width: 1440, height: 900)

        Settings {
            SettingsView(model: model)
                .preferredColorScheme(.dark)
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    /// Fechar a janela não é sair: o app continua no Dock.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }
}
