import SwiftUI

enum SettingsPalette {
    static let rowTitle = Font.system(size: 17, weight: .bold)
    static let rowValue = Font.system(size: 16)
    static let value = Color(hex: 0x356596)
    static let destructive = Color(hex: 0xC4362F)
    static let footer = Color(hex: 0x697487)
    static let footerFont = Font.system(size: 14)
    static let profileName = Font.system(size: 19, weight: .bold)
    static let profileStatus = Font.system(size: 14)
    static let profileNameColour = Color(hex: 0x222932)
    static let profileStatusColour = Color(hex: 0x6D7D90)
    static let profileShadow = Color(hex: 0xEDF0F5).opacity(0.28)
    static let accent = Color(hex: 0x0779D0)
}

extension Color {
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
