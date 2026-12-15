import ClassicgramCore
import Foundation
import TDLibSwift

enum ChatPreview {
    static func singleLine(_ text: String) -> String {
        text.split(whereSeparator: \.isNewline)
            .joined(separator: " ")
            .trimmingCharacters(in: .whitespaces)
    }

    static func text(for message: Message, isGroup: Bool, names: ServiceMessageText.Names) -> String {
        let body = ServiceMessageText.line(for: message, isChannel: message.isChannelPost, names: names)
            ?? label(for: message.content)
        guard isGroup, !message.isChannelPost else {
            return body
        }
        let author: String?
        if message.isOutgoing {
            author = ClassicgramText.string("DialogList.You")
        } else if case .messageSenderUser(let sender) = message.senderId {
            author = names.user(sender.userId)
        } else {
            author = nil
        }
        guard let author, !author.isEmpty else {
            return body
        }
        return "\(author): \(body)"
    }

    static func label(for content: MessageContent) -> String {
        switch content {
        case .messageText(let text):
            singleLine(text.text.text)
        case .messagePhoto:
            ClassicgramText.string("Message.Photo")
        case .messageVideo:
            ClassicgramText.string("Message.Video")
        case .messageAnimation:
            ClassicgramText.string("Message.Animation")
        case .messageAudio:
            ClassicgramText.string("Message.File")
        case .messageDocument(let document):
            document.document.fileName.isEmpty ? ClassicgramText.string("Message.File") : document.document.fileName
        case .messageVoiceNote:
            ClassicgramText.string("Message.Audio")
        case .messageVideoNote:
            ClassicgramText.string("Message.VideoMessage")
        case .messageSticker(let sticker):
            emojiLabel(sticker.sticker.emoji, key: "Message.StickerText", fallback: "Message.Sticker")
        case .messageAnimatedEmoji(let animated):
            emojiLabel(animated.emoji, key: "Message.StickerText", fallback: "Message.Sticker")
        case .messageDice(let dice):
            dice.emoji.isEmpty ? ClassicgramText.string("Message.Dice") : dice.emoji
        case .messageContact:
            ClassicgramText.string("Message.Contact")
        case .messageLocation, .messageVenue:
            ClassicgramText.string("Message.Location")
        case .messageLiveLocation:
            ClassicgramText.string("Message.LiveLocation")
        case .messagePoll(let poll):
            poll.poll.question.text.isEmpty ? ClassicgramText.string("Watch.Message.Poll") : poll.poll.question.text
        case .messageGame:
            ClassicgramText.string("Message.Game")
        case .messageStory:
            ClassicgramText.string("Message.Story")
        case .messagePaidMedia:
            ClassicgramText.string("Message.PaidMedia")
        case .messageRichMessage:
            ClassicgramText.string("Attachment.Article")
        case .messageChecklist:
            ClassicgramText.string("Attachment.Todo")
        case .messageExpiredPhoto:
            ClassicgramText.string("Message.ImageExpired")
        case .messageExpiredVideo:
            ClassicgramText.string("Message.VideoExpired")
        case .messageExpiredVoiceNote:
            ClassicgramText.string("Message.VoiceMessageExpired")
        case .messageExpiredVideoNote:
            ClassicgramText.string("Message.VideoMessageExpired")
        case .messageStakeDice,
            .messageWidget,
            .messageInvoice,
            .messageCall,
            .messageGroupCall,
            .messageVideoChatScheduled,
            .messageVideoChatStarted,
            .messageVideoChatEnded,
            .messageInviteVideoChatParticipants,
            .messagePollOptionAdded,
            .messagePollOptionDeleted,
            .messageBasicGroupChatCreate,
            .messageSupergroupChatCreate,
            .messageChatChangeTitle,
            .messageChatChangePhoto,
            .messageChatDeletePhoto,
            .messageChatOwnerLeft,
            .messageChatOwnerChanged,
            .messageChatHasProtectedContentToggled,
            .messageChatHasProtectedContentDisableRequested,
            .messageChatAddMembers,
            .messageChatJoinByLink,
            .messageChatJoinByRequest,
            .messageChatJoinFromCommunity,
            .messageChatDeleteMember,
            .messageChatAddedToCommunity,
            .messageChatRemovedFromCommunity,
            .messageChatUpgradeTo,
            .messageChatUpgradeFrom,
            .messagePinMessage,
            .messageScreenshotTaken,
            .messageChatSetBackground,
            .messageChatSetTheme,
            .messageChatSetMessageAutoDeleteTime,
            .messageChatBoost,
            .messageForumTopicCreated,
            .messageForumTopicEdited,
            .messageForumTopicIsClosedToggled,
            .messageForumTopicIsHiddenToggled,
            .messageSuggestProfilePhoto,
            .messageSuggestBirthdate,
            .messageCustomServiceAction,
            .messageGameScore,
            .messageManagedBotCreated,
            .messageBotInvite,
            .messagePaymentSuccessful,
            .messagePaymentSuccessfulBot,
            .messagePaymentRefunded,
            .messageGiftedPremium,
            .messagePremiumGiftCode,
            .messageGiveawayCreated,
            .messageGiveaway,
            .messageGiveawayCompleted,
            .messageGiveawayWinners,
            .messageGiftedStars,
            .messageGiftedGrams,
            .messageGiveawayPrizeStars,
            .messageTonWalletTransfer,
            .messageTonConnectRequest,
            .messageGift,
            .messageUpgradedGift,
            .messageRefundedUpgradedGift,
            .messageUpgradedGiftPurchaseOffer,
            .messageUpgradedGiftPurchaseOfferRejected,
            .messageUpgradedGiftOnChainPurchaseOffer,
            .messagePaidMessagesRefunded,
            .messagePaidMessagePriceChanged,
            .messageDirectMessagePriceChanged,
            .messageUnpaidMessagesAllowedByLink,
            .messageChecklistTasksDone,
            .messageChecklistTasksAdded,
            .messageSuggestedPostApprovalFailed,
            .messageSuggestedPostApproved,
            .messageSuggestedPostDeclined,
            .messageSuggestedPostPaid,
            .messageSuggestedPostRefunded,
            .messageContactRegistered,
            .messageUsersShared,
            .messageChatShared,
            .messageBotWriteAccessAllowed,
            .messageWebAppDataSent,
            .messageWebAppDataReceived,
            .messagePassportDataSent,
            .messagePassportDataReceived,
            .messageProximityAlertTriggered,
            .messageUnsupported:
            ""
        }
    }

