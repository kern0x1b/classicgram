import ClassicgramCore
import SwiftUI

struct ChatAvatar: View {
    let id: Int64
    let title: String
    let photo: ChatPhoto?
    let downloadPhoto: @MainActor @Sendable (ChatPhoto) async -> Void

    @Environment(\.displayScale) private var displayScale
    @State private var thumbnail: CGImage?

    private let side = ChatListPalette.avatarSide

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
        .clipShape(RoundedRectangle(cornerRadius: ChatListPalette.avatarRadius))
        .task(id: photo) {
            await loadThumbnail()
        }
    }

    private var placeholder: some View {
        ZStack {
            Color(hex: AvatarPalette.plates[AvatarPalette.slot(for: id)])
            Text(verbatim: AvatarPalette.initials(for: title))
                .font(.system(size: side * 0.4, weight: .bold))
                .foregroundStyle(.white)
        }
    }

    private func loadThumbnail() async {
        guard let photo else {
            thumbnail = nil
            return
        }
        guard let path = photo.path else {
            await downloadPhoto(photo)
            return
        }
        let pixelSide = Int((side * displayScale).rounded(.up))
        thumbnail = await AvatarThumbnails.shared.thumbnail(
            uniqueId: photo.uniqueId,
            path: path,
            pixelSide: pixelSide
        )
    }
}
