import StarHubCore
import SwiftUI

/// Cores do protótipo aprovado (docs/prototipo-marco-1.md).
enum Theme {
    static let text = Color(hex: 0xECEEF2)
    static let elevated = Color(hex: 0x22252E)
    static let background = Color(hex: 0x0E0F12)
    static let chrome = Color(hex: 0x131418)
    static let warning = Color(hex: 0xFBBF24)
    static let claude = Color(hex: 0xE07A5F)
    static let codex = Color(hex: 0x60A5FA)
    static let gemini = Color(hex: 0x34D399)
    static let accent = Color(hex: 0x8B7CF6)

    static func color(of kind: SessionKind) -> Color {
        switch kind {
        case .ai(let id): color(of: id)
        case .shell: .secondary
        }
    }

    static func color(of provider: ProviderID) -> Color {
        switch provider {
        case .claude: claude
        case .codex: codex
        case .gemini: gemini
        }
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}
