import Foundation
import TDLibSwift

enum ChatServiceText {
    static func line(for message: Message, isChannel: Bool, isSecret: Bool, userName: (Int64) -> String?) -> String? {
        let named = userName(senderUserId(message))
        let who = named ?? localized("Contacts.UnknownName")
        let mine = message.isOutgoing
        let senderId = senderUserId(message)

        if case .messageBasicGroupChatCreate(let created) = message.content {
            return creation(title: created.title, who: named, isChannel: isChannel)
        }
        if case .messageSupergroupChatCreate(let created) = message.content {
            return creation(title: created.title, who: named, isChannel: isChannel)
        }
        if case .messageChatChangeTitle(let change) = message.content {
            if named != nil && !isChannel {
                return format("Notification.ChangedGroupName", [who, change.title])
            }
            return format("Channel.MessageTitleUpdated", [change.title])
        }
        if case .messageChatChangePhoto(let change) = message.content {
            let video = change.photo.animation != nil
            if isChannel {
                return localized(video ? "Channel.MessageVideoUpdated" : "Channel.MessagePhotoUpdated")
            }
            if named != nil {
                return format(video ? "Notification.ChangedGroupVideo" : "Notification.ChangedGroupPhoto", [who])
            }
            return localized(video ? "Group.MessageVideoUpdated" : "Group.MessagePhotoUpdated")
        }
        if case .messageChatDeletePhoto = message.content {
            if isChannel {
                return localized("Channel.MessagePhotoRemoved")
            }
            if named != nil {
                return format("Notification.RemovedGroupPhoto", [who])
            }
            return localized("Group.MessagePhotoRemoved")
        }
        if case .messageChatAddMembers(let added) = message.content {
            if added.memberUserIds == [senderId] {
                return format(isChannel ? "Notification.JoinedChannel" : "Notification.JoinedChat", [who])
            }
            let invited = added.memberUserIds.map { userName($0) ?? localized("Contacts.UnknownName") }
            return format("Notification.Invited", [who, invited.joined(separator: ", ")])
        }
        if case .messageChatDeleteMember(let removed) = message.content {
            if removed.userId == senderId {
                return format(isChannel ? "Notification.LeftChannel" : "Notification.LeftChat", [who])
            }
            return format("Notification.Kicked", [who, userName(removed.userId) ?? localized("Contacts.UnknownName")])
        }
        if case .messageChatJoinByLink = message.content {
            return mine ? localized("Notification.JoinedGroupByLinkYou") : format("Notification.JoinedGroupByLink", [who])
        }
        if case .messagePinMessage = message.content {
            return format("Message.PinnedGenericMessage", [who])
        }
        if case .messageScreenshotTaken = message.content, isSecret {
            return mine ? localized("Notification.SecretChatMessageScreenshotSelf") : format("Notification.SecretChatMessageScreenshot", [who])
        }
        return nil
    }

    static func senderUserId(_ message: Message) -> Int64 {
        if case .messageSenderUser(let sender) = message.senderId {
            return sender.userId
        }
        return 0
    }

    private static func creation(title: String, who: String?, isChannel: Bool) -> String {
        if isChannel {
            return localized("Notification.CreatedChannel")
        }
        if let who, !title.isEmpty {
            return format("Notification.CreatedChatWithTitle", [who, title])
        }
        if let who {
            return format("Notification.CreatedChat", [who])
        }
        return localized("Notification.CreatedGroup")
    }

    private static func localized(_ key: String) -> String {
        ChatListText.string(String.LocalizationValue(key))
    }

    private static func format(_ key: String, _ arguments: [String]) -> String {
        String(format: localized(key), arguments: arguments.map { $0 as CVarArg })
    }
}
