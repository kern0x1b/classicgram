import ImageIO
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

actor AvatarThumbnails {
    static let shared = AvatarThumbnails()

    private static let capacity = 32
    private var images: [String: CGImage] = [:]

    func thumbnail(for photo: SettingsPhoto, pixelSide: Int) -> CGImage? {
        let key = "\(photo.uniqueId)#\(pixelSide)"
        if let cached = images[key] {
            return cached
        }
        guard let image = Self.decode(path: photo.path, pixelSide: pixelSide) else {
            return nil
        }
        if images.count >= Self.capacity {
            images.removeAll()
        }
        images[key] = image
        return image
    }

    private static func decode(path: String, pixelSide: Int) -> CGImage? {
        guard let source = CGImageSourceCreateWithURL(URL(filePath: path) as CFURL, nil) else {
            return nil
        }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: pixelSide,
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }
}

struct SettingsAvatar: View {
    let userId: Int64
    let name: String
    let side: CGFloat
    let cornerRadius: CGFloat
    var photo: SettingsPhoto?

    @Environment(\.displayScale) private var displayScale
    @State private var thumbnail: CGImage?

    var body: some View {
        Group {
            if let thumbnail {
                Image(decorative: thumbnail, scale: displayScale)
                    .resizable()
                    .scaledToFill()
            } else {
                placeholder
            }
        }
        .frame(width: side, height: side)
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
        .task(id: photo) {
            guard let photo else {
                thumbnail = nil
                return
            }
            let pixelSide = Int((side * displayScale).rounded(.up))
            thumbnail = await AvatarThumbnails.shared.thumbnail(for: photo, pixelSide: pixelSide)
        }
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
