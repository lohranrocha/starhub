import SwiftUI

/// Casca da janela; as telas do protótipo entram na F1-17.
struct ContentView: View {
    let model: AppModel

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
                .safeAreaInset(edge: .top, spacing: 0) { warningBanner }
        }
        .tint(Theme.accent)
    }

    /// Avisos fixos: ficam até a causa ser resolvida.
    private var warningBanner: some View {
        VStack(spacing: 0) {
            ForEach(model.warnings, id: \.self) { warning in
                Label(warning, systemImage: "exclamationmark.triangle")
                    .foregroundStyle(Theme.warning)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(10)
                    .background(Theme.chrome)
            }
        }
    }
}
