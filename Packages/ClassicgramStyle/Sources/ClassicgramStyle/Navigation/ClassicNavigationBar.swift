import SwiftUI

public struct ClassicNavigationBar<Leading: View, Trailing: View>: View {
    private let title: ClassicBarTitle
    private let leading: Leading
    private let trailing: Trailing

    public init(
        title: ClassicBarTitle,
        @ViewBuilder leading: () -> Leading,
        @ViewBuilder trailing: () -> Trailing
    ) {
        self.title = title
        self.leading = leading()
        self.trailing = trailing()
    }

    public var body: some View {
        HStack(spacing: 0) {
            leading
            Spacer(minLength: 0)
            trailing
        }
        .padding(.horizontal, 5)
        .frame(maxWidth: .infinity)
        .frame(height: ClassicMetrics.barHeight)
        .overlay {
            title.padding(.horizontal, 90)
        }
        .background {
            Image(ClassicArt.navBarBackground)
                .resizable(capInsets: EdgeInsets(top: 0, leading: 8, bottom: 0, trailing: 8))
        }
    }
}

public extension View {
    func classicHidesSystemBar() -> some View {
#if os(iOS)
        toolbar(.hidden, for: .navigationBar)
#else
        toolbar(.hidden, for: .windowToolbar)
#endif
    }
}

public struct ClassicBarTitle: View {
    private let text: Text

    public init(_ resource: LocalizedStringResource) {
        text = Text(resource)
    }

    public init(verbatim string: String) {
        text = Text(verbatim: string)
    }

    public var body: some View {
        ZStack {
            text
                .foregroundStyle(ClassicPalette.barTitleShadow)
                .offset(y: -1)
            text
                .foregroundStyle(ClassicPalette.barTitle)
        }
        .font(ClassicFont.barTitle)
        .lineLimit(1)
        .minimumScaleFactor(0.6)
    }
}

public struct ClassicBarButtonStyle: ButtonStyle {
    public enum Role: Sendable {
        case normal
        case accent
    }

    private let role: Role

    public init(role: Role = .normal) {
        self.role = role
    }

    public func makeBody(configuration: Configuration) -> some View {
        ZStack {
            configuration.label
                .foregroundStyle(role == .accent ? ClassicPalette.barButtonBlueShadow : ClassicPalette.barButtonShadow)
                .offset(y: -1)
            configuration.label
                .foregroundStyle(.white)
        }
        .font(ClassicFont.barButton)
        .lineLimit(1)
        .padding(.horizontal, 7)
        .frame(height: ClassicMetrics.barButtonHeight)
        .background {
            Image(plate(pressed: configuration.isPressed))
                .resizable(capInsets: role == .accent
                    ? EdgeInsets(top: 0, leading: 10, bottom: 0, trailing: 10)
                    : EdgeInsets(top: 0, leading: 6, bottom: 0, trailing: 14))
        }
        .contentShape(Rectangle())
    }

    private func plate(pressed: Bool) -> ClassicArt {
        switch (role, pressed) {
        case (.normal, false): .headerButton
        case (.normal, true): .headerButtonPressed
        case (.accent, false): .headerButtonBlue
        case (.accent, true): .headerButtonBluePressed
        }
    }
}

public struct ClassicBackButtonStyle: ButtonStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        ZStack {
            configuration.label
                .foregroundStyle(ClassicPalette.barButtonShadow)
                .offset(y: -1)
            configuration.label
                .foregroundStyle(.white)
        }
        .font(ClassicFont.barButton)
        .lineLimit(1)
        .padding(.leading, 20)
        .padding(.trailing, 9)
        .frame(height: ClassicMetrics.barButtonHeight)
        .background {
            Image(configuration.isPressed ? ClassicArt.backButtonPressed : ClassicArt.backButton)
                .resizable(capInsets: EdgeInsets(top: 0, leading: 15, bottom: 0, trailing: 11))
        }
        .contentShape(Rectangle())
    }
}
