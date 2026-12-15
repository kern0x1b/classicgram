import Observation
import TDLibSwift

@MainActor
@Observable
public final class ChatStore {
    private var chatsById: [Int64: ChatState] = [:]
    private var positionsRevision = 0
    private var exhaustedLists: Set<ChatList> = []
    private var scopeMuteFor: [NotificationSettingsScope: Int32] = [:]
    private var revisions: [Int64: Int] = [:]
    @ObservationIgnored private var orderedIdsByList: [ChatList: [Int64]] = [:]
    @ObservationIgnored private var pendingLoads: [ChatList: Task<Bool, any Error>] = [:]
    @ObservationIgnored private let service: ChatService

    init(service: ChatService) {
        self.service = service
    }

    public func chat(_ id: Int64) -> ChatState? {
        chatsById[id]
    }

    public func revision(of id: Int64) -> Int {
        revisions[id] ?? 0
    }

    public func orderedChats(in list: ChatList) -> [ChatState] {
        _ = positionsRevision
        let ids = orderedIdsByList[list] ?? sortedIds(in: list)
        orderedIdsByList[list] = ids
        return ids.compactMap { chatsById[$0] }
    }

    private func sortedIds(in list: ChatList) -> [Int64] {
        chatsById.values
            .compactMap { chat -> (id: Int64, order: Int64)? in
                guard let position = chat.position(in: list) else { return nil }
                return (chat.id, position.order)
            }
            .sorted { lhs, rhs in
                lhs.order != rhs.order ? lhs.order > rhs.order : lhs.id > rhs.id
            }
            .map(\.id)
    }

    private func positionsChanged() {
        positionsRevision &+= 1
        orderedIdsByList.removeAll()
    }

    public func hasMoreChats(in list: ChatList) -> Bool {
        !exhaustedLists.contains(list)
    }

    public func isMuted(_ chat: ChatState) -> Bool {
        let settings = chat.notificationSettings
        if settings.useDefaultMuteFor {
            return (scopeMuteFor[chat.notificationScope] ?? 0) > 0
        }
        return settings.muteFor > 0
    }

    public func loadChats(_ list: ChatList, limit: Int32 = 100) async throws -> Bool {
        if exhaustedLists.contains(list) {
            return false
        }
        if let pending = pendingLoads[list] {
            return try await pending.value
        }
        let service = service
        let task = Task<Bool, any Error> {
            do {
                try await service.loadChats(list, limit: limit)
                return true
            } catch let error as TDLibError where error.code == 404 {
                return false
            }
        }
        pendingLoads[list] = task
        defer { pendingLoads[list] = nil }
        let hasMore = try await task.value
        if !hasMore {
            exhaustedLists.insert(list)
        }
        return hasMore
    }

    public func loadNotificationDefaults() async throws {
        for scope in [
            NotificationSettingsScope.notificationSettingsScopePrivateChats,
            .notificationSettingsScopeGroupChats,
            .notificationSettingsScopeChannelChats,
        ] {
            scopeMuteFor[scope] = try await service.scopeNotificationSettings(scope).muteFor
        }
    }

    public func loadChat(_ id: Int64) async throws -> ChatState {
        if let cached = chatsById[id] {
            return cached
        }
        let state = ChatState(try await service.chat(id))
        chatsById[state.id] = state
        revisions[state.id, default: 0] &+= 1
        positionsChanged()
        return state
    }

    func apply(_ update: UpdateNewChat) {
        chatsById[update.chat.id] = ChatState(update.chat)
        revisions[update.chat.id, default: 0] &+= 1
        positionsChanged()
    }

    func apply(_ update: UpdateChatPosition) {
        mutate(update.chatId) { $0.setPosition(update.position) }
        positionsChanged()
    }

    func apply(_ update: UpdateChatLastMessage) {
        mutate(update.chatId) {
            $0.lastMessage = update.lastMessage
            $0.positions = update.positions
        }
        positionsChanged()
    }

    func apply(_ update: UpdateChatDraftMessage) {
        mutate(update.chatId) {
            $0.draftMessage = update.draftMessage
            $0.positions = update.positions
        }
        positionsChanged()
    }

    func apply(_ update: UpdateChatTitle) {
        mutate(update.chatId) { $0.title = update.title }
    }

    func apply(_ update: UpdateChatPhoto) {
        mutate(update.chatId) { $0.photo = update.photo }
    }

    func apply(_ update: UpdateChatReadInbox) {
        mutate(update.chatId) {
            $0.lastReadInboxMessageId = update.lastReadInboxMessageId
            $0.unreadCount = update.unreadCount
        }
    }

    func apply(_ update: UpdateChatReadOutbox) {
        mutate(update.chatId) { $0.lastReadOutboxMessageId = update.lastReadOutboxMessageId }
    }

    func apply(_ update: UpdateChatUnreadMentionCount) {
        mutate(update.chatId) { $0.unreadMentionCount = update.unreadMentionCount }
    }

    func apply(_ update: UpdateChatUnreadReactionCount) {
        mutate(update.chatId) { $0.unreadReactionCount = update.unreadReactionCount }
    }

    func apply(_ update: UpdateChatIsMarkedAsUnread) {
        mutate(update.chatId) { $0.isMarkedAsUnread = update.isMarkedAsUnread }
    }

    func apply(_ update: UpdateChatNotificationSettings) {
        mutate(update.chatId) { $0.notificationSettings = update.notificationSettings }
    }

    func apply(_ update: UpdateScopeNotificationSettings) {
        scopeMuteFor[update.scope] = update.notificationSettings.muteFor
    }

    func apply(_ update: UpdateChatAddedToList) {
        mutate(update.chatId) { chat in
            if !chat.chatLists.contains(update.chatList) {
                chat.chatLists.append(update.chatList)
            }
        }
    }

    func apply(_ update: UpdateChatRemovedFromList) {
        mutate(update.chatId) { chat in
            chat.chatLists.removeAll { $0 == update.chatList }
        }
    }

    private func mutate(_ id: Int64, _ change: (inout ChatState) -> Void) {
        guard var chat = chatsById[id] else { return }
        change(&chat)
        chatsById[id] = chat
        revisions[id, default: 0] &+= 1
    }
}
