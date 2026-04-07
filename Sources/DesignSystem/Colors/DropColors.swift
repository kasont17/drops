import SwiftUI

// MARK: - Drop Color System (Light Mode Only)

extension Color {
    // MARK: Core
    static let dropBackground = Color(hex: "F2F2F2")
    static let dropSurface = Color.white
    static let dropSurfaceDark = Color(hex: "262637")
    static let dropDivider = Color(hex: "E5E5E5")

    // MARK: Text
    static let dropTextPrimary = Color(hex: "262637")
    static let dropTextSecondary = Color(hex: "AEAEAE")
    static let dropTextOnDark = Color.white

    // MARK: Accent
    static let dropAccentStart = Color(hex: "0050C8")
    static let dropAccentEnd = Color(hex: "1D6EE9")
    static let dropAccentSolid = Color(hex: "1D6EE9")
    static let dropPurple = Color(hex: "7B61FF")

    // MARK: System
    static let dropSuccess = Color(hex: "34C759")
    static let dropWarning = Color(hex: "FF9500")
    static let dropError = Color(hex: "FF3B30")
    static let dropPresenceGreen = Color(hex: "30D158")
}

// MARK: - Gradients

extension LinearGradient {
    static let dropPrimary = LinearGradient(
        colors: [Color.dropAccentStart, Color.dropAccentEnd],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let dropAI = LinearGradient(
        colors: [Color.dropPurple, Color.dropAccentEnd],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let dropCelebration = LinearGradient(
        colors: [Color.dropAccentEnd, Color.dropPurple, Color(hex: "FF6B9D")],
        startPoint: .leading,
        endPoint: .trailing
    )

    static let dropShimmer = LinearGradient(
        colors: [
            Color.dropAccentStart,
            Color.dropAccentEnd,
            Color.dropPurple,
            Color.dropAccentEnd,
            Color.dropAccentStart
        ],
        startPoint: .leading,
        endPoint: .trailing
    )
}

// MARK: - Hex Initializer

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}
