import ClassicgramCore
import ClassicgramStyle
import SwiftUI

public struct SettingsView: View {
    private let model: SettingsModel

    public init(model: SettingsModel) {
        self.model = model
    }

    public var body: some View {
        SettingsScreen(content: model.content, actions: model.actions)
    }
}

public struct SettingsScreen: View {
    let content: SettingsContent
    let actions: SettingsActions

    @State private var path: [SettingsDestination] = []
    @State private var isEditing = false
    @State private var isConfirmingLogOut = false
    @State private var showsSignOutFailure = false

    public init(content: SettingsContent, actions: SettingsActions) {
        self.content = content
        self.actions = actions
    }

    public var body: some View {
        NavigationStack(path: $path) {
            ClassicScreen(surface: .tiled) {
                bar
            } content: {
                loadedContent
            }
            .classicHidesSystemBar()
            .navigationDestination(for: SettingsDestination.self) { destination in
                SettingsPlaceholderView(destination: destination)
            }
            .task {
                await actions.load()
            }
        }
    }

    private var bar: some View {
        ClassicNavigationBar(title: ClassicBarTitle(ClassicgramText.resource("Settings.Title"))) {
            EmptyView()
        } trailing: {
            if !isFailed {
                Button {
                    isEditing.toggle()
                } label: {
                    Text(ClassicgramText.resource(isEditing ? "Common.Done" : "Common.Edit"))
                }
                .buttonStyle(ClassicBarButtonStyle())
            }
        }
    }

    private var isFailed: Bool {
        if case .failed = content.state {
            return true
        }
        return false
    }

    @ViewBuilder
    private var loadedContent: some View {
        if case .failed(let message) = content.state {
            ClassicEmptyState(
                ClassicgramText.resource("Settings.CouldNotLoadAccount"),
                message: message,
                action: ClassicDialogAction(ClassicgramText.resource("Common.Retry")) {
                    Task { await actions.load() }
                }
            )
        } else {
            settingsList
        }
    }

    private var settingsList: some View {
        List {
            profileHeader
            photoSection
            accountsSection
            section([.myProfile, .myAccount])
            section([.proxy])
            section(shortcuts)
            section([.notifications, .privacy, .chatSettings, .appearance, .appLanguage])
            section([.premium, .stars])
            section([.verifiedAccounts, .publicPostSearch])
            helpSection
            if isEditing {
                logOutSection
            }
        }
        .classicList()
        .classicActionSheet(
            isPresented: $isConfirmingLogOut,
            title: ClassicgramText.resource("Settings.LogoutConfirmationTitle"),
            message: ClassicgramText.resource("Settings.LogoutConfirmationText"),
            actions: [
                ClassicDialogAction(ClassicgramText.resource("Settings.Logout"), role: .destructive) {
                    Task {
                        showsSignOutFailure = await actions.logOut()
                    }
                },
                ClassicDialogAction(ClassicgramText.resource("Common.Cancel"), role: .cancel),
            ]
        )
        .classicAlert(
            isPresented: $showsSignOutFailure,
            title: ClassicgramText.resource("Settings.Logout"),
            message: ClassicgramText.resource("Settings.SignOutFailedMessage"),
            actions: [ClassicDialogAction(ClassicgramText.resource("Common.OK"))]
        )
    }

    private var shortcuts: [SettingsDestination] {
        var rows: [SettingsDestination] = [.savedMessages, .messageTags, .recentCalls, .devices, .chatFolders]
        if content.showsStories {
            rows.append(.myStories)
        }
        return rows
    }

