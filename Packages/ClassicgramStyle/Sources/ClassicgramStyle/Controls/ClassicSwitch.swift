import SwiftUI

public struct ClassicSwitchStyle: ToggleStyle {
    private let position: ClassicRowPosition

    public init(position: ClassicRowPosition = .middle) {
        self.position = position
    }

    public func makeBody(configuration: Configuration) -> some View {
        Button {
            configuration.isOn.toggle()
        } label: {
            HStack(spacing: 8) {
                configuration.label
                    .font(ClassicFont.rowTitle)
                    .foregroundStyle(ClassicPalette.primaryText)
                Spacer(minLength: 8)
                ClassicSwitchKnob(isOn: configuration.isOn)
            }
        }
        .buttonStyle(ClassicRowButtonStyle(position: position))
    }
}

struct ClassicSwitchKnob: View {
    let isOn: Bool

    var body: some View {
        ZStack(alignment: isOn ? .trailing : .leading) {
            Capsule()
                .fill(isOn ? ClassicPalette.switchOn : ClassicPalette.switchOff)
                .overlay {
                    Capsule().stroke(ClassicPalette.switchStroke, lineWidth: 1)
                }
            HStack {
                Text(verbatim: "ON")
                Spacer(minLength: 0)
                Text(verbatim: "OFF")
            }
            .font(ClassicFont.switchLabel)
            .foregroundStyle(ClassicPalette.switchLabel)
            .padding(.horizontal, 7)
            Circle()
                .fill(
                    LinearGradient(
                        colors: [.white, ClassicPalette.switchKnobBottom],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .overlay {
                    Circle().stroke(ClassicPalette.switchStroke, lineWidth: 0.5)
                }
                .frame(width: 27, height: 27)
                .padding(.horizontal, 2)
                .shadow(color: .black.opacity(0.25), radius: 1, y: 1)
        }
        .frame(width: ClassicMetrics.switchSize.width, height: ClassicMetrics.switchSize.height)
        .animation(.easeInOut(duration: 0.15), value: isOn)
    }
}
