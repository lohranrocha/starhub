import SwiftUI

/// Cores do protótipo aprovado (docs/prototipo-marco-1.md).
enum Theme {
    static let background = Color(hex: 0x0E0F12)
    static let chrome = Color(hex: 0x131418)
    static let warning = Color(hex: 0xFBBF24)
    static let accent = Color(hex: 0x8B7CF6)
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