    static func draftText(_ draft: DraftMessage?) -> String? {
        guard let draft, case .draftMessageContentText(let text) = draft.content else {
            return nil
        }
        return singleLine(text.text.text)
    }

    static func dateText(unixTime: Int32, now: Foundation.Date, calendar: Calendar) -> String {
        guard unixTime > 0 else {
            return ""
        }
        let date = Foundation.Date(timeIntervalSince1970: TimeInterval(unixTime))
        if calendar.isDate(date, inSameDayAs: now) {
            return date.formatted(date: .omitted, time: .shortened)
        }
        let days = calendar.dateComponents(
            [.day],
            from: calendar.startOfDay(for: date),
            to: calendar.startOfDay(for: now)
        ).day ?? 0
        if calendar.isDate(date, equalTo: now, toGranularity: .year), (1...6).contains(days) {
            return date.formatted(.dateTime.weekday(.abbreviated))
        }
        return date.formatted(date: .numeric, time: .omitted)
    }

    static func unreadText(_ count: Int) -> String {
        count < 1000 ? "\(count)" : "\(count / 1000)K"
    }

    private static func emojiLabel(_ emoji: String, key: String, fallback: String) -> String {
        guard !emoji.isEmpty else {
            return ClassicgramText.string(String.LocalizationValue(fallback))
        }
        return String(format: ClassicgramText.string(String.LocalizationValue(key)), emoji)
    }
}
