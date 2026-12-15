import ClassicgramCore
import Foundation
import Testing
import TDLibSwift
@testable import ClassicgramChatList

@MainActor
struct ChatListSearchTests {
    @Test func searchSplitsLocalServerAndPublicResults() async throws {
        let session = ChatListFixtures.session(answers: { function in
            switch function {
            case "searchChats": Chats(totalCount: 1, chatIds: [1])
            case "searchChatsOnServer": Chats(totalCount: 2, chatIds: [1, 2])
            case "searchPublicChats": Chats(totalCount: 1, chatIds: [3])
            default: nil
            }
        })
        for (id, title) in [(Int64(1), "Local"), (2, "Global"), (3, "Public")] {
            await session.process(.updateNewChat(UpdateNewChat(chat: try ChatListFixtures.chat(id: id, title: title))))
        }
        let model = ChatListModel(session: session)

        await model.actions.search("lo")

        let search = try #require(model.content.search)
        #expect(search.query == "lo")
        #expect(search.local.map(\.title) == ["Local"])
        #expect(search.onServer.map(\.title) == ["Global"])
        #expect(search.publicChats.map(\.title) == ["Public"])
        #expect(search.isLoadingGlobal == false)
        #expect(search.failure == nil)
    }

    @Test func blankQueryClearsTheSearch() async throws {
        let session = ChatListFixtures.session(answers: { function in
            function == "searchChats" ? Chats(totalCount: 0, chatIds: []) : nil
        })
        let model = ChatListModel(session: session)

        await model.actions.search("   ")

        #expect(model.content.search == nil)
    }

    @Test func archiveRowShowsTheLatestArchivedChat() async throws {
        let session = ChatListFixtures.session(answers: ChatListFixtures.answers(pages: [Ok()]))
        await session.process(.updateNewChat(UpdateNewChat(chat: try ChatListFixtures.chat(
            id: 5,
            title: "Archived",
            positions: [ChatListFixtures.position(.chatListArchive, order: 9)]
        ))))
        let model = ChatListModel(session: session)

        await model.load()

        #expect(model.content.archive?.top?.title == "Archived")
    }

    @Test func archiveScreenListsArchivedChats() async throws {
        let session = ChatListFixtures.session(answers: ChatListFixtures.answers(pages: [Ok()]))
        await session.process(.updateNewChat(UpdateNewChat(chat: try ChatListFixtures.chat(
            id: 5,
            title: "Archived",
            positions: [ChatListFixtures.position(.chatListArchive, order: 9)]
        ))))
        let model = ChatListModel(session: session, list: .chatListArchive)

        await model.load()

        #expect(model.content.rows.map(\.title) == ["Archived"])
        #expect(model.content.archive == nil)
    }
}
