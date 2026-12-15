import TDLibSwift

public struct ChatState: Equatable, Sendable, Identifiable {
    public let id: Int64
    public let type: ChatType
    public internal(set) var title: String
    public internal(set) var photo: ChatPhotoInfo?
    public internal(set) var chatLists: [ChatList]
    public internal(set) var positions: [ChatPosition]
    public internal(set) var lastMessage: Message?
    public internal(set) var draftMessage: DraftMessage?
    public internal(set) var unreadCount: Int32
    public internal(set) var unreadMentionCount: Int32
    public internal(set) var unreadReactionCount: Int32
    public internal(set) var lastReadInboxMessageId: Int64
    public internal(set) var lastReadOutboxMessageId: Int64
    public internal(set) var isMarkedAsUnread: Bool
    public internal(set) var notificationSettings: ChatNotificationSettings

    init(_ chat: Chat) {
        id = chat.id
        type = chat.type
        title = chat.title
        photo = chat.photo
        chatLists = chat.chatLists
        positions = chat.positions
        lastMessage = chat.lastMessage
        draftMessage = chat.draftMessage
        unreadCount = chat.unreadCount
        unreadMentionCount = chat.unreadMentionCount
        unreadReactionCount = chat.unreadReactionCount
        lastReadInboxMessageId = chat.lastReadInboxMessageId
        lastReadOutboxMessageId = chat.lastReadOutboxMessageId
        isMarkedAsUnread = chat.isMarkedAsUnread
        notificationSettings = chat.notificationSettings
    }

    public func position(in list: ChatList) -> ChatPosition? {
        positions.first { $0.list == list }
    }

    public var notificationScope: NotificationSettingsScope {
        switch type {
        case .chatTypeSupergroup(let supergroup):
            supergroup.isChannel ? .notificationSettingsScopeChannelChats : .notificationSettingsScopeGroupChats
        case .chatTypeBasicGroup:
            .notificationSettingsScopeGroupChats
        case .chatTypePrivate, .chatTypeSecret:
            .notificationSettingsScopePrivateChats
        }
    }

    mutating func setPosition(_ position: ChatPosition) {
        positions.removeAll { $0.list == position.list }
        if position.order != 0 {
            positions.append(position)
        }
    }
}
