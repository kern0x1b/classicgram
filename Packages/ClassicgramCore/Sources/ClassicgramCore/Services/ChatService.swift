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
}
