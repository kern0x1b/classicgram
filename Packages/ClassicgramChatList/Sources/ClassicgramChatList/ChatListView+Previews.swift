import SwiftUI

extension ChatListActions {
    static let inert = ChatListActions(load: {}, loadMore: {}, search: { _ in }, downloadPhoto: { _ in })
}

extension ChatListContent {
    static let previewRows: [ChatRow] = [
        ChatRow(
            id: 1,
            title: "Anna Sample",
            draftText: nil,
            previewText: "See you at the station at nine",
            date: "9:41",
            unreadCount: 2,
            isMarkedUnread: false,
            isMuted: false,
            isPinned: false,
            photo: nil
        ),
        ChatRow(
            id: 2,
            title: "Pavel Test",
            draftText: "Let me check the numbers and",
            previewText: "",
            date: "Mon",
            unreadCount: 0,
            isMarkedUnread: false,
            isMuted: false,
            isPinned: true,
            photo: nil
        ),
        ChatRow(
            id: 3,
            title: "Weekend Fixtures",
            draftText: nil,
            previewText: "Maria Fixture: photo that everybody liked a lot, see the attachment",
            date: "12/01/26",
            unreadCount: 1200,
            isMarkedUnread: false,
            isMuted: true,
            isPinned: false,
            photo: nil
        ),
        ChatRow(
            id: 4,
            title: "Lena Mock",
            draftText: nil,
            previewText: "Sticker 🙂",
            date: "11:02",
            unreadCount: 0,
            isMarkedUnread: true,
            isMuted: false,
            isPinned: false,
            photo: nil
        ),
    ]

    static let previewLoaded = ChatListContent(state: .loaded, rows: previewRows, paging: .more)

    static let previewEmpty = ChatListContent(state: .loaded, rows: [], paging: .exhausted)

    static let previewFailed = ChatListContent(state: .failed("Unauthorized"), rows: [], paging: .exhausted)
}

#Preview("Loaded") {
    NavigationStack {
        ChatListScreen(content: .previewLoaded, actions: .inert, onSelect: { _ in })
    }
}

#Preview("Empty") {
    NavigationStack {
        ChatListScreen(content: .previewEmpty, actions: .inert, onSelect: { _ in })
    }
}

#Preview("Error") {
    NavigationStack {
        ChatListScreen(content: .previewFailed, actions: .inert, onSelect: { _ in })
    }
}
