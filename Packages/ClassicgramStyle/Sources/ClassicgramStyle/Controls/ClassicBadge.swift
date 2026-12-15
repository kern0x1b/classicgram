import SwiftUI

public struct ClassicBadge<Content: View>: View {
    private let content: Content

    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    public var body: some View {
        content
            .font(ClassicFont.badge)
            .padding(.horizontal, 5)
            .frame(minWidth: 27, minHeight: 21)
            .background {
                Image(ClassicArt.unreadBadge)
                    .resizable(capInsets: EdgeInsets(top: 10, leading: 13, bottom: 10, trailing: 13))
            }
    }
}

public struct ClassicCountBadge: View {
    private let text: String

    public init(verbatim text: String) {
        self.text = text
    }

    public var body: some View {
        ClassicBadge {
            ZStack {
                Text(verbatim: text)
                    .foregroundStyle(ClassicPalette.badgeShadow)
                    .offset(y: -1)
                Text(verbatim: text)
                    .foregroundStyle(.white)
            }
        }
    }
}
