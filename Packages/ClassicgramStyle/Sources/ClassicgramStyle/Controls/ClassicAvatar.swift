import SwiftUI

public struct ClassicAvatar: View {
    public let side: CGFloat
    public let fill: Color
    public let initials: String
    public let image: CGImage?

    @Environment(\.displayScale) private var displayScale

    public init(side: CGFloat, fill: Color, initials: String, image: CGImage? = nil) {
        self.side = side
        self.fill = fill
        self.initials = initials
        self.image = image
    }

    public nonisolated static func cornerRadius(forSide side: CGFloat) -> CGFloat {
        switch side {
        case 70: 9
        case 56: 5
        case 40: 4
        case 30: 3
        default: (side * 0.09).rounded()
        }
    }

    public var body: some View {
        Group {
            if let image {
                Image(decorative: image, scale: displayScale)
                    .resizable()
                    .scaledToFill()
            } else {
                ZStack {
                    fill
                    Text(verbatim: initials)
                        .font(.system(size: side * 0.4, weight: .bold))
                        .foregroundStyle(.white)
                }
            }
        }
        .frame(width: side, height: side)
        .clipShape(RoundedRectangle(cornerRadius: Self.cornerRadius(forSide: side)))
    }
}