    private var profileHeader: some View {
        Section {
            HStack(alignment: .top, spacing: 15) {
                SettingsAvatar(
                    userId: content.profile?.id ?? 0,
                    name: displayName,
                    side: 70,
                    photo: content.photo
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
            .padding(.top, 14)
            .frame(height: 100, alignment: .topLeading)
            .task(id: content.profile?.photoUniqueId) {
                await actions.refreshPhoto()
            }
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
        }
    }

    private var photoSection: some View {
        section([.setProfilePhoto])
    }

    private var accountsSection: some View {
        Section {
            if let profile = content.profile {
                HStack(spacing: 12) {
                    SettingsAvatar(userId: profile.id, name: profile.fullName, side: 38)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: profile.fullName)
                            .font(ClassicFont.rowTitle)
                            .foregroundStyle(ClassicPalette.primaryText)
                        Text(verbatim: content.phone ?? "+" + profile.phoneNumber)
                            .font(ClassicFont.rowValue)
                            .foregroundStyle(ClassicPalette.valueText)
                    }
                    Spacer(minLength: 0)
                    Image(ClassicArt.listCheck)
                }
                .padding(.horizontal, ClassicMetrics.groupedLeading)
                .frame(maxWidth: .infinity, minHeight: ClassicMetrics.rowHeight, alignment: .leading)
                .classicGroupedRow(.top)
            }
            Button {
                path.append(.addAccount)
            } label: {
                Text(SettingsDestination.addAccount.title)
                    .font(ClassicFont.rowTitle)
                    .foregroundStyle(ClassicPalette.accent)
            }
            .buttonStyle(ClassicRowButtonStyle(position: content.profile == nil ? .single : .bottom))
            .classicGroupedRow(content.profile == nil ? .single : .bottom)
        } footer: {
            Color.clear
                .frame(height: 20)
        }
    }

    private var helpSection: some View {
        section([.support, .faq, .privacyPolicy], footer: versionFooter)
    }

    private var logOutSection: some View {
        Section {
            Button {
                isConfirmingLogOut = true
            } label: {
                Text(ClassicgramText.resource("Settings.Logout"))
                    .font(ClassicFont.rowTitle)
                    .foregroundStyle(ClassicPalette.destructive)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(ClassicRowButtonStyle(position: .single))
            .classicGroupedRow(.single)
        }
    }

    private func section(_ destinations: [SettingsDestination], footer: String? = nil) -> some View {
        Section {
            ForEach(Array(destinations.enumerated()), id: \.element) { index, destination in
                let position = ClassicRowPosition.at(index, of: destinations.count)
                Button {
                    path.append(destination)
                } label: {
                    ClassicRowLabel(destination.title)
                }
                .buttonStyle(ClassicRowButtonStyle(position: position))
                .classicGroupedRow(position)
            }
        } footer: {
            if let footer {
                ClassicSectionFooter(verbatim: footer)
            } else {
                Color.clear
                    .frame(height: 20)
            }
        }
    }

    private var displayName: String {
        guard let profile = content.profile else {
            return ClassicgramText.string("Tour.Title1")
        }
        if !profile.fullName.isEmpty {
            return profile.fullName
        }
        if let username = profile.username {
            return username
        }
        return ClassicgramText.string("Tour.Title1")
    }

    private var statusText: String {
        let key: String.LocalizationValue
        switch content.connection {
        case .waitingForNetwork: key = "State.WaitingForNetwork"
        case .connectingToProxy: key = "State.ConnectingToProxy"
        case .connecting: key = "State.Connecting"
        case .updating: key = "State.Updating"
        case .online: key = "Presence.online"
        }
        return ClassicgramText.string(key).lowercased()
    }

    private var versionFooter: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? ""
        let build = info?["CFBundleVersion"] as? String ?? ""
        let version = String(format: ClassicgramText.string("Settings.TelegramArmv7"), short, build)
        return version + "\n" + ClassicgramText.string("Settings.UnofficialNotice")
    }
}

struct SettingsPlaceholderView: View {
    let destination: SettingsDestination

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ClassicScreen(surface: .tiled) {
            ClassicNavigationBar(title: ClassicBarTitle(destination.title)) {
                Button {
                    dismiss()
                } label: {
                    Text(ClassicgramText.resource("Settings.Title"))
                }
                .buttonStyle(ClassicBackButtonStyle())
            } trailing: {
                EmptyView()
            }
        } content: {
            List {}
                .classicList()
        }
        .classicHidesSystemBar()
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
