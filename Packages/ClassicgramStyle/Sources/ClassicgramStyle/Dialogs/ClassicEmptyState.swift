import SwiftUI

public struct ClassicEmptyState: View {
    private let title: LocalizedStringResource
    private let message: Text?
    private let action: ClassicDialogAction?

    public init(_ title: LocalizedStringResource, message: String, action: ClassicDialogAction? = nil) {
        self.title = title
        self.message = Text(verbatim: message)
        self.action = action
    }

    public init(_ title: LocalizedStringResource, message: LocalizedStringResource, action: ClassicDialogAction? = nil) {
        self.title = title
        self.message = Text(message)
        self.action = action
    }

    public init(_ title: LocalizedStringResource, action: ClassicDialogAction? = nil) {
        self.title = title
        self.message = nil
        self.action = action
    }

    public var body: some View {
        VStack(spacing: 12) {
            Text(title)
                .font(ClassicFont.rowTitle)
                .foregroundStyle(ClassicPalette.emptyState)
                .multilineTextAlignment(.center)
            if let message {
                message
                    .font(ClassicFont.footer)
                    .foregroundStyle(ClassicPalette.emptyState)
                    .multilineTextAlignment(.center)
            }
            if let action {
                Button {
                    action.handler()
                } label: {
                    Text(action.title)
                }
                .buttonStyle(ClassicActionButtonStyle())
                .padding(.top, 6)
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
