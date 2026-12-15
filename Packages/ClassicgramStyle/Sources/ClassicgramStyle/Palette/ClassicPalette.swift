import SwiftUI

public extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: 1
        )
    }
}

public enum ClassicPalette {
    public static let accent = Color(hex: 0x0779D0)
    public static let barTitle = Color.white
    public static let barTitleShadow = Color(hex: 0x3D5C81)
    public static let barButtonShadow = Color(hex: 0x0E284D).opacity(0.4)
    public static let barButtonBlueShadow = Color(hex: 0x042651).opacity(0.3)
    public static let primaryText = Color(hex: 0x111111)
    public static let secondaryText = Color(hex: 0x888888)
    public static let valueText = Color(hex: 0x356596)
    public static let destructive = Color(hex: 0xC4362F)
    public static let groupedHairline = Color(hex: 0xDFE3E8)
    public static let footerText = Color(hex: 0x697487)
    public static let footerShadow = Color(hex: 0xDAE0E8)
    public static let actionText = Color(hex: 0x4A6587)
    public static let actionShadow = Color.white.opacity(0.45)
    public static let emptyState = Color(hex: 0x8694A4)
    public static let switchOn = Color(hex: 0x4CD964)
    public static let switchOff = Color(hex: 0xE3E3E3)
    public static let switchStroke = Color(hex: 0xA5A5A5)
    public static let switchKnobBottom = Color(hex: 0xD8D8D8)
    public static let switchLabel = Color(hex: 0x6F6F6F)
    public static let spinnerRay = Color(hex: 0x8E8E8E)
    public static let dialogScrim = Color.black.opacity(0.35)
    public static let badgeShadow = Color(hex: 0x8091A6)
    public static let onlineDot = Color(hex: 0x4CD964)
}

public enum ClassicMetrics {
    public static let barHeight: CGFloat = 44
    public static let barButtonHeight: CGFloat = 30
    public static let rowHeight: CGFloat = 44
    public static let groupedInset: CGFloat = 9
    public static let groupedLeading: CGFloat = 15
    public static let cornerRadius: CGFloat = 8
    public static let switchSize = CGSize(width: 79, height: 27)
    public static let searchHeight: CGFloat = 32
}

public enum ClassicFont {
    public static let barTitle = Font.system(size: 20, weight: .bold)
    public static let barButton = Font.system(size: 12, weight: .bold)
    public static let rowTitle = Font.system(size: 17, weight: .bold)
    public static let rowValue = Font.system(size: 16)
    public static let sectionHeader = Font.system(size: 17, weight: .bold)
    public static let footer = Font.system(size: 14)
    public static let action = Font.system(size: 17, weight: .bold)
    public static let search = Font.system(size: 15)
    public static let badge = Font.system(size: 14, weight: .bold)
    public static let caption = Font.system(size: 13)
    public static let switchLabel = Font.system(size: 13, weight: .bold)
}
