import Foundation
import Testing
import TDLibSwift
@testable import ClassicgramCore

@MainActor
struct ChatStoreTests {
    @Test func chatListIsOrderedByPositionOrderDescending() async throws {
        let (session, _) = makeSession()
        for (id, order) in [(1, Int64(100)), (2, 300), (3, 200)] {
            await session.process(.updateNewChat(UpdateNewChat(chat: try Fixtures.chat(
                id: Int64(id),
                positions: [Fixtures.position(.chatListMain, order: order)]
            ))))
        }

        #expect(session.chats.orderedChats(in: .chatListMain).map(\.id) == [2, 3, 1])
    }

    @Test func chatsInAnotherListStayOutOfTheMainList() async throws {
        let (session, _) = makeSession()
        await session.process(.updateNewChat(UpdateNewChat(chat: try Fixtures.chat(
            id: 1,
            positions: [Fixtures.position(.chatListArchive, order: 50)]
        ))))
        await session.process(.updateNewChat(UpdateNewChat(chat: try Fixtures.chat(
            id: 2,
            positions: [Fixtures.position(.chatListMain, order: 10)]
        ))))

        #expect(session.chats.orderedChats(in: .chatListMain).map(\.id) == [2])
        #expect(session.chats.orderedChats(in: .chatListArchive).map(\.id) == [1])
    }

    @Test func positionUpdatesReorderAndZeroOrderRemovesTheChat() async throws {
        let (session, _) = makeSession()
        await session.process(.updateNewChat(UpdateNewChat(chat: try Fixtures.chat(
            id: 1,
            positions: [Fixtures.position(.chatListMain, order: 10)]
        ))))
        await session.process(.updateNewChat(UpdateNewChat(chat: try Fixtures.chat(
            id: 2,
            positions: [Fixtures.position(.chatListMain, order: 20)]
        ))))

        await session.process(.updateChatPosition(UpdateChatPosition(chatId: 1, position: Fixtures.position(.chatListMain, order: 30, pinned: true))))
        #expect(session.chats.orderedChats(in: .chatListMain).map(\.id) == [1, 2])
        #expect(session.chats.chat(1)?.position(in: .chatListMain)?.isPinned == true)

        await session.process(.updateChatPosition(UpdateChatPosition(chatId: 1, position: Fixtures.position(.chatListMain, order: 0))))
        #expect(session.chats.orderedChats(in: .chatListMain).map(\.id) == [2])
    }

    @Test func readAndTitleUpdatesChangeTheChat() async throws {
        let (session, _) = makeSession()
        await session.process(.updateNewChat(UpdateNewChat(chat: try Fixtures.chat(id: 1, title: "Old"))))

        await session.process(.updateChatTitle(UpdateChatTitle(chatId: 1, title: "New")))
        await session.process(.updateChatReadInbox(UpdateChatReadInbox(chatId: 1, lastReadInboxMessageId: 77, unreadCount: 3)))

        #expect(session.chats.chat(1)?.title == "New")
        #expect(session.chats.chat(1)?.unreadCount == 3)
        #expect(session.chats.chat(1)?.lastReadInboxMessageId == 77)
    }

    @Test func updatesForUnknownChatsAreIgnored() async throws {
        let (session, _) = makeSession()

        await session.process(.updateChatTitle(UpdateChatTitle(chatId: 9, title: "Ghost")))

        #expect(session.chats.chat(9) == nil)
    }

    @Test func loadChatsReportsWhenTheListIsExhausted() async throws {
        let (session, transport) = makeSession { function in
            function == "loadChats" ? TdError(code: 404, message: "Not Found") : nil
        }

        let hasMore = try await session.chats.loadChats(.chatListMain)

        #expect(hasMore == false)
        #expect(try requestBodies(transport.requests, function: "loadChats").count == 1)
    }

    @Test func loadChatCachesTheChatFromGetChat() async throws {
        let chat = try Fixtures.chat(id: 5, title: "Fetched")
        let (session, transport) = makeSession { function in
            function == "getChat" ? chat : nil
        }

        let first = try await session.chats.loadChat(5)
        let second = try await session.chats.loadChat(5)

        #expect(first.title == "Fetched")
        #expect(second == first)
        #expect(try requestBodies(transport.requests, function: "getChat").count == 1)
    }
}

@MainActor
struct FileStoreTests {
    @Test func filesAreCachedByUniqueIdNotByFileId() async throws {
        let (session, _) = makeSession()

        await session.process(.updateFile(UpdateFile(file: Fixtures.file(id: 7, uniqueId: "alpha", path: "/a.jpg", completed: true))))
        await session.process(.updateFile(UpdateFile(file: Fixtures.file(id: 7, uniqueId: "beta"))))

        #expect(session.files.localPath(uniqueId: "alpha") == "/a.jpg")
        #expect(session.files.localPath(uniqueId: "beta") == nil)
        #expect(session.files.file(uniqueId: "alpha")?.id == 7)
    }

    @Test func newFileIdForTheSameUniqueIdReplacesTheEntry() async throws {
        let (session, _) = makeSession()
        await session.process(.updateFile(UpdateFile(file: Fixtures.file(id: 7, uniqueId: "alpha"))))

        await session.process(.updateFile(UpdateFile(file: Fixtures.file(id: 12, uniqueId: "alpha", path: "/b.jpg", completed: true))))

        #expect(session.files.file(uniqueId: "alpha")?.id == 12)
        #expect(session.files.localPath(uniqueId: "alpha") == "/b.jpg")
    }

    @Test func progressComesFromDownloadedBytes() async throws {
        let (session, _) = makeSession()

        await session.process(.updateFile(UpdateFile(file: Fixtures.file(id: 3, uniqueId: "gamma", downloaded: 50, size: 200))))

        #expect(session.files.progress(uniqueId: "gamma") == 0.25)
    }

    @Test func downloadStoresTheStartedFileAndSkipsCompletedOnes() async throws {
        let started = Fixtures.file(id: 4, uniqueId: "delta", path: "/d.jpg", completed: true)
        let (session, transport) = makeSession { function in
            function == "downloadFile" ? started : nil
        }
        let file = Fixtures.file(id: 4, uniqueId: "delta")

        let first = try await session.files.download(file)
        let second = try await session.files.download(file)

        #expect(first == started)
        #expect(second == started)
        #expect(session.files.localPath(uniqueId: "delta") == "/d.jpg")
        #expect(try requestBodies(transport.requests, function: "downloadFile").count == 1)
    }
}

@MainActor
struct UserStoreTests {
    @Test func userUpdatesReplaceTheUserAndStatus() async throws {
        let (session, _) = makeSession()
        await session.process(.updateUser(UpdateUser(user: Fixtures.user(id: 7, firstName: "Ada"))))

        await session.process(.updateUserStatus(UpdateUserStatus(userId: 7, status: .userStatusOnline(UserStatusOnline(expires: 0)))))

        #expect(session.users.user(7)?.firstName == "Ada")
        #expect(session.users.status(of: 7) == .userStatusOnline(UserStatusOnline(expires: 0)))
    }

    @Test func optionUpdatesAreStoredAndEmptyValuesRemoveThem() async throws {
        let (session, _) = makeSession()

        await session.process(.updateOption(UpdateOption(name: "version", value: .optionValueString(OptionValueString(value: "1.0")))))
        #expect(session.options.value(named: "version") == .optionValueString(OptionValueString(value: "1.0")))

        await session.process(.updateOption(UpdateOption(name: "version", value: .optionValueEmpty)))
        #expect(session.options.value(named: "version") == nil)
    }
}
