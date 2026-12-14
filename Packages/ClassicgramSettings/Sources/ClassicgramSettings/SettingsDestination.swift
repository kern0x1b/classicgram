import SwiftUI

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
    case logOut

    public var titleKey: LocalizedStringKey {
        switch self {
        case .setProfilePhoto: "Settings.SetProfilePhoto"
        case .addAccount: "Settings.AddAccount"
        case .myProfile: "Settings.MyProfile"
        case .myAccount: "Settings.MyAccount"
        case .proxy: "SocksProxySetup.Title"
        case .savedMessages: "Settings.SavedMessages"
        case .messageTags: "Premium.MessageTags"
        case .recentCalls: "CallSettings.RecentCalls"
        case .devices: "Settings.Devices"
        case .chatFolders: "Settings.ChatFolders"
        case .myStories: "Settings.MyStories"
        case .notifications: "Settings.NotificationsAndSounds"
        case .privacy: "Settings.PrivacySettings"
        case .chatSettings: "Settings.ChatSettings"
        case .appearance: "Settings.Appearance"
        case .appLanguage: "Settings.AppLanguage"
        case .premium: "Settings.Premium"
        case .stars: "Stars.Intro.Title"
        case .verifiedAccounts: "PeerInfo.VerifyAccounts"
        case .publicPostSearch: "DialogList.SearchSectionPublicPosts"
        case .support: "Settings.Support"
        case .faq: "Settings.FAQ"
        case .privacyPolicy: "Permissions.PrivacyPolicy"
        case .logOut: "Settings.Logout"
        }
    }
}
