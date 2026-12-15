import SwiftUI

public enum ClassicRowPosition: Sendable, Hashable {
    case single
    case top
    case middle
    case bottom

    public static func at(_ index: Int, of count: Int) -> ClassicRowPosition {
        if count <= 1 {
            return .single
        }
        if index == 0 {
            return .top
        }
        if index == count - 1 {
            return .bottom
        }
        return .middle
    }

    var cornerRadii: RectangleCornerRadii {
        let radius = ClassicMetrics.cornerRadius
        switch self {
        case .single:
            return RectangleCornerRadii(topLeading: radius, bottomLeading: radius, bottomTrailing: radius, topTrailing: radius)
        case .top:
            return RectangleCornerRadii(topLeading: radius, topTrailing: radius)
        case .middle:
            return RectangleCornerRadii()
        case .bottom:
            return RectangleCornerRadii(bottomLeading: radius, bottomTrailing: radius)
        }
    }
}

public struct ClassicRowBackground: View {
    private let position: ClassicRowPosition

    public init(position: ClassicRowPosition) {
        self.position = position
    }

    public var body: some View {
        plate
            .padding(.horizontal, ClassicMetrics.groupedInset)
            .overlay(alignment: .bottom) {
                if position == .top || position == .middle {
                    Rectangle()
                        .fill(ClassicPalette.groupedHairline)
                        .frame(height: 1)
                        .padding(.horizontal, ClassicMetrics.groupedInset)
                }
            }
    }

    @ViewBuilder
    private var plate: some View {
        switch position {
        case .single:
            ZStack {
                Image(ClassicArt.groupedCellTop)
                    .resizable(capInsets: EdgeInsets(top: 8, leading: 8, bottom: 0, trailing: 8))
                Image(ClassicArt.groupedCellBottom)
                    .resizable(capInsets: EdgeInsets(top: 0, leading: 8, bottom: 8, trailing: 8))
            }
        case .top:
            Image(ClassicArt.groupedCellTop)
                .resizable(capInsets: EdgeInsets(top: 8, leading: 8, bottom: 0, trailing: 8))
        case .middle:
            Image(ClassicArt.cell88)
                .resizable()
        case .bottom:
            Image(ClassicArt.groupedCellBottom)
                .resizable(capInsets: EdgeInsets(top: 0, leading: 8, bottom: 8, trailing: 8))
        }
    }
}

public struct ClassicRowButtonStyle: ButtonStyle {
    private let position: ClassicRowPosition

    public init(position: ClassicRowPosition = .middle) {
        self.position = position
    }

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal, ClassicMetrics.groupedLeading)
            .frame(maxWidth: .infinity, minHeight: ClassicMetrics.rowHeight, alignment: .leading)
            .contentShape(Rectangle())
            .background {
                if configuration.isPressed {
                    HStack(spacing: 0) {
                        Color.clear
                            .frame(width: ClassicMetrics.groupedInset)
                        Image(ClassicArt.cellHighlighted88)
                            .resizable()
                            .clipShape(UnevenRoundedRectangle(cornerRadii: position.cornerRadii))
                        Color.clear
                            .frame(width: ClassicMetrics.groupedInset)
                    }
                }
            }
    }
}

public struct ClassicRowLabel: View {
    private let title: Text
    private let value: String?
    private let showsDisclosure: Bool

    public init(_ resource: LocalizedStringResource, value: String? = nil, showsDisclosure: Bool = true) {
        self.title = Text(resource)
        self.value = value
        self.showsDisclosure = showsDisclosure
    }

    public init(verbatim string: String, value: String? = nil, showsDisclosure: Bool = false) {
        self.title = Text(verbatim: string)
        self.value = value
        self.showsDisclosure = showsDisclosure
    }

    public var body: some View {
        HStack(spacing: 8) {
            title
                .font(ClassicFont.rowTitle)
                .foregroundStyle(ClassicPalette.primaryText)
                .lineLimit(1)
            Spacer(minLength: 0)
            if let value {
                Text(verbatim: value)
                    .font(ClassicFont.rowValue)
                    .foregroundStyle(ClassicPalette.valueText)
                    .lineLimit(1)
            }
            if showsDisclosure {
                Image(ClassicArt.menuDisclosure)
            }
        }
    }
}

public struct ClassicSectionHeader: View {
    private let text: String

    public init(verbatim text: String) {
        self.text = text
    }

    public var body: some View {
        ZStack(alignment: .leading) {
            Text(verbatim: text.uppercased())
                .foregroundStyle(ClassicPalette.footerShadow)
                .offset(y: 1)
            Text(verbatim: text.uppercased())
                .foregroundStyle(ClassicPalette.footerText)
        }
        .font(ClassicFont.sectionHeader)
        .lineLimit(1)
        .padding(.leading, 21)
        .padding(.top, 16)
        .padding(.bottom, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

public struct ClassicSectionFooter: View {
    private let text: String

    public init(verbatim text: String) {
        self.text = text
    }

    public var body: some View {
        ZStack {
            Text(verbatim: text)
                .foregroundStyle(ClassicPalette.footerShadow)
                .offset(y: 1)
            Text(verbatim: text)
                .foregroundStyle(ClassicPalette.footerText)
        }
        .font(ClassicFont.footer)
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 24)
        .padding(.vertical, 7)
    }
}

public extension View {
    func classicList() -> some View {
        listStyle(.plain)
            .scrollContentBackground(.hidden)
            .listRowSeparator(.hidden)
            .listSectionSeparator(.hidden)
            .environment(\.defaultMinListRowHeight, 1)
    }

    func classicGroupedRow(_ position: ClassicRowPosition) -> some View {
        listRowBackground(ClassicRowBackground(position: position))
            .listRowInsets(EdgeInsets())
    }
}
