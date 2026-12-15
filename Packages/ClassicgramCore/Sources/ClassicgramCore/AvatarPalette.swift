import Foundation

public enum AvatarPalette {
    public static let plates: [UInt32] = [
        0xED650B, 0x4ABC0D, 0xFFC600, 0x2F92E9,
        0xA054FE, 0xFB2E6A, 0x06A6C8, 0xDE3F12,
    ]

    public static func slot(for userId: Int64) -> Int {
        Int(userId.magnitude % UInt64(plates.count))
    }

    public static func initials(for name: String) -> String {
        name.first.map { String($0).uppercased() } ?? "#"
    }
}
