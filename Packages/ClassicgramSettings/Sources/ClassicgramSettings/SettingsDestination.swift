import ClassicgramCore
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
        case .setProfilePhoto: ClassicgramText.resource("Settings.SetProfilePhoto")
        case .addAccount: ClassicgramText.resource("Settings.AddAccount")
        case .myProfile: ClassicgramText.resource("Settings.MyProfile")
        case .myAccount: ClassicgramText.resource("Settings.MyAccount")
        case .proxy: ClassicgramText.resource("SocksProxySetup.Title")
        case .savedMessages: ClassicgramText.resource("Settings.SavedMessages")
        case .messageTags: ClassicgramText.resource("Premium.MessageTags")
        case .recentCalls: ClassicgramText.resource("CallSettings.RecentCalls")
        case .devices: ClassicgramText.resource("Settings.Devices")
        case .chatFolders: ClassicgramText.resource("Settings.ChatFolders")
        case .myStories: ClassicgramText.resource("Settings.MyStories")
        case .notifications: ClassicgramText.resource("Settings.NotificationsAndSounds")
        case .privacy: ClassicgramText.resource("Settings.PrivacySettings")
        case .chatSettings: ClassicgramText.resource("Settings.ChatSettings")
        case .appearance: ClassicgramText.resource("Settings.Appearance")
        case .appLanguage: ClassicgramText.resource("Settings.AppLanguage")
        case .premium: ClassicgramText.resource("Settings.Premium")
        case .stars: ClassicgramText.resource("Stars.Intro.Title")
        case .verifiedAccounts: ClassicgramText.resource("PeerInfo.VerifyAccounts")
        case .publicPostSearch: ClassicgramText.resource("DialogList.SearchSectionPublicPosts")
        case .support: ClassicgramText.resource("Settings.Support")
        case .faq: ClassicgramText.resource("Settings.FAQ")
        case .privacyPolicy: ClassicgramText.resource("Permissions.PrivacyPolicy")
        }
    }
}
