import Foundation
import Testing
import TDLibSwift
@testable import ClassicgramCore

@MainActor
struct ChatRevisionTests {
    @Test func onlyTheChangedChatGetsANewRevision() async throws {
        let (session, _) = makeSession()
        await session.process(.updateNewChat(UpdateNewChat(chat: try Fixtures.chat(id: 1))))
        await session.process(.updateNewChat(UpdateNewChat(chat: try Fixtures.chat(id: 2))))
        let before = session.chats.revision(of: 2)

        await session.process(.updateChatTitle(UpdateChatTitle(chatId: 1, title: "Renamed")))

        #expect(session.chats.revision(of: 1) > 0)
        #expect(session.chats.revision(of: 2) == before)
    }

    @Test func readUpdatesBumpTheRevisionOfTheirChat() async throws {
        let (session, _) = makeSession()
        await session.process(.updateNewChat(UpdateNewChat(chat: try Fixtures.chat(id: 1))))
        let before = session.chats.revision(of: 1)

        await session.process(.updateChatReadInbox(UpdateChatReadInbox(chatId: 1, lastReadInboxMessageId: 5, unreadCount: 0)))

        #expect(session.chats.revision(of: 1) > before)
    }
}
