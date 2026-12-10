import AppKit
import SwiftTerm
import SwiftUI

/// Mostra o terminal da sessão escolhida. Os outros saem da tela sem mudar de tamanho.
struct TerminalContainer: NSViewRepresentable {
    let terminal: LocalProcessTerminalView

    func makeNSView(context: Context) -> Host { Host() }

    func updateNSView(_ host: Host, context: Context) { host.show(terminal) }

    final class Host: NSView {
        private weak var terminal: NSView?

        func show(_ view: NSView) {
            guard view !== terminal || view.superview !== self else { return }
            subviews.forEach { $0.removeFromSuperview() }
            terminal = view
            addSubview(view)
            needsLayout = true
            Task { @MainActor [weak view] in
                if let view { view.window?.makeFirstResponder(view) }
            }
        }

        override func layout() {
            super.layout()
            let area = bounds.insetBy(dx: 8, dy: 4)
            if area.width > 0, area.height > 0 { terminal?.frame = area }
        }
    }
}
