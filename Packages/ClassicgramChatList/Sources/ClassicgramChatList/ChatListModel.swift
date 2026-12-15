import ClassicgramCore
import Foundation
import Observation
import TDLibSwift
import os

@Observable
@MainActor
public final class ChatListModel {
    public private(set) var state: ChatListContent.State = .loading
    public private(set) var searchState: SearchState?
    private var isLoadingMore = false
    private var moreFailed = false

    @ObservationIgnored private let session: AccountSession
    @ObservationIgnored private let list: ChatList
    @ObservationIgnored private let calendar: Calendar
    @ObservationIgnored private let logger = Logger(subsystem: "ClassicgramChatList", category: "ChatListModel")
    @ObservationIgnored private var isLoading = false
    @ObservationIgnored private var rowCache: [Int64: CachedRow] = [:]
    @ObservationIgnored private var requestedSupergroups: Set<Int64> = []
    @ObservationIgnored private var searchTask: Task<Void, Never>?
    @ObservationIgnored private(set) var rowBuildCount = 0

    private static let pageSize: Int32 = 30
    private static let searchLimit: Int32 = 30
    private static let searchDebounce: Duration = .milliseconds(250)

    private struct CachedRow {
        let revision: Int
        let inputs: ChatRowFactory.Inputs
        let row: ChatRow
    }

    public struct SearchState: Equatable, Sendable {
        public let query: String
        public let localIds: [Int64]
        public let onServerIds: [Int64]
        public let publicIds: [Int64]
        public let isLoadingGlobal: Bool
        public let failure: String?
    }

    public init(session: AccountSession, list: ChatList = .chatListMain, calendar: Calendar = .current) {
        self.session = session
        self.list = list
        self.calendar = calendar
    }

    public var content: ChatListContent {
        ChatListContent(
            state: state,
            rows: rows(for: session.chats.orderedChats(in: list)),
            paging: paging,
            archive: list == .chatListMain ? archiveEntry : nil,
            search: searchContent
        )
    }

    public var actions: ChatListActions {
        ChatListActions(
            load: { await self.load() },
            loadMore: { await self.loadMore() },
            search: { await self.search($0) },
            downloadPhoto: { await self.downloadPhoto($0) }
        )
    }

