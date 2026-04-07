import SwiftUI

// MARK: - Drop Typography (DM Sans primary, SF Pro system-only)

extension Font {
    // MARK: DM Sans Type Scale

    /// 32pt, SemiBold — onboarding headings, decision card title
    static let dropDisplay = Font.custom("DMSans-SemiBold", size: 32)

    /// 28pt, Medium — create input, palette title
    static let dropTitle1 = Font.custom("DMSans-Medium", size: 28)

    /// 22pt, SemiBold — section headers, card titles
    static let dropTitle2 = Font.custom("DMSans-SemiBold", size: 22)

    /// 18pt, SemiBold — tile names, sub-headers
    static let dropTitle3 = Font.custom("DMSans-SemiBold", size: 18)

    /// 16pt, Regular — body text, button labels
    static let dropBody = Font.custom("DMSans-Regular", size: 16)

    /// 14pt, Medium — chips, labels, metadata
    static let dropCallout = Font.custom("DMSans-Medium", size: 14)

    /// 12pt, Regular — timestamps, secondary info
    static let dropCaption1 = Font.custom("DMSans-Regular", size: 12)

    /// 10pt, Regular — micro-labels, counters
    static let dropCaption2 = Font.custom("DMSans-Regular", size: 10)
}

// MARK: - View Extension for Drop Typography

extension View {
    func dropTextStyle(_ style: DropTextStyle) -> some View {
        self
            .font(style.font)
            .foregroundColor(style.color)
            .tracking(style.letterSpacing)
            .lineSpacing(style.lineSpacing)
    }
}

enum DropTextStyle {
    case display
    case title1
    case title2
    case title3
    case body
    case callout
    case caption1
    case caption2

    var font: Font {
        switch self {
        case .display:  return .dropDisplay
        case .title1:   return .dropTitle1
        case .title2:   return .dropTitle2
        case .title3:   return .dropTitle3
        case .body:     return .dropBody
        case .callout:  return .dropCallout
        case .caption1: return .dropCaption1
        case .caption2: return .dropCaption2
        }
    }

    var color: Color {
        switch self {
        case .display, .title1, .title2, .title3, .body:
            return .dropTextPrimary
        case .callout, .caption1, .caption2:
            return .dropTextSecondary
        }
    }

    var letterSpacing: CGFloat {
        switch self {
        case .display, .title1, .title2, .title3: return -0.5
        default: return 0
        }
    }

    var lineSpacing: CGFloat {
        switch self {
        case .display: return 32 * 0.2
        case .title1:  return 28 * 0.25
        case .title2:  return 22 * 0.3
        case .title3:  return 18 * 0.3
        case .body:    return 16 * 0.4
        case .callout: return 14 * 0.35
        case .caption1, .caption2: return 0
        }
    }
}
