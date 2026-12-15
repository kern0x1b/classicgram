import ClassicgramCore
import Foundation
import Testing
import TDLibSwift
@testable import ClassicgramChatList

struct ChatPreviewTests {
    @Test func groupMessagesNameTheSender() throws {
        let message = try ChatListFixtures.message(senderId: 7, date: 1_700_000_000, text: "Hello")

        let text = ChatPreview.text(for: message, isGroup: true, names: names { $0 == 7 ? "Anna" : nil })

        #expect(text == "Anna: Hello")
    }

    @Test func outgoingGroupMessagesAreMarkedAsYou() throws {
        let message = try ChatListFixtures.message(senderId: 9, outgoing: true, date: 1_700_000_000, text: "Hello")

        let text = ChatPreview.text(for: message, isGroup: true, names: names { _ in "Ignored" })

        #expect(text == "\(ClassicgramText.string("DialogList.You")): Hello")
    }

    @Test func privateMessagesHaveNoAuthor() throws {
        let message = try ChatListFixtures.message(senderId: 7, date: 1_700_000_000, text: "Hello")

        #expect(ChatPreview.text(for: message, isGroup: false, names: names { _ in "Anna" }) == "Hello")
    }

    private func names(_ user: @escaping (Int64) -> String?) -> ServiceMessageText.Names {
        ServiceMessageText.Names(user: user, chat: { _ in nil }, myUserId: nil)
    }

    @Test func linesOfTextCollapseIntoOneLine() {
        #expect(ChatPreview.singleLine("first\n\nsecond\n") == "first second")
    }

    @Test func largeUnreadCountsShortenToThousands() {
        #expect(ChatPreview.unreadText(999) == "999")
        #expect(ChatPreview.unreadText(1200) == "1K")
    }

    @Test func missingDateHasNoText() {
        #expect(ChatPreview.dateText(unixTime: 0, now: Foundation.Date(), calendar: .current) == "")
    }

    @Test func messagesFromToday() {
        let now = Foundation.Date()
        let unix = Int32(now.timeIntervalSince1970)

        let text = ChatPreview.dateText(unixTime: unix, now: now, calendar: .current)

        #expect(text == now.formatted(date: .omitted, time: .shortened))
    }

    @Test func messagesFromThisWeekShowTheWeekday() {
        let now = Foundation.Date()
        let threeDaysAgo = Calendar.current.date(byAdding: .day, value: -3, to: now) ?? now
        let unix = Int32(threeDaysAgo.timeIntervalSince1970)

        let text = ChatPreview.dateText(unixTime: unix, now: now, calendar: .current)

        #expect(text == threeDaysAgo.formatted(.dateTime.weekday(.abbreviated)))
    }

    @Test func olderMessagesShowTheDate() {
        let now = Foundation.Date()
        let monthAgo = Calendar.current.date(byAdding: .day, value: -30, to: now) ?? now
        let unix = Int32(monthAgo.timeIntervalSince1970)

        let text = ChatPreview.dateText(unixTime: unix, now: now, calendar: .current)

        #expect(text == monthAgo.formatted(date: .numeric, time: .omitted))
    }
}
