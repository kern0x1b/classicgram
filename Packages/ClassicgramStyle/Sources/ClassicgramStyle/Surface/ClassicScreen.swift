import SwiftUI

public enum ClassicSurface: Sendable {
    case tiled
    case plain
}

public struct ClassicScreen<Bar: View, Content: View>: View {
    private let surface: ClassicSurface
    private let bar: Bar
    private let content: Content

    public init(
        surface: ClassicSurface = .plain,
        @ViewBuilder bar: () -> Bar,
        @ViewBuilder content: () -> Content
    ) {
        self.surface = surface
        self.bar = bar()
        self.content = content()
    }

    public var body: some View {
        VStack(spacing: 0) {
            bar
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background {
            ClassicSurfaceBackground(surface: surface)
        }
        .task {
            await ClassicArtCache.shared.prewarm()
        }
    }
}

struct ClassicSurfaceBackground: View {
    let surface: ClassicSurface

    var body: some View {
        switch surface {
        case .tiled:
            Image(ClassicArt.settingsBackground)
                .resizable(resizingMode: .tile)
                .ignoresSafeArea()
        case .plain:
            Color.white
                .ignoresSafeArea()
        }
    }
}
