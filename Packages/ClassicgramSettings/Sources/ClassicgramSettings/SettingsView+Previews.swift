import SwiftUI

extension SettingsActions {
    static let inert = SettingsActions(load: {}, refreshPhoto: {}, logOut: { false })
}

extension SettingsContent {
    static let previewProfile = SettingsProfile(
        id: 42,
        firstName: "Jane",
        lastName: "Appleseed",
        username: "jane",
        phoneNumber: "15555550100",
        photoUniqueId: nil
    )

    static let previewLoaded = SettingsContent(
        state: .loaded,
        profile: previewProfile,
        photo: nil,
        connection: .online,
        showsStories: true
    )

    static let previewLoading = SettingsContent(
        state: .loading,
        profile: nil,
        photo: nil,
        connection: .connecting,
        showsStories: true
    )

    static let previewFailed = SettingsContent(
        state: .failed("Unauthorized"),
        profile: nil,
        photo: nil,
        connection: .connecting,
        showsStories: true
    )
}

#Preview("Loaded") {
    SettingsScreen(content: .previewLoaded, actions: .inert)
}

#Preview("Loading") {
    SettingsScreen(content: .previewLoading, actions: .inert)
}

#Preview("Error") {
    SettingsScreen(content: .previewFailed, actions: .inert)
}
