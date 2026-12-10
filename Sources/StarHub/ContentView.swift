import SwiftUI

/// Casca da janela; as telas do protótipo entram na F1-17.
struct ContentView: View {
    var body: some View {
        NavigationSplitView {
            List {
                Section("Projetos") {}
            }
            .navigationSplitViewColumnWidth(232)
        } detail: {
            ContentUnavailableView("Nenhum projeto ainda", systemImage: "sparkle")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Theme.background)
        }
        .tint(Theme.accent)
    }
}
