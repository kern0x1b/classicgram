import SwiftUI

enum ChatListPalette {
    static let title = Font.system(size: 16, weight: .bold)
    static let preview = Font.system(size: 14)
    static let date = Font.system(size: 13)
    static let badge = Font.system(size: 14, weight: .bold)

    static let titleColour = Color(hex: 0x111111)
    static let secretColour = Color(hex: 0x229A0A)
    static let previewColour = Color(hex: 0x888888)
    static let dateColour = Color(hex: 0x0779D0)
    static let draftColour = Color(hex: 0xC42B1E)
    static let verifiedColour = Color(hex: 0x337ACC)
    static let onlineColour = Color(hex: 0x4CD964)
    static let badgeShadow = Color(hex: 0x8091A6)

    static let rowHeight: CGFloat = 73
    static let avatarSide: CGFloat = 56
    static let avatarRadius: CGFloat = 5
    static let badgeSize = CGSize(width: 27, height: 21)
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
