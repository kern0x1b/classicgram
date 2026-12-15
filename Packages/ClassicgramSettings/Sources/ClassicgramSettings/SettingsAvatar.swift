import ClassicgramCore
import SwiftUI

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
            thumbnail = await AvatarThumbnails.shared.thumbnail(
                uniqueId: photo.uniqueId,
                path: photo.path,
                pixelSide: pixelSide
            )
        }
    }

    private var placeholder: some View {
        ZStack {
            Color(hex: AvatarPalette.plates[AvatarPalette.slot(for: userId)])
            Text(verbatim: AvatarPalette.initials(for: name))
                .font(.system(size: side * 0.4, weight: .bold))
                .foregroundStyle(.white)
        }
    }
}
