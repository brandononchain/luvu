import SwiftUI

enum LuvuTheme {
    // Locked brand palette
    static let ivory = Color(hex: 0xFCF9F4)
    static let oat = Color(hex: 0xEADFD4)
    static let dustyRose = Color(hex: 0xDDA7A3)
    static let mauve = Color(hex: 0xB7908F)
    static let sage = Color(hex: 0xA7B29B)
    static let cocoa = Color(hex: 0x5C3E3A)

    // Semantic aliases
    static let background = ivory
    static let surface = Color.white.opacity(0.92)
    static let surfaceWarm = oat.opacity(0.62)
    static let textPrimary = cocoa
    static let textSecondary = cocoa.opacity(0.62)
    static let primaryAction = cocoa
    static let primaryAccent = dustyRose
    static let success = sage

    // Compatibility while the M1 views migrate.
    static let cream = ivory
    static let paper = surface
    static let ink = cocoa
    static let muted = textSecondary
    static let blush = dustyRose.opacity(0.34)
    static let peach = oat
    static let lavender = mauve.opacity(0.22)
    static let butter = oat.opacity(0.72)

    static let radius: CGFloat = 22
    static let compactRadius: CGFloat = 16
}

private extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255.0,
            green: Double((hex >> 8) & 0xFF) / 255.0,
            blue: Double(hex & 0xFF) / 255.0
        )
    }
}
