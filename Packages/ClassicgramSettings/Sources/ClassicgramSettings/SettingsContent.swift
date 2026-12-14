public struct SettingsContent: Equatable, Sendable {
    public var state: SettingsModel.LoadState
    public var profile: SettingsProfile?
    public var photo: SettingsPhoto?
    public var connection: SettingsModel.ConnectionStatus
    public var showsStories: Bool

    public init(
        state: SettingsModel.LoadState,
        profile: SettingsProfile?,
        photo: SettingsPhoto?,
        connection: SettingsModel.ConnectionStatus,
        showsStories: Bool
    ) {
        self.state = state
        self.profile = profile
        self.photo = photo
        self.connection = connection
        self.showsStories = showsStories
    }
}

public struct SettingsActions: Sendable {
    public var load: @MainActor @Sendable () async -> Void
    public var refreshPhoto: @MainActor @Sendable () async -> Void
    public var logOut: @MainActor @Sendable () async -> Bool

    public init(
        load: @escaping @MainActor @Sendable () async -> Void,
        refreshPhoto: @escaping @MainActor @Sendable () async -> Void,
        logOut: @escaping @MainActor @Sendable () async -> Bool
    ) {
        self.load = load
        self.refreshPhoto = refreshPhoto
        self.logOut = logOut
    }
}
