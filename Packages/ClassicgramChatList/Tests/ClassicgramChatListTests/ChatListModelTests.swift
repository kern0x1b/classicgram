import ClassicgramCore
import Foundation
import Testing
import TDLibSwift
@testable import ClassicgramChatList

@MainActor
struct ChatListModelTests {
    @Test func loadedListShowsChatsInPositionOrder() async throws {
        let session = ChatListFixtures.session(answers: ChatListFixtures.answers(pages: [Ok()]))
        await session.process(.updateNewChat(UpdateNewChat(chat: try ChatListFixtures.chat(
            id: 1,
            title: "Older",
            positions: [ChatListFixtures.position(.chatListMain, order: 10)]
        ))))
        await session.process(.updateNewChat(UpdateNewChat(chat: try ChatListFixtures.chat(
            id: 2,
            title: "Newer",
            positions: [ChatListFixtures.position(.chatListMain, order: 20)]
        ))))
        let model = ChatListModel(session: session)

        await model.load()

        #expect(model.content.state == .loaded)
        #expect(model.content.rows.map(\.title) == ["Newer", "Older"])
    }

    @Test func accountWithoutChatsIsLoadedAndHasNoMorePages() async throws {
        let session = ChatListFixtures.session(answers: ChatListFixtures.answers(pages: []))
        let model = ChatListModel(session: session)

        await model.load()

        #expect(model.content.state == .loaded)
        #expect(model.content.rows.isEmpty)
        #expect(model.content.paging == .exhausted)
    }

    @Test func failedLoadShowsTheErrorAndRetryRecovers() async throws {
        let session = ChatListFixtures.session(answers: ChatListFixtures.answers(pages: [
            TdError(code: 500, message: "Network down"),
            Ok(),
        ]))
        let model = ChatListModel(session: session)

        await model.load()
        #expect(model.content.state == .failed("Network down"))

        await model.load()
        #expect(model.content.state == .loaded)
    }

    @Test func rowsCarryUnreadPinnedMutedAndDraftState() async throws {
        let session = ChatListFixtures.session(answers: ChatListFixtures.answers(pages: [Ok()], scopeMuteFor: 600))
        await session.process(.updateNewChat(UpdateNewChat(chat: try ChatListFixtures.chat(
            id: 1,
            title: "Pinned",
            positions: [ChatListFixtures.position(.chatListMain, order: 30, pinned: true)],
            unread: 3,
            draft: "Half written",
            notificationMuteFor: 300
        ))))
        await session.process(.updateNewChat(UpdateNewChat(chat: try ChatListFixtures.chat(
            id: 2,
            title: "Follows scope",
            positions: [ChatListFixtures.position(.chatListMain, order: 20)]
        ))))
        let model = ChatListModel(session: session)

        await model.load()

        let rows = model.content.rows
        #expect(rows.map(\.id) == [1, 2])
        #expect(rows[0].isPinned)
        #expect(rows[0].unreadCount == 3)
        #expect(rows[0].draftText == "Half written")
        #expect(rows[0].isMuted)
        #expect(rows[1].isPinned == false)
        #expect(rows[1].unreadCount == 0)
        #expect(rows[1].isMuted)
    }

    @Test func loadMoreFetchesTheNextPageUntilTdlibReportsTheEnd() async throws {
        let session = ChatListFixtures.session(answers: ChatListFixtures.answers(pages: [Ok()]))
        let model = ChatListModel(session: session)
        await model.load()
        #expect(model.content.paging == .more)

        await model.loadMore()

        #expect(model.content.paging == .exhausted)
    }

    @Test func rowsShowTheLastMessageWithItsAuthorInGroups() async throws {
        let session = ChatListFixtures.session(answers: ChatListFixtures.answers(pages: [Ok()]))
        await session.process(.updateUser(UpdateUser(user: ChatListFixtures.user(id: 7, firstName: "Anna"))))
        await session.process(.updateNewChat(UpdateNewChat(chat: try ChatListFixtures.chat(
            id: 3,
            title: "Study Group",
            positions: [ChatListFixtures.position(.chatListMain, order: 5)],
            lastMessage: try ChatListFixtures.message(senderId: 7, date: 1_700_000_000, text: "Meeting moved"),
            group: true
        ))))
        let model = ChatListModel(session: session)

        await model.load()

        #expect(model.content.rows.first?.previewText == "Anna: Meeting moved")
    }
}
