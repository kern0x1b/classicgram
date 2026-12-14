import SwiftUI
import TDLibSwift

public struct SettingsView: View {
    @State private var model: SettingsModel
    @State private var path: [SettingsDestination] = []
    @State private var isConfirmingLogOut = false
    @State private var showsSignOutFailure = false
#if os(iOS)
    @Environment(\.editMode) private var editMode
#endif

    public init(model: SettingsModel) {
        _model = State(initialValue: model)
    }

    public var body: some View {
        NavigationStack(path: $path) {
            content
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

    @ViewBuilder
    private var content: some View {
        if case .failed(let message) = model.state {
            ContentUnavailableView {
                Text("Settings.CouldNotLoadAccount")
            } description: {
                Text(verbatim: message)
            } actions: {
                Button("Common.Retry") {
                    Task { await model.load() }
                }
            }
        } else {
            settingsList
        }
    }

    private var settingsList: some View {
        List {
            ProfileHeaderSection(model: model)
            photoSection
            AccountsSection(model: model)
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
        .settingsBackground()
        .confirmationDialog(
            "Settings.LogoutConfirmationTitle",
            isPresented: $isConfirmingLogOut,
            titleVisibility: .visible
        ) {
            Button("Settings.Logout", role: .destructive) {
                Task {
                    await model.logOut()
                    showsSignOutFailure = model.signOutFailed
                }
            }
            Button("Common.Cancel", role: .cancel) {}
        } message: {
            Text("Settings.LogoutConfirmationText")
        }
        .alert("Settings.Logout", isPresented: $showsSignOutFailure) {
            Button("Common.OK") {}
        } message: {
            Text("Settings.SignOutFailedMessage")
        }
    }

    private var isEditing: Bool {
#if os(iOS)
        editMode?.wrappedValue.isEditing ?? false
#else
        false
#endif
    }

    private var photoSection: some View {
        Section {
            row(.setProfilePhoto)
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
                .font(SettingsPalette.footerFont)
                .foregroundStyle(SettingsPalette.footer)
        }
    }

    private var logOutSection: some View {
        Section {
            Button {
                isConfirmingLogOut = true
            } label: {
                Text("Settings.Logout")
                    .font(SettingsPalette.rowTitle)
                    .foregroundStyle(SettingsPalette.destructive)
            }
        }
    }

    private func row(_ destination: SettingsDestination) -> some View {
        NavigationLink(value: destination) {
            Text(destination.titleKey)
                .font(SettingsPalette.rowTitle)
        }
    }

    private var versionFooter: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? ""
        let build = info?["CFBundleVersion"] as? String ?? ""
        let version = String(format: String(localized: "Settings.TelegramArmv7"), short, build)
        return version + "\n" + String(localized: "Settings.UnofficialNotice")
    }
}

private struct ProfileHeaderSection: View {
    let model: SettingsModel

    var body: some View {
        Section {
            HStack(alignment: .top, spacing: 15) {
                SettingsAvatar(
                    userId: model.profile?.id ?? 0,
                    name: displayName,
                    side: 70,
                    cornerRadius: 10,
                    photo: model.photo
                )
                VStack(alignment: .leading, spacing: 4) {
                    EmbossedText(
                        text: displayName,
                        font: SettingsPalette.profileName,
                        colour: SettingsPalette.profileNameColour
                    )
                    EmbossedText(
                        text: statusText,
                        font: SettingsPalette.profileStatus,
                        colour: SettingsPalette.profileStatusColour
                    )
                }
                .padding(.top, 10)
            }
            .padding(.leading, 9)
            .frame(height: 86, alignment: .topLeading)
            .task(id: model.profile?.photoUniqueId) {
                await model.refreshPhoto()
            }
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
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
}

private struct AccountsSection: View {
    let model: SettingsModel

    var body: some View {
        Section {
            if let profile = model.profile {
                HStack(spacing: 12) {
                    SettingsAvatar(
                        userId: profile.id,
                        name: profile.fullName,
                        side: 40,
                        cornerRadius: 4
                    )
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: profile.fullName)
                            .font(SettingsPalette.rowTitle)
                        Text(verbatim: "+" + profile.phoneNumber)
                            .font(SettingsPalette.rowValue)
                            .foregroundStyle(SettingsPalette.value)
                    }
                    Spacer()
                    Image(systemName: "checkmark")
                        .foregroundStyle(SettingsPalette.accent)
                }
            }
            NavigationLink(value: SettingsDestination.addAccount) {
                Text(SettingsDestination.addAccount.titleKey)
                    .font(SettingsPalette.rowTitle)
                    .foregroundStyle(SettingsPalette.accent)
            }
        }
    }
}

private struct EmbossedText: View {
    let text: String
    let font: Font
    let colour: Color

    var body: some View {
        ZStack(alignment: .leading) {
            Text(verbatim: text)
                .font(font)
                .foregroundStyle(SettingsPalette.profileShadow)
                .offset(y: 1)
            Text(verbatim: text)
                .font(font)
                .foregroundStyle(colour)
        }
        .lineLimit(1)
    }
}

struct SettingsPlaceholderView: View {
    let destination: SettingsDestination

    var body: some View {
        List {}
            .settingsListStyle()
            .settingsBackground()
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

    func settingsBackground() -> some View {
        scrollContentBackground(.hidden)
            .background {
                Image("SettingsBackground", bundle: .module)
                    .resizable(resizingMode: .tile)
                    .ignoresSafeArea()
            }
    }
}
