import Foundation
import Testing
import TDLibSwift
@testable import ClassicgramChatList

@MainActor
struct ChatRowTests {
    @Test func changingOneChatRebuildsOnlyItsRow() async throws {
        let session = ChatListFixtures.session(answers: ChatListFixtures.answers(pages: [Ok()]))
        for (id, order) in [(Int64(1), Int64(30)), (2, 20), (3, 10)] {
            await session.process(.updateNewChat(UpdateNewChat(chat: try ChatListFixtures.chat(
                id: id,
                title: "Chat \(id)",
                positions: [ChatListFixtures.position(.chatListMain, order: order)]
            ))))
        }
        let model = ChatListModel(session: session)
        await model.load()
        #expect(model.content.rows.count == 3)
        let afterFirstBuild = model.rowBuildCount

        #expect(model.content.rows.count == 3)
        #expect(model.rowBuildCount == afterFirstBuild)

        await session.process(.updateChatTitle(UpdateChatTitle(chatId: 2, title: "Renamed")))

        let titles = model.content.rows.map(\.title)
        #expect(titles == ["Chat 1", "Renamed", "Chat 3"])
        #expect(model.rowBuildCount == afterFirstBuild + 1)
    }

    @Test func outgoingMessageShowsReadOnceThePeerReadIt() async throws {
        let session = ChatListFixtures.session()
        let message = try ChatListFixtures.message(id: 5, senderId: 9, outgoing: true, date: 1_700_000_000, text: "Sent")
        await session.process(.updateNewChat(UpdateNewChat(chat: try ChatListFixtures.chat(
            id: 9,
            title: "Peer",
            positions: [ChatListFixtures.position(.chatListMain, order: 1)],
            lastMessage: message,
            readOutbox: 5
        ))))
        await session.process(.updateNewChat(UpdateNewChat(chat: try ChatListFixtures.chat(
            id: 10,
            title: "Unread peer",
            positions: [ChatListFixtures.position(.chatListMain, order: 2)],
            lastMessage: try ChatListFixtures.message(id: 6, senderId: 10, outgoing: true, date: 1_700_000_000, text: "Sent"),
            readOutbox: 0
        ))))
        let model = ChatListModel(session: session)

        let rows = model.content.rows
        #expect(rows.first { $0.id == 9 }?.status == .read)
        #expect(rows.first { $0.id == 10 }?.status == .sent)
    }

    @Test func serviceMessagesReplaceTheirText() async throws {
        let session = ChatListFixtures.session()
        let message = try ChatListFixtures.message(
            senderId: 7,
            date: 1_700_000_000,
            text: "",
            content: ["@type": "messageChatChangeTitle", "title": "Moved"]
        )
        await session.process(.updateUser(UpdateUser(user: ChatListFixtures.user(id: 7, firstName: "Anna"))))
        await session.process(.updateNewChat(UpdateNewChat(chat: try ChatListFixtures.chat(
            id: 3,
            title: "Study Group",
            positions: [ChatListFixtures.position(.chatListMain, order: 5)],
            lastMessage: message,
            group: true
        ))))
        let model = ChatListModel(session: session)

        #expect(model.content.rows.first?.previewText == "Anna: Anna changed group name to \"Moved\"")
    }

    @Test func renamingAMemberUpdatesTheServiceLineWithoutAChatUpdate() async throws {
        let session = ChatListFixtures.session()
        let message = try ChatListFixtures.message(
            senderId: 7,
            date: 1_700_000_000,
            text: "",
            content: ["@type": "messageChatDeleteMember", "user_id": 9, "is_current_user": false]
        )
        await session.process(.updateUser(UpdateUser(user: ChatListFixtures.user(id: 7, firstName: "Anna"))))
        await session.process(.updateUser(UpdateUser(user: ChatListFixtures.user(id: 9, firstName: "Pavel"))))
        await session.process(.updateNewChat(UpdateNewChat(chat: try ChatListFixtures.chat(
            id: 3,
            title: "Study Group",
            positions: [ChatListFixtures.position(.chatListMain, order: 5)],
            lastMessage: message,
            group: true
        ))))
        let model = ChatListModel(session: session)
        #expect(model.content.rows.first?.previewText == "Anna: Anna removed Pavel")

        await session.process(.updateUser(UpdateUser(user: ChatListFixtures.user(id: 9, firstName: "Pasha"))))

        #expect(model.content.rows.first?.previewText == "Anna: Anna removed Pasha")
    }
}
