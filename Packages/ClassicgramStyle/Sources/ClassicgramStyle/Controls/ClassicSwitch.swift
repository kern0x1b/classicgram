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
                .fill(isOn ? ClassicPalette.accent : ClassicPalette.switchOff)
                .frame(width: ClassicMetrics.switchSize.width, height: ClassicMetrics.switchSize.height)
            Circle()
                .fill(.white)
                .frame(width: 27, height: 27)
                .padding(2)
                .shadow(color: .black.opacity(0.2), radius: 1, y: 1)
        }
        .animation(.easeInOut(duration: 0.15), value: isOn)
    }
}
