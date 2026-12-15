import SwiftUI

public struct ClassicDialogAction: Identifiable {
    public enum Role: Sendable {
        case normal
        case cancel
        case destructive
    }

    public let id = UUID()
    public let title: LocalizedStringResource
    public let role: Role
    public let handler: @MainActor () -> Void

    public init(_ title: LocalizedStringResource, role: Role = .normal, handler: @escaping @MainActor () -> Void = {}) {
        self.title = title
        self.role = role
        self.handler = handler
    }
}

public enum ClassicDialogStyle: Sendable {
    case alert
    case actionSheet
}

public extension View {
    func classicAlert(
        isPresented: Binding<Bool>,
        title: LocalizedStringResource,
        message: LocalizedStringResource? = nil,
        actions: [ClassicDialogAction]
    ) -> some View {
        overlay {
            if isPresented.wrappedValue {
                ClassicDialogOverlay(
                    style: .alert,
                    title: title,
                    message: message,
                    actions: actions,
                    dismiss: { isPresented.wrappedValue = false }
                )
            }
        }
    }

    func classicActionSheet(
        isPresented: Binding<Bool>,
        title: LocalizedStringResource,
        message: LocalizedStringResource? = nil,
        actions: [ClassicDialogAction]
    ) -> some View {
        overlay {
            if isPresented.wrappedValue {
                ClassicDialogOverlay(
                    style: .actionSheet,
                    title: title,
                    message: message,
                    actions: actions,
                    dismiss: { isPresented.wrappedValue = false }
                )
            }
        }
    }
}

struct ClassicDialogOverlay: View {
    let style: ClassicDialogStyle
    let title: LocalizedStringResource
    let message: LocalizedStringResource?
    let actions: [ClassicDialogAction]
    let dismiss: @MainActor () -> Void

    var body: some View {
        ZStack(alignment: style == .alert ? .center : .bottom) {
            ClassicPalette.dialogScrim
                .ignoresSafeArea()
                .onTapGesture {
                    if style == .actionSheet {
                        dismiss()
                    }
                }
            panel
                .padding(.horizontal, 12)
                .padding(.bottom, style == .actionSheet ? 12 : 0)
        }
    }

    private var panel: some View {
        VStack(spacing: 10) {
            VStack(spacing: 6) {
                Text(title)
                    .font(ClassicFont.rowTitle)
                    .foregroundStyle(ClassicPalette.primaryText)
                    .multilineTextAlignment(.center)
                if let message {
                    Text(message)
                        .font(ClassicFont.footer)
                        .foregroundStyle(ClassicPalette.footerText)
                        .multilineTextAlignment(.center)
                }
            }
            .padding(.top, 14)
            .padding(.horizontal, 16)
            ForEach(actions) { action in
                Button {
                    dismiss()
                    action.handler()
                } label: {
                    Text(action.title)
                }
                .buttonStyle(ClassicActionButtonStyle(isDestructive: action.role == .destructive))
            }
        }
        .padding(.bottom, 10)
        .frame(maxWidth: 300)
        .background {
            RoundedRectangle(cornerRadius: 12)
                .fill(.white)
        }
    }
}
