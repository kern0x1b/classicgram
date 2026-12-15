import ClassicgramCore
import ClassicgramStyle
import SwiftUI

struct SettingsAvatar: View {
    let userId: Int64
    let name: String
    let side: CGFloat
    var photo: SettingsPhoto?

    @Environment(\.displayScale) private var displayScale
    @State private var thumbnail: CGImage?

    var body: some View {
        ClassicAvatar(
            side: side,
            fill: Color(hex: AvatarPalette.plates[AvatarPalette.slot(for: userId)]),
            initials: AvatarPalette.initials(for: name),
            image: thumbnail
        )
        .task(id: photo) {
            guard let photo else {
                thumbnail = nil
                return
            }
            let pixelSide = Int((side * displayScale).rounded(.up))
            thumbnail = await AvatarThumbnails.shared.thumbnail(
                uniqueId: photo.uniqueId,
                path: photo.path,
                pixelSide: pixelSide
            )
        }
    }
}
