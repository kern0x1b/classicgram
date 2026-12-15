import Foundation
import Testing
import TDLibSwift
import ClassicgramCoreTesting
@testable import ClassicgramCore

private final class CallCounter: @unchecked Sendable {
    private let lock = NSLock()
    private var value = 0

    func next() -> Int {
        lock.lock()
        defer { lock.unlock() }
        value += 1
        return value
    }
}

private func notificationSettings(useDefault: Bool, muteFor: Int32) -> ChatNotificationSettings {
    ChatNotificationSettings(
        useDefaultMuteFor: useDefault,
        muteFor: muteFor,
        useDefaultSound: true,
        soundId: 0,
        useDefaultShowPreview: true,
        showPreview: true,
        useDefaultMuteStories: true,
        muteStories: false,
        useDefaultStorySound: true,
        storySoundId: 0,
        useDefaultShowStoryPoster: true,
        showStoryPoster: true,
        useDefaultDisablePinnedMessageNotifications: true,
        disablePinnedMessageNotifications: false,
        useDefaultDisableMentionNotifications: true,
        disableMentionNotifications: false
    )
}

private func scopeSettings(muteFor: Int32) -> ScopeNotificationSettings {
    ScopeNotificationSettings(
        muteFor: muteFor,
        soundId: 0,
        showPreview: true,
        useDefaultMuteStories: true,
        muteStories: false,
        storySoundId: 0,
        showStoryPoster: true,
        disablePinnedMessageNotifications: false,
        disableMentionNotifications: false
    )
}

@MainActor
struct ChatListStoreTests {
    @Test func pagesAreRequestedUntilTdlibReportsTheEnd() async throws {
        let calls = CallCounter()
        let (session, transport) = makeSession { function in
            guard function == "loadChats" else { return nil }
            return calls.next() == 1 ? Ok() : TdError(code: 404, message: "Not Found")
        }

        #expect(try await session.chats.loadChats(.chatListMain) == true)
        #expect(session.chats.hasMoreChats(in: .chatListMain))
        #expect(try await session.chats.loadChats(.chatListMain) == false)
        #expect(session.chats.hasMoreChats(in: .chatListMain) == false)
        #expect(try requestBodies(transport.requests, function: "loadChats").count == 2)
    }

    @Test func exhaustedListStopsAskingTdlib() async throws {
        let (session, transport) = makeSession { function in
            function == "loadChats" ? TdError(code: 404, message: "Not Found") : nil
        }

        _ = try await session.chats.loadChats(.chatListArchive)
        #expect(try await session.chats.loadChats(.chatListArchive) == false)

        #expect(try requestBodies(transport.requests, function: "loadChats").count == 1)
        #expect(session.chats.hasMoreChats(in: .chatListMain))
    }

    @Test func overlappingLoadsShareOneRequest() async throws {
        let (session, transport) = makeSession { function in
            function == "loadChats" ? Ok() : nil
        }

        async let first = session.chats.loadChats(.chatListMain)
        async let second = session.chats.loadChats(.chatListMain)

        #expect(try await first == true)
        #expect(try await second == true)
        #expect(try requestBodies(transport.requests, function: "loadChats").count == 1)
    }

    @Test func chatsFollowTheScopeDefaultMuteUnlessTheChatOverridesIt() async throws {
        let (session, _) = makeSession { function in
            function == "getScopeNotificationSettings" ? scopeSettings(muteFor: 600) : nil
        }
        try await session.chats.loadNotificationDefaults()
        await session.process(.updateNewChat(UpdateNewChat(chat: try Fixtures.chat(id: 1))))
        await session.process(.updateNewChat(UpdateNewChat(chat: try Fixtures.chat(id: 2))))
        await session.process(.updateChatNotificationSettings(UpdateChatNotificationSettings(
            chatId: 2,
            notificationSettings: notificationSettings(useDefault: false, muteFor: 0)
        )))

        let followsDefault = try #require(session.chats.chat(1))
        let overridden = try #require(session.chats.chat(2))
        #expect(session.chats.isMuted(followsDefault))
        #expect(session.chats.isMuted(overridden) == false)
    }

    @Test func scopeUpdatesChangeTheDefaultOfThatScopeOnly() async throws {
        let (session, _) = makeSession()
        await session.process(.updateNewChat(UpdateNewChat(chat: try Fixtures.chat(id: 1))))
        await session.process(.updateScopeNotificationSettings(UpdateScopeNotificationSettings(
            scope: .notificationSettingsScopePrivateChats,
            notificationSettings: scopeSettings(muteFor: 300)
        )))
        #expect(session.chats.isMuted(try #require(session.chats.chat(1))))

        await session.process(.updateScopeNotificationSettings(UpdateScopeNotificationSettings(
            scope: .notificationSettingsScopePrivateChats,
            notificationSettings: scopeSettings(muteFor: 0)
        )))
        #expect(session.chats.isMuted(try #require(session.chats.chat(1))) == false)
    }
}

struct AvatarPaletteTests {
    @Test func everyIdMapsIntoThePalette() {
        #expect(AvatarPalette.plates.count == 8)
        #expect(AvatarPalette.slot(for: -1) == 1)
        #expect(AvatarPalette.slot(for: 8) == 0)
        #expect(AvatarPalette.slot(for: Int64.min) < AvatarPalette.plates.count)
    }

    @Test func emptyNameGetsAHashPlaceholder() {
        #expect(AvatarPalette.initials(for: "") == "#")
        #expect(AvatarPalette.initials(for: "jane") == "J")
    }
}
