import SwiftUI

public struct ClassicSpinnerStyle: ProgressViewStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        TimelineView(.periodic(from: .now, by: 1.0 / 12.0)) { context in
            Image(ClassicArt.progress(Self.frame(at: context.date)))
                .resizable()
                .frame(width: 15, height: 15)
        }
    }

    nonisolated static func frame(at date: Date) -> Int {
        let step = Int(date.timeIntervalSinceReferenceDate * 12)
        return step % ClassicArt.progressFrameCount + 1
    }
}

public struct ClassicActionButtonStyle: ButtonStyle {
    private let isDestructive: Bool

    public init(isDestructive: Bool = false) {
        self.isDestructive = isDestructive
    }

    public func makeBody(configuration: Configuration) -> some View {
        ZStack {
            configuration.label
                .foregroundStyle(ClassicPalette.actionShadow)
                .offset(y: 1)
            configuration.label
                .foregroundStyle(isDestructive ? ClassicPalette.destructive : ClassicPalette.actionText)
        }
        .font(ClassicFont.action)
        .frame(maxWidth: .infinity)
        .frame(height: 45)
        .background {
            Image(configuration.isPressed ? ClassicArt.groupedActionButtonHighlighted : ClassicArt.groupedActionButton)
                .resizable(capInsets: EdgeInsets(top: 21, leading: 12, bottom: 21, trailing: 12))
        }
        .padding(.horizontal, ClassicMetrics.groupedInset)
        .contentShape(Rectangle())
    }
}
