import SwiftUI

enum AvatarPalette {
    static let plates: [UInt32] = [
        0xED650B, 0x4ABC0D, 0xFFC600, 0x2F92E9,
        0xA054FE, 0xFB2E6A, 0x06A6C8, 0xDE3F12,
    ]

    static func slot(for userId: Int64) -> Int {
        Int(userId.magnitude % UInt64(plates.count))
    }

    static func plate(for userId: Int64) -> Color {
        Color(hex: plates[slot(for: userId)])
    }

    static func initials(for name: String) -> String {
        name.first.map { String($0).uppercased() } ?? "#"
    }
}

struct SettingsAvatar: View {
    let userId: Int64
    let name: String
    let side: CGFloat
    let cornerRadius: CGFloat
    var photoURL: URL?

    var body: some View {
        Group {
            if let photoURL {
                AsyncImage(url: photoURL) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    placeholder
                }
            } else {
                placeholder
            }
        }
        .frame(width: side, height: side)
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
    }

    private var placeholder: some View {
        ZStack {
            AvatarPalette.plate(for: userId)
            Text(verbatim: AvatarPalette.initials(for: name))
                .font(.system(size: side * 0.4, weight: .bold))
                .foregroundStyle(.white)
        }
    }
}
