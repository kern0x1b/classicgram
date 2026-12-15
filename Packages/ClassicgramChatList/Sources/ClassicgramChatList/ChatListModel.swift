import ClassicgramCore
import Foundation
import Observation
import TDLibSwift
import os

@Observable
@MainActor
public final class ChatListModel {
    public private(set) var state: ChatListContent.State = .loading
    private var isLoadingMore = false
    private var moreFailed = false

    @ObservationIgnored private let session: AccountSession
    @ObservationIgnored private let calendar: Calendar
    @ObservationIgnored private let logger = Logger(subsystem: "ClassicgramChatList", category: "ChatListModel")
    @ObservationIgnored private var isLoading = false

    private static let pageSize: Int32 = 30

    public init(session: AccountSession, calendar: Calendar = .current) {
        self.session = session
        self.calendar = calendar
    }

    public var content: ChatListContent {
        ChatListContent(state: state, rows: rows, paging: paging)
    }

    public var actions: ChatListActions {
        ChatListActions(
            load: { await self.load() },
            loadMore: { await self.loadMore() },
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
            _ = try await session.chats.loadChats(.chatListMain, limit: Self.pageSize)
        } catch {
            state = .failed(Self.message(for: error))
            return
        }
        state = .loaded
        do {
            try await session.chats.loadNotificationDefaults()
        } catch {
            logger.error("notification defaults failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    public func loadMore() async {
        guard state == .loaded, !isLoadingMore, session.chats.hasMoreChats(in: .chatListMain) else {
            return
        }
        isLoadingMore = true
        moreFailed = false
        defer { isLoadingMore = false }
        do {
            _ = try await session.chats.loadChats(.chatListMain, limit: Self.pageSize)
        } catch {
            logger.error("loading more chats failed: \(error.localizedDescription, privacy: .public)")
            moreFailed = true
        }
    }

    public func downloadPhoto(_ photo: ChatPhoto) async {
        do {
            _ = try await session.files.download(photo.file)
        } catch {
            logger.error("chat photo failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    private var paging: ChatListContent.Paging {
        if isLoadingMore {
            .loading
        } else if moreFailed {
            .failed
        } else {
            session.chats.hasMoreChats(in: .chatListMain) ? .more : .exhausted
        }
    }

    private var rows: [ChatRow] {
        let factory = ChatRowFactory(session: session, now: Foundation.Date(), calendar: calendar)
        return session.chats.orderedChats(in: .chatListMain).map(factory.row(for:))
    }

    private static func message(for error: any Error) -> String {
        if let tdError = error as? TDLibError {
            return tdError.message
        }
        return error.localizedDescription
    }
}
