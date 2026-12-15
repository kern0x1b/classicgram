import TDLibSwift

public struct ChatListContent: Equatable, Sendable {
    public enum State: Equatable, Sendable {
        case loading
        case loaded
        case failed(String)
    }

    public enum Paging: Equatable, Sendable {
        case exhausted
        case more
        case loading
        case failed
    }

    public struct ArchiveEntry: Equatable, Sendable {
        public let top: ChatRow?

        public init(top: ChatRow?) {
            self.top = top
        }
    }

    public var state: State
    public var rows: [ChatRow]
    public var paging: Paging
    public var archive: ArchiveEntry?
    public var search: ChatListSearch?

    public init(
        state: State,
        rows: [ChatRow],
        paging: Paging,
        archive: ArchiveEntry? = nil,
        search: ChatListSearch? = nil
    ) {
        self.state = state
        self.rows = rows
        self.paging = paging
        self.archive = archive
        self.search = search
    }
}

public struct ChatListSearch: Equatable, Sendable {
    public let query: String
    public let local: [ChatRow]
    public let onServer: [ChatRow]
    public let publicChats: [ChatRow]
    public let isLoadingGlobal: Bool
    public let failure: String?

    public init(
        query: String,
        local: [ChatRow],
        onServer: [ChatRow],
        publicChats: [ChatRow],
        isLoadingGlobal: Bool,
        failure: String?
    ) {
        self.query = query
        self.local = local
        self.onServer = onServer
        self.publicChats = publicChats
        self.isLoadingGlobal = isLoadingGlobal
        self.failure = failure
    }
}

public struct ChatListActions: Sendable {
    public var load: @MainActor @Sendable () async -> Void
    public var loadMore: @MainActor @Sendable () async -> Void
    public var search: @MainActor @Sendable (String) async -> Void
    public var downloadPhoto: @MainActor @Sendable (ChatPhoto) async -> Void

    public init(
        load: @escaping @MainActor @Sendable () async -> Void,
        loadMore: @escaping @MainActor @Sendable () async -> Void,
        search: @escaping @MainActor @Sendable (String) async -> Void,
        downloadPhoto: @escaping @MainActor @Sendable (ChatPhoto) async -> Void
    ) {
        self.load = load
        self.loadMore = loadMore
        self.search = search
        self.downloadPhoto = downloadPhoto
    }
}

public enum ChatRowCredibility: Equatable, Sendable {
    case verified
    case scam
    case fake
}

public enum ChatRowStatus: Equatable, Sendable {
    case none
    case read
    case sent
    case pending
    case failed
}

public struct ChatRow: Identifiable, Equatable, Sendable {
    public let id: Int64
    public let title: String
    public let draftText: String?
    public let previewText: String
    public let date: String
    public let unreadCount: Int
    public let isMarkedUnread: Bool
    public let isMuted: Bool
    public let isPinned: Bool
    public let photo: ChatPhoto?
    public let isSecret: Bool
    public let isGroup: Bool
    public let isOnline: Bool
    public let isPremium: Bool
    public let credibility: ChatRowCredibility?
    public let status: ChatRowStatus
    public let hasMention: Bool
    public let hasReaction: Bool

    public init(
        id: Int64,
        title: String,
        draftText: String? = nil,
        previewText: String = "",
        date: String = "",
        unreadCount: Int = 0,
        isMarkedUnread: Bool = false,
        isMuted: Bool = false,
        isPinned: Bool = false,
        photo: ChatPhoto? = nil,
        isSecret: Bool = false,
        isGroup: Bool = false,
        isOnline: Bool = false,
        isPremium: Bool = false,
        credibility: ChatRowCredibility? = nil,
        status: ChatRowStatus = .none,
        hasMention: Bool = false,
        hasReaction: Bool = false
    ) {
        self.id = id
        self.title = title
        self.draftText = draftText
        self.previewText = previewText
        self.date = date
        self.unreadCount = unreadCount
        self.isMarkedUnread = isMarkedUnread
        self.isMuted = isMuted
        self.isPinned = isPinned
        self.photo = photo
        self.isSecret = isSecret
        self.isGroup = isGroup
        self.isOnline = isOnline
        self.isPremium = isPremium
        self.credibility = credibility
        self.status = status
        self.hasMention = hasMention
        self.hasReaction = hasReaction
    }
}

public struct ChatPhoto: Equatable, Sendable {
    public let uniqueId: String
    public let file: File
    public let path: String?

    public init(uniqueId: String, file: File, path: String?) {
        self.uniqueId = uniqueId
        self.file = file
        self.path = path
    }
}
