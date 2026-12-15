import SwiftUI

public struct ClassicSegment<Value: Hashable & Sendable>: Sendable {
    public let value: Value
    public let title: LocalizedStringResource

    public init(_ value: Value, title: LocalizedStringResource) {
        self.value = value
        self.title = title
    }
}

public struct ClassicSegmentedControl<Value: Hashable & Sendable>: View {
    private let segments: [ClassicSegment<Value>]
    @Binding private var selection: Value

    public init(segments: [ClassicSegment<Value>], selection: Binding<Value>) {
        self.segments = segments
        self._selection = selection
    }

    public var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(segments.enumerated()), id: \.offset) { index, segment in
                let isSelected = segment.value == selection
                Button {
                    selection = segment.value
                } label: {
                    Text(segment.title)
                }
                .buttonStyle(ClassicSegmentButtonStyle(position: position(index), isSelected: isSelected))
            }
        }
        .padding(.horizontal, ClassicMetrics.groupedInset)
    }

    private func position(_ index: Int) -> ClassicSegmentPosition {
        if segments.count <= 1 {
            return .single
        }
        if index == 0 {
            return .leading
        }
        if index == segments.count - 1 {
            return .trailing
        }
        return .center
    }
}

enum ClassicSegmentPosition {
    case single
    case leading
    case center
    case trailing
}

struct ClassicSegmentButtonStyle: ButtonStyle {
    let position: ClassicSegmentPosition
    let isSelected: Bool

    func makeBody(configuration: Configuration) -> some View {
        let highlighted = isSelected || configuration.isPressed
        ZStack {
            configuration.label
                .foregroundStyle(highlighted ? ClassicPalette.barButtonBlueShadow : Color.clear)
                .offset(y: -1)
            configuration.label
                .foregroundStyle(highlighted ? Color.white : ClassicPalette.accent)
        }
        .font(ClassicFont.barButton)
        .frame(maxWidth: .infinity)
        .frame(height: ClassicMetrics.barButtonHeight)
        .background {
            Image(plate(highlighted: highlighted))
                .resizable(capInsets: caps)
        }
        .contentShape(Rectangle())
    }

    private func plate(highlighted: Bool) -> ClassicArt {
        switch (position, highlighted) {
        case (.leading, false), (.single, false): .buttonGroupLeft
        case (.leading, true), (.single, true): .buttonGroupLeftHighlighted
        case (.center, false): .buttonGroupCenter
        case (.center, true): .buttonGroupCenterHighlighted
        case (.trailing, false): .buttonGroupRight
        case (.trailing, true): .buttonGroupRightHighlighted
        }
    }

    private var caps: EdgeInsets {
        switch position {
        case .single: EdgeInsets(top: 0, leading: 8, bottom: 0, trailing: 8)
        case .leading: EdgeInsets(top: 0, leading: 8, bottom: 0, trailing: 0)
        case .center: EdgeInsets()
        case .trailing: EdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 8)
        }
    }
}
