import ClassicgramCore
import Foundation

@MainActor
struct ChatRowFactory {
    let session: AccountSession
    let now: Foundation.Date
    let calendar: Calendar

    func row(for chat: ChatState) -> ChatRow {
        let isGroup = chat.notificationScope != .notificationSettingsScopePrivateChats
        let draft = ChatPreview.draftText(chat.draftMessage).flatMap { $0.isEmpty ? nil : $0 }
        let preview = chat.lastMessage.map { message in
            ChatPreview.text(for: message, isGroup: isGroup) { self.session.users.user($0)?.firstName }
        } ?? ""
        return ChatRow(
            id: chat.id,
            title: chat.title,
            draftText: draft,
            previewText: preview,
            date: ChatPreview.dateText(unixTime: chat.lastMessage?.date ?? 0, now: now, calendar: calendar),
            unreadCount: Int(chat.unreadCount),
            isMarkedUnread: chat.unreadCount <= 0 && chat.isMarkedAsUnread,
            isMuted: session.chats.isMuted(chat),
            isPinned: chat.position(in: .chatListMain)?.isPinned ?? false,
            photo: photo(for: chat)
        )
    }

    private func photo(for chat: ChatState) -> ChatPhoto? {
        guard let small = chat.photo?.small, !small.remote.uniqueId.isEmpty else {
            return nil
        }
        let uniqueId = small.remote.uniqueId
        return ChatPhoto(
            uniqueId: uniqueId,
            file: session.files.file(uniqueId: uniqueId) ?? small,
            path: session.files.localPath(uniqueId: uniqueId)
        )
    }
}
