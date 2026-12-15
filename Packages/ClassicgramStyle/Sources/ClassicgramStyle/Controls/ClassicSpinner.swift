import SwiftUI

public struct ClassicSpinnerStyle: ProgressViewStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        TimelineView(.periodic(from: .now, by: 1.0 / 12.0)) { context in
            Canvas { graphics, size in
                let step = Self.step(at: context.date)
                let rayLength = size.height * 0.3
                let rayWidth: CGFloat = 2.5
                for index in 0..<ClassicSpinnerStyle.rayCount {
                    let distance = (index - step + ClassicSpinnerStyle.rayCount) % ClassicSpinnerStyle.rayCount
                    let alpha = 1.0 - Double(distance) / Double(ClassicSpinnerStyle.rayCount) * 0.8
                    var rays = graphics
                    rays.translateBy(x: size.width / 2, y: size.height / 2)
                    rays.rotate(by: .degrees(Double(index) * 360 / Double(ClassicSpinnerStyle.rayCount)))
                    let ray = CGRect(x: -rayWidth / 2, y: -size.height / 2, width: rayWidth, height: rayLength)
                    rays.fill(
                        Path(roundedRect: ray, cornerRadius: rayWidth / 2),
                        with: .color(ClassicPalette.spinnerRay.opacity(alpha))
                    )
                }
            }
            .frame(width: 20, height: 20)
        }
    }

    static let rayCount = 12

    nonisolated static func step(at date: Date) -> Int {
        Int(date.timeIntervalSinceReferenceDate * 12) % rayCount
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
            Image(ClassicArt(configuration.isPressed ? "GroupedActionButton_Highlighted" : "GroupedActionButton"))
                .resizable(capInsets: EdgeInsets(top: 21, leading: 12, bottom: 21, trailing: 12))
        }
        .padding(.horizontal, ClassicMetrics.groupedInset)
        .contentShape(Rectangle())
    }
}
