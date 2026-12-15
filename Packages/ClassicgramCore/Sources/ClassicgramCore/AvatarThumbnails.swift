import CoreGraphics
import Foundation
import ImageIO

public actor AvatarThumbnails {
    public static let shared = AvatarThumbnails()

    private static let capacity = 32
    private var images: [String: CGImage] = [:]

    public init() {}

    public func thumbnail(uniqueId: String, path: String, pixelSide: Int) -> CGImage? {
        let key = "\(uniqueId)#\(pixelSide)"
        if let cached = images[key] {
            return cached
        }
        guard let image = Self.decode(path: path, pixelSide: pixelSide) else {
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
