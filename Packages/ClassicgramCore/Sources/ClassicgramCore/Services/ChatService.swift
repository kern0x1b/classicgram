import TDLibSwift

public struct ChatService: Sendable {
    private let client: TDClient

    init(client: TDClient) {
        self.client = client
    }

    public func loadChats(_ list: ChatList, limit: Int32) async throws {
        _ = try await client.send(LoadChats(chatList: list, limit: limit))
    }

    public func chat(_ id: Int64) async throws -> Chat {
        try await client.send(GetChat(chatId: id))
    }

    public func scopeNotificationSettings(_ scope: NotificationSettingsScope) async throws -> ScopeNotificationSettings {
        try await client.send(GetScopeNotificationSettings(scope: scope))
    }

    public func archiveChatListSettings() async throws -> ArchiveChatListSettings {
        try await client.send(GetArchiveChatListSettings())
    }

    public func supergroup(_ id: Int64) async throws -> Supergroup {
        try await client.send(GetSupergroup(supergroupId: id))
    }

    public func searchChats(_ query: String, limit: Int32) async throws -> [Int64] {
        try await client.send(SearchChats(query: query, typeFilter: nil, limit: limit)).chatIds
    }

    public func searchChatsOnServer(_ query: String, limit: Int32) async throws -> [Int64] {
        try await client.send(SearchChatsOnServer(query: query, typeFilter: nil, limit: limit)).chatIds
    }

    public func searchPublicChats(_ query: String) async throws -> [Int64] {
        try await client.send(SearchPublicChats(query: query, typeFilter: nil)).chatIds
    }
}