    public func load() async {
        guard state != .loaded, !isLoading else {
            return
        }
        isLoading = true
        defer { isLoading = false }
        state = .loading
        do {
            _ = try await session.chats.loadChats(list, limit: Self.pageSize)
        } catch {
            state = .failed(Self.message(for: error))
            return
        }
        state = .loaded
        prefetchSupergroups(session.chats.orderedChats(in: list))
        if list == .chatListMain {
            await loadArchivePreview()
        }
        do {
            try await session.chats.loadNotificationDefaults()
        } catch {
            logger.error("notification defaults failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    public func loadMore() async {
        guard state == .loaded, !isLoadingMore, session.chats.hasMoreChats(in: list) else {
            return
        }
        isLoadingMore = true
        moreFailed = false
        defer { isLoadingMore = false }
        do {
            _ = try await session.chats.loadChats(list, limit: Self.pageSize)
            prefetchSupergroups(session.chats.orderedChats(in: list))
        } catch {
            logger.error("loading more chats failed: \(error.localizedDescription, privacy: .public)")
            moreFailed = true
        }
    }

    public func search(_ query: String) async {
        searchTask?.cancel()
        let task = Task { await self.runSearch(query) }
        searchTask = task
        await task.value
    }

    public func downloadPhoto(_ photo: ChatPhoto) async {
        do {
            _ = try await session.files.download(photo.file)
        } catch {
            logger.error("chat photo failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    private func runSearch(_ query: String) async {
        let text = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else {
            searchState = nil
            return
        }
        do {
            try await Task.sleep(for: Self.searchDebounce)
            let localIds = try await session.chatService.searchChats(text, limit: Self.searchLimit)
            try await loadChatStates(localIds)
            var state = SearchState(query: text, localIds: localIds, onServerIds: [], publicIds: [], isLoadingGlobal: true, failure: nil)
            searchState = state

            let known = Set(localIds)
            let onServer = try await session.chatService.searchChatsOnServer(text, limit: Self.searchLimit)
                .filter { !known.contains($0) }
            try await loadChatStates(onServer)
            state = SearchState(query: text, localIds: localIds, onServerIds: onServer, publicIds: [], isLoadingGlobal: true, failure: nil)
            searchState = state

            let seen = known.union(onServer)
            let publicIds = try await session.chatService.searchPublicChats(text).filter { !seen.contains($0) }
            try await loadChatStates(publicIds)
            searchState = SearchState(query: text, localIds: localIds, onServerIds: onServer, publicIds: publicIds, isLoadingGlobal: false, failure: nil)
        } catch is CancellationError {
            return
        } catch {
            guard !Task.isCancelled else {
                return
            }
            logger.error("search failed: \(error.localizedDescription, privacy: .public)")
            searchState = SearchState(query: text, localIds: [], onServerIds: [], publicIds: [], isLoadingGlobal: false, failure: Self.message(for: error))
        }
    }

    private func loadChatStates(_ ids: [Int64]) async throws {
        for id in ids where session.chats.chat(id) == nil {
            _ = try? await session.chats.loadChat(id)
            try Task.checkCancellation()
        }
        prefetchSupergroups(ids.compactMap { session.chats.chat($0) })
    }

    private func prefetchSupergroups(_ chats: [ChatState]) {
        for chat in chats {
            guard case .chatTypeSupergroup(let supergroup) = chat.type, !requestedSupergroups.contains(supergroup.supergroupId) else {
                continue
            }
            requestedSupergroups.insert(supergroup.supergroupId)
            let id = supergroup.supergroupId
            Task {
                do {
                    _ = try await self.session.supergroups.load(id)
                } catch {
                    self.logger.error("supergroup failed: \(error.localizedDescription, privacy: .public)")
                }
            }
        }
    }

    private var paging: ChatListContent.Paging {
        if isLoadingMore {
            .loading
        } else if moreFailed {
            .failed
        } else {
            session.chats.hasMoreChats(in: list) ? .more : .exhausted
        }
    }

    private var archiveEntry: ChatListContent.ArchiveEntry? {
        guard let top = session.chats.orderedChats(in: .chatListArchive).first else {
            return nil
        }
        return ChatListContent.ArchiveEntry(top: rows(for: [top]).first)
    }

    private var searchContent: ChatListSearch? {
        guard let search = searchState else {
            return nil
        }
        return ChatListSearch(
            query: search.query,
            local: rows(for: search.localIds.compactMap { session.chats.chat($0) }),
            onServer: rows(for: search.onServerIds.compactMap { session.chats.chat($0) }),
            publicChats: rows(for: search.publicIds.compactMap { session.chats.chat($0) }),
            isLoadingGlobal: search.isLoadingGlobal,
            failure: search.failure
        )
    }

    private func loadArchivePreview() async {
        do {
            _ = try await session.chats.loadChats(.chatListArchive, limit: Self.pageSize)
        } catch {
            logger.error("archive preview failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    private func rows(for chats: [ChatState]) -> [ChatRow] {
        let factory = ChatRowFactory(session: session, now: Foundation.Date(), calendar: calendar)
        return chats.map { chat -> ChatRow in
            let revision = session.chats.revision(of: chat.id)
            let inputs = factory.inputs(for: chat)
            if let cached = rowCache[chat.id], cached.revision == revision, cached.inputs == inputs {
                return cached.row
            }
            rowBuildCount += 1
            let row = factory.row(for: chat, inputs: inputs)
            rowCache[chat.id] = CachedRow(revision: revision, inputs: inputs, row: row)
            return row
        }
    }

    private static func message(for error: any Error) -> String {
        if let tdError = error as? TDLibError {
            return tdError.message
        }
        return error.localizedDescription
    }
}
