import StarHubCore
import SwiftUI

struct SettingsView: View {
    let model: AppModel
    @State private var choosing = false

    var body: some View {
        Form {
            LabeledContent("Pasta do StarHub") {
                Text(model.root.url.path(percentEncoded: false))
                    .font(.system(.body, design: .monospaced))
                    .textSelection(.enabled)
            }
            if model.root.source == .environment {
                Text("Definida pela variável STARHUB_ROOT.")
                    .foregroundStyle(.secondary)
            } else {
                HStack {
                    Button("Escolher…") { choosing = true }
                    Button("Usar a pasta padrão") { model.chooseRoot(nil) }
                        .disabled(model.root.source == .standard)
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 520)
        .fileImporter(isPresented: $choosing, allowedContentTypes: [.folder]) { result in
            if case .success(let url) = result { model.chooseRoot(url) }
        }
        .fileDialogBrowserOptions(.includeHiddenFiles)
    }
}
