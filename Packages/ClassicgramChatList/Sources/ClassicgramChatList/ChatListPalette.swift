import SwiftUI

enum ChatListPalette {
    static let title = Font.system(size: 16, weight: .bold)
    static let preview = Font.system(size: 14)
    static let date = Font.system(size: 13)

    static let titleColour = Color(hex: 0x111111)
    static let secretColour = Color(hex: 0x229A0A)
    static let previewColour = Color(hex: 0x888888)
    static let dateColour = Color(hex: 0x337ACC)
    static let draftColour = Color(hex: 0xC42B1E)
    static let verifiedColour = Color(hex: 0x337ACC)

    static let rowHeight: CGFloat = 73
    static let avatarSide: CGFloat = 56
}
