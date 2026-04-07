import SwiftUI

// MARK: - Drop Spacing, Radii & Shadows

enum DropSpacing {
    /// 4pt — tight gaps, icon-to-label, badge padding
    static let xs: CGFloat = 4
    /// 8pt — chip gaps, inline spacing
    static let sm: CGFloat = 8
    /// 12pt — between related elements
    static let md: CGFloat = 12
    /// 16pt — card internal padding, section padding
    static let lg: CGFloat = 16
    /// 24pt — screen margins, section gaps
    static let xl: CGFloat = 24
    /// 32pt — between major sections
    static let xxl: CGFloat = 32
    /// 40pt — top breathing room, onboarding
    static let xxxl: CGFloat = 40

    /// Screen horizontal margins
    static let screenMargin: CGFloat = 24
    /// Standard top padding (below dynamic island + status bar)
    static let topBarInset: CGFloat = 56
}

enum DropRadius {
    /// 12pt — chips, tags, small buttons
    static let sm: CGFloat = 12
    /// 16pt — tiles, input fields
    static let md: CGFloat = 16
    /// 28pt — large cards, sheets
    static let lg: CGFloat = 28
    /// Full round — pills, avatars
    static func pill(height: CGFloat) -> CGFloat { height / 2 }
}

// MARK: - Shadow Modifier

struct DropShadow: ViewModifier {
    let level: Level

    enum Level {
        case sm, md, lg, xl
    }

    func body(content: Content) -> some View {
        switch level {
        case .sm:
            content.shadow(color: .black.opacity(0.06), radius: 4, x: 0, y: 2)
        case .md:
            content.shadow(color: .black.opacity(0.08), radius: 8, x: 0, y: 4)
        case .lg:
            content.shadow(color: .black.opacity(0.12), radius: 16, x: 0, y: 8)
        case .xl:
            content.shadow(color: .black.opacity(0.16), radius: 24, x: 0, y: 16)
        }
    }
}

extension View {
    func dropShadow(_ level: DropShadow.Level) -> some View {
        modifier(DropShadow(level: level))
    }
}
