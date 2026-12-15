import ClassicgramCore
import Foundation
import TDLibSwift

@MainActor
struct ChatRowFactory {
    struct Inputs: Equatable {
        let isMuted: Bool
        let photo: ChatPhoto?
        let senderName: String?
        let isOnline: Bool
        let isPremium: Bool
        let credibility: ChatRowCredibility?
        let day: Foundation.Date
    }

    let session: AccountSession
    let now: Foundation.Date
    let calendar: Calendar

    func inputs(for chat: ChatState) -> Inputs {
        let user = privateUser(chat)
        let sender = chat.lastMessage.map { ChatServiceText.senderUserId($0) } ?? 0
        return Inputs(
            isMuted: session.chats.isMuted(chat),
            photo: photo(for: chat),
            senderName: sender == 0 ? nil : session.users.user(sender)?.firstName,
            isOnline: isOnline(chat),
            isPremium: user?.isPremium ?? false,
            credibility: credibility(user),
            day: calendar.startOfDay(for: now)
        )
    }

    func row(for chat: ChatState, inputs: Inputs) -> ChatRow {
        let isSecret = chat.notificationScope == .notificationSettingsScopePrivateChats && isSecretChat(chat)
        let isGroup = chat.notificationScope != .notificationSettingsScopePrivateChats
        let draft = ChatPreview.draftText(chat.draftMessage).flatMap { $0.isEmpty ? nil : $0 }
        let preview = chat.lastMessage.map { message in
            ChatPreview.text(for: message, isGroup: isGroup, isSecret: isSecret) { self.session.users.user($0)?.firstName }
        } ?? ""
        return ChatRow(
            id: chat.id,
            title: chat.title,
            draftText: draft,
            previewText: preview,
            date: ChatPreview.dateText(unixTime: chat.lastMessage?.date ?? 0, now: now, calendar: calendar),
            unreadCount: Int(chat.unreadCount),
            isMarkedUnread: chat.unreadCount <= 0 && chat.isMarkedAsUnread,
            isMuted: inputs.isMuted,
            isPinned: chat.position(in: .chatListMain)?.isPinned ?? false,
            photo: inputs.photo,
            isSecret: isSecret,
            isGroup: isGroup,
            isOnline: inputs.isOnline,
            isPremium: inputs.isPremium,
            credibility: inputs.credibility,
            status: status(for: chat, hasDraft: draft != nil),
            hasMention: chat.unreadMentionCount > 0,
            hasReaction: chat.unreadReactionCount > 0
        )
    }

    private func status(for chat: ChatState, hasDraft: Bool) -> ChatRowStatus {
        guard !hasDraft, let message = chat.lastMessage, message.isOutgoing else {
            return .none
        }
        if case .messageSendingStateFailed = message.sendingState {
            return .failed
        }
        if message.sendingState != nil {
            return .pending
        }
        guard !isSavedMessages(chat), chat.notificationScope != .notificationSettingsScopeChannelChats else {
            return .none
        }
        return message.id != 0 && chat.lastReadOutboxMessageId >= message.id ? .read : .sent
    }

    private func isSavedMessages(_ chat: ChatState) -> Bool {
        isPrivateChat(chat) && session.meId == chat.id
    }

    private func isOnline(_ chat: ChatState) -> Bool {
        guard isPrivateChat(chat), !isSavedMessages(chat) else {
            return false
        }
        if case .userStatusOnline = session.users.status(of: chat.id) {
            return true
        }
        return false
    }

    private func credibility(_ user: User?) -> ChatRowCredibility? {
        guard let status = user?.verificationStatus else {
            return nil
        }
        if status.isScam {
            return .scam
        }
        if status.isFake {
            return .fake
        }
        return status.isVerified ? .verified : nil
    }

    private func privateUser(_ chat: ChatState) -> User? {
        isPrivateChat(chat) ? session.users.user(chat.id) : nil
    }

    private func isPrivateChat(_ chat: ChatState) -> Bool {
        if case .chatTypePrivate = chat.type {
            return true
        }
        return false
    }

    private func isSecretChat(_ chat: ChatState) -> Bool {
        if case .chatTypeSecret = chat.type {
            return true
        }
        return false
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
