import SwiftUI
import TDLibSwift

public struct SettingsView: View {
    @State private var model: SettingsModel
    @State private var path: [SettingsDestination] = []
#if os(iOS)
    @Environment(\.editMode) private var editMode
#endif

    public init(model: SettingsModel) {
        _model = State(initialValue: model)
    }

    public var body: some View {
        NavigationStack(path: $path) {
            List {
                profileSection
                photoSection
                accountsSection
                profileLinksSection
                proxySection
                shortcutsSection
                advancedSection
                paymentSection
                extraSection
                helpSection
                if isEditing {
                    logOutSection
                }
            }
            .settingsListStyle()
            .navigationTitle("Settings.Title")
            .settingsEditButton()
            .navigationDestination(for: SettingsDestination.self) { destination in
                SettingsPlaceholderView(destination: destination)
            }
            .task {
                await model.start()
            }
        }
    }

    private var isEditing: Bool {
#if os(iOS)
        editMode?.wrappedValue.isEditing ?? false
#else
        false
#endif
    }

    private var profileSection: some View {
        Section {
            HStack(spacing: 14) {
                avatar
                VStack(alignment: .leading, spacing: 4) {
                    Text(verbatim: displayName)
                        .font(.title3.weight(.semibold))
                        .lineLimit(1)
                    Text(verbatim: subtitle)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.vertical, 4)
        }
    }

    private var photoSection: some View {
        Section {
            row(.setProfilePhoto)
        }
    }

    private var accountsSection: some View {
        Section {
            if let profile = model.profile {
                HStack(spacing: 12) {
                    Text(verbatim: profile.fullName)
                    Spacer()
                    Text(verbatim: "+" + profile.phoneNumber)
                        .foregroundStyle(.secondary)
                    Image(systemName: "checkmark")
                        .foregroundStyle(.tint)
                }
            }
            NavigationLink(value: SettingsDestination.addAccount) {
                Text(SettingsDestination.addAccount.titleKey)
                    .foregroundStyle(.tint)
            }
        }
    }

    private var profileLinksSection: some View {
        Section {
            row(.myProfile)
            row(.myAccount)
        }
    }

    private var proxySection: some View {
        Section {
            row(.proxy)
        }
    }

    private var shortcutsSection: some View {
        Section {
            row(.savedMessages)
            row(.messageTags)
            row(.recentCalls)
            row(.devices)
            row(.chatFolders)
            if model.showsStories {
                row(.myStories)
            }
        }
    }

    private var advancedSection: some View {
        Section {
            row(.notifications)
            row(.privacy)
            row(.chatSettings)
            row(.appearance)
            row(.appLanguage)
        }
    }

    private var paymentSection: some View {
        Section {
            row(.premium)
            row(.stars)
        }
    }

    private var extraSection: some View {
        Section {
            row(.verifiedAccounts)
            row(.publicPostSearch)
        }
    }

    private var helpSection: some View {
        Section {
            row(.support)
            row(.faq)
            row(.privacyPolicy)
        } footer: {
            Text(verbatim: versionFooter)
        }
    }

    private var logOutSection: some View {
        Section {
            Button(role: .destructive) {
                path.append(.logOut)
            } label: {
                Text(SettingsDestination.logOut.titleKey)
            }
        }
    }

    private func row(_ destination: SettingsDestination) -> some View {
        NavigationLink(value: destination) {
            Text(destination.titleKey)
        }
    }

    private var displayName: String {
        guard let profile = model.profile else {
            return String(localized: "Tour.Title1")
        }
        if !profile.fullName.isEmpty {
            return profile.fullName
        }
        if let username = profile.username {
            return username
        }
        return String(localized: "Tour.Title1")
    }

    private var subtitle: String {
        if case .failed(let message) = model.state {
            return message
        }
        return statusText
    }

    private var statusText: String {
        let key: String.LocalizationValue
        switch model.connectionStatus {
        case .waitingForNetwork: key = "State.WaitingForNetwork"
        case .connectingToProxy: key = "State.ConnectingToProxy"
        case .connecting: key = "State.Connecting"
        case .updating: key = "State.Updating"
        case .online: key = "Presence.online"
        }
        return String(localized: key).lowercased()
    }

    private var versionFooter: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? ""
        let build = info?["CFBundleVersion"] as? String ?? ""
        let version = String(format: String(localized: "Settings.TelegramArmv7"), short, build)
        return version + "\n" + String(localized: "Settings.UnofficialNotice")
    }

    private var avatar: some View {
        Group {
            if let url = model.photoURL {
                AsyncImage(url: url) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    initialsAvatar
                }
            } else {
                initialsAvatar
            }
        }
        .frame(width: 70, height: 70)
        .clipShape(Circle())
    }

    private var initialsAvatar: some View {
        ZStack {
            Circle()
                .fill(avatarColor)
            Text(verbatim: initials)
                .font(.title)
                .foregroundStyle(.white)
        }
    }

    private var initials: String {
        String(displayName.prefix(1)).uppercased()
    }

    private var avatarColor: Color {
        let palette: [Color] = [.red, .orange, .purple, .green, .teal, .blue, .pink]
        let index = Int((model.profile?.id ?? 0) % Int64(palette.count))
        return palette[index]
    }
}

struct SettingsPlaceholderView: View {
    let destination: SettingsDestination

    var body: some View {
        List {}
            .settingsListStyle()
            .navigationTitle(destination.titleKey)
    }
}

private extension View {
    @ViewBuilder
    func settingsListStyle() -> some View {
#if os(iOS)
        listStyle(.insetGrouped)
#else
        self
#endif
    }

    @ViewBuilder
    func settingsEditButton() -> some View {
#if os(iOS)
        toolbar {
            EditButton()
        }
#else
        self
#endif
    }
}
