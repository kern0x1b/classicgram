import Foundation

public enum SettingsDestination: Hashable, Sendable {
    case setProfilePhoto
    case addAccount
    case myProfile
    case myAccount
    case proxy
    case savedMessages
    case messageTags
    case recentCalls
    case devices
    case chatFolders
    case myStories
    case notifications
    case privacy
    case chatSettings
    case appearance
    case appLanguage
    case premium
    case stars
    case verifiedAccounts
    case publicPostSearch
    case support
    case faq
    case privacyPolicy

    var title: LocalizedStringResource {
        switch self {
        case .setProfilePhoto: SettingsText.resource("Settings.SetProfilePhoto")
        case .addAccount: SettingsText.resource("Settings.AddAccount")
        case .myProfile: SettingsText.resource("Settings.MyProfile")
        case .myAccount: SettingsText.resource("Settings.MyAccount")
        case .proxy: SettingsText.resource("SocksProxySetup.Title")
        case .savedMessages: SettingsText.resource("Settings.SavedMessages")
        case .messageTags: SettingsText.resource("Premium.MessageTags")
        case .recentCalls: SettingsText.resource("CallSettings.RecentCalls")
        case .devices: SettingsText.resource("Settings.Devices")
        case .chatFolders: SettingsText.resource("Settings.ChatFolders")
        case .myStories: SettingsText.resource("Settings.MyStories")
        case .notifications: SettingsText.resource("Settings.NotificationsAndSounds")
        case .privacy: SettingsText.resource("Settings.PrivacySettings")
        case .chatSettings: SettingsText.resource("Settings.ChatSettings")
        case .appearance: SettingsText.resource("Settings.Appearance")
        case .appLanguage: SettingsText.resource("Settings.AppLanguage")
        case .premium: SettingsText.resource("Settings.Premium")
        case .stars: SettingsText.resource("Stars.Intro.Title")
        case .verifiedAccounts: SettingsText.resource("PeerInfo.VerifyAccounts")
        case .publicPostSearch: SettingsText.resource("DialogList.SearchSectionPublicPosts")
        case .support: SettingsText.resource("Settings.Support")
        case .faq: SettingsText.resource("Settings.FAQ")
        case .privacyPolicy: SettingsText.resource("Permissions.PrivacyPolicy")
        }
    }
}
