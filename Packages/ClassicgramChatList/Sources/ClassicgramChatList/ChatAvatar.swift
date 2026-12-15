import ClassicgramCore
import ClassicgramStyle
import SwiftUI

struct ChatAvatar: View {
    let id: Int64
    let title: String
    let photo: ChatPhoto?
    let downloadPhoto: @MainActor @Sendable (ChatPhoto) async -> Void

    @Environment(\.displayScale) private var displayScale
    @State private var thumbnail: CGImage?

    var body: some View {
        ClassicAvatar(
            side: ChatListPalette.avatarSide,
            fill: Color(hex: AvatarPalette.plates[AvatarPalette.slot(for: id)]),
            initials: AvatarPalette.initials(for: title),
            image: thumbnail
        )
        .task(id: photo) {
            await loadThumbnail()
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
        let pixelSide = Int((ChatListPalette.avatarSide * displayScale).rounded(.up))
        thumbnail = await AvatarThumbnails.shared.thumbnail(
            uniqueId: photo.uniqueId,
            path: path,
            pixelSide: pixelSide
        )
    }
}
