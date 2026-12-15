import CoreGraphics
import Foundation
import ImageIO

public final class ClassicArtCache: @unchecked Sendable {
    public static let shared = ClassicArtCache()

    private struct Key: Hashable {
        let name: String
        let maxPixelSize: Int
    }

    private let lock = NSLock()
    private var images: [Key: CGImage] = [:]

    private init() {}

    public func image(for art: ClassicArt, maxPixelSize: Int = 0) -> CGImage? {
        let key = Key(name: art.name, maxPixelSize: maxPixelSize)
        if let cached = lock.withLock({ images[key] }) {
            return cached
        }
        guard let decoded = Self.decode(art.name, maxPixelSize: maxPixelSize) else {
            return nil
        }
        lock.withLock {
            images[key] = decoded
        }
        return decoded
    }

    public func prewarm() async {
        await withTaskGroup(of: Void.self) { group in
            for art in ClassicArt.all {
                group.addTask(priority: .utility) {
                    _ = self.image(for: art)
                }
            }
        }
    }

    private static func decode(_ name: String, maxPixelSize: Int) -> CGImage? {
        guard
            let url = Bundle.module.url(forResource: name + "@2x", withExtension: "png"),
            let source = CGImageSourceCreateWithURL(url as CFURL, nil)
        else {
            return nil
        }
        var options: [CFString: Any] = [kCGImageSourceShouldCacheImmediately: true]
        if maxPixelSize > 0 {
            options[kCGImageSourceCreateThumbnailFromImageAlways] = true
            options[kCGImageSourceCreateThumbnailWithTransform] = true
            options[kCGImageSourceThumbnailMaxPixelSize] = maxPixelSize
            return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
        }
        return CGImageSourceCreateImageAtIndex(source, 0, options as CFDictionary)
    }
}
