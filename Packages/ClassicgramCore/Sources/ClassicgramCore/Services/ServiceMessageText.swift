import Foundation
import TDLibSwift

public enum ServiceMessageText {
    public static func line(
        for message: Message,
        isChannel: Bool,
        userName: (Int64) -> String?
    ) -> String? {
        let senderId = senderUserId(message)
        let named = userName(senderId)
        let actor = named ?? unknownName
        let mine = message.isOutgoing

        switch message.content {
        case .messageBasicGroupChatCreate(let created):
            return creation(title: created.title, actor: named == nil ? nil : actor, isChannel: isChannel)
        case .messageSupergroupChatCreate(let created):
            return creation(title: created.title, actor: named == nil ? nil : actor, isChannel: isChannel)
        case .messageChatChangeTitle(let change):
            if named != nil && !isChannel {
                return format("Notification.ChangedGroupName", [actor, change.title])
            }
            return format("Channel.MessageTitleUpdated", [change.title])
        case .messageChatChangePhoto(let change):
            let video = change.photo.animation != nil
            if isChannel {
                return localized(video ? "Channel.MessageVideoUpdated" : "Channel.MessagePhotoUpdated")
            }
            if named != nil {
                return format(video ? "Notification.ChangedGroupVideo" : "Notification.ChangedGroupPhoto", [actor])
            }
            return localized(video ? "Group.MessageVideoUpdated" : "Group.MessagePhotoUpdated")
        case .messageChatDeletePhoto:
            if isChannel {
                return localized("Channel.MessagePhotoRemoved")
            }
            if named != nil {
                return format("Notification.RemovedGroupPhoto", [actor])
            }
            return localized("Group.MessagePhotoRemoved")
        case .messageChatAddMembers(let added):
            if added.memberUserIds == [senderId] {
                return format(isChannel ? "Notification.JoinedChannel" : "Notification.JoinedChat", [actor])
            }
            return format("Notification.Invited", [actor, userList(added.memberUserIds, userName: userName)])
        case .messageChatDeleteMember(let removed):
            if removed.userId == senderId {
                return format(isChannel ? "Notification.LeftChannel" : "Notification.LeftChat", [actor])
            }
            return format("Notification.Kicked", [actor, displayName(removed.userId, userName: userName)])
        case .messageChatJoinByLink:
            return mine ? localized("Notification.JoinedGroupByLinkYou") : format("Notification.JoinedGroupByLink", [actor])
        case .messageChatJoinByRequest:
            if mine {
                return localized(isChannel ? "Notification.JoinedChannelByRequestYou" : "Notification.JoinedGroupByRequestYou")
            }
            return format("Notification.JoinedGroupByRequest", [actor])
        case .messageChatOwnerLeft(let owner):
            return format("Notification.GroupCreatorChangePending", [actor, displayName(owner.newOwnerUserId, userName: userName)])
        case .messageChatOwnerChanged(let owner):
            return format("Notification.GroupCreatorChangeApplied", [actor, displayName(owner.newOwnerUserId, userName: userName)])
        case .messageChatHasProtectedContentToggled(let toggled):
            if toggled.newHasProtectedContent {
                return mine ? localized("Notification.CopyProtection.EnabledYou") : format("Notification.CopyProtection.Enabled", [actor])
            }
            return mine ? localized("Notification.CopyProtection.DisabledYou") : format("Notification.CopyProtection.Disabled", [actor])
        case .messageChatHasProtectedContentDisableRequested:
            return mine ? localized("Notification.CopyProtection.RequestYou") : format("Notification.CopyProtection.Request", [actor])
        case .messageChatRemovedFromCommunity:
            if isChannel {
                return localized("Notification.CommunityRemovedChannel")
            }
            return mine ? localized("Notification.CommunityRemovedGroupYou") : format("Notification.CommunityRemovedGroup", [actor])
        case .messagePinMessage:
            return format("Message.PinnedGenericMessage", [actor])
        case .messageScreenshotTaken:
            return mine ? localized("Notification.SecretChatMessageScreenshotSelf") : format("Notification.SecretChatMessageScreenshot", [actor])
        case .messageChatSetTheme(let change):
            var themeName: String?
            if case .chatThemeEmoji(let theme)? = change.theme {
                themeName = theme.name
            }
            guard let themeName, !themeName.isEmpty else {
                return mine ? localized("Notification.YouDisabledTheme") : format("Notification.DisabledTheme", [actor])
            }
            return mine ? format("Notification.YouChangedTheme", [themeName]) : format("Notification.ChangedTheme", [actor, themeName])
        case .messageChatSetBackground:
            if isChannel {
                return localized("Notification.ChannelChangedWallpaper")
            }
            return mine ? localized("Notification.YouChangedWallpaper") : format("Notification.ChangedWallpaper", [actor])
        case .messageChatBoost(let boost):
            if boost.boostCount > 1 {
                let times = format("Notification.Boost.Times_any", [String(boost.boostCount)])
                return mine ? format("Notification.Boost.MultipleYou", [times]) : format("Notification.Boost.Multiple", [actor, times])
            }
            return mine ? localized("Notification.Boost.SingleYou") : format("Notification.Boost.Single", [actor])
        case .messageVideoChatStarted:
            if isChannel {
                return localized("Notification.LiveStreamStarted")
            }
            return named == nil ? localized("Notification.VoiceChatStartedChannel") : format("Notification.VoiceChatStarted", [actor])
        case .messageContactRegistered:
            return format("Notification.Joined", [actor])
        case .messageCustomServiceAction(let action):
            return action.text.isEmpty ? nil : action.text
        case .messageGameScore(let game):
            let score = String(game.score)
            return mine ? format("Notification.GameScoreYou", [score]) : format("Notification.GameScore", [actor, score])
        case .messageGiveawayCreated(let giveaway):
            if giveaway.starCount > 0 {
                return format(
                    isChannel ? "Notification.GiveawayStartedStars" : "Notification.GiveawayStartedStarsGroup",
                    [actor, String(giveaway.starCount)]
                )
            }
            return format(isChannel ? "Notification.GiveawayStarted" : "Notification.GiveawayStartedGroup", [actor])
        case .messageSuggestProfilePhoto:
            return localized("Notification.SuggestedProfilePhoto")
        case .messageSuggestBirthdate:
            return localized("Notification.SuggestBirthdate")
        case .messageSuggestedPostApproved:
            return localized(mine ? "Chat.PostApproval.Status.UserApproved" : "Chat.PostApproval.Status.AdminApproved")
        case .messageSuggestedPostDeclined(let declined):
            let base = localized(mine ? "Chat.PostApproval.Status.UserRejected" : "Chat.PostApproval.Status.AdminRejected")
            return declined.comment.isEmpty ? base : base + "\n" + declined.comment
        case .messageChatUpgradeTo, .messageChatUpgradeFrom:
            return nil
        case .messageAnimatedEmoji, .messageAnimation, .messageAudio, .messageBotInvite,
            .messageBotWriteAccessAllowed, .messageCall, .messageChatAddedToCommunity, .messageChatJoinFromCommunity,
            .messageChatSetMessageAutoDeleteTime, .messageChatShared, .messageChecklist, .messageChecklistTasksAdded,
            .messageChecklistTasksDone, .messageContact, .messageDice, .messageDirectMessagePriceChanged,
            .messageDocument, .messageExpiredPhoto, .messageExpiredVideo, .messageExpiredVideoNote,
            .messageExpiredVoiceNote, .messageForumTopicCreated, .messageForumTopicEdited,
            .messageForumTopicIsClosedToggled, .messageForumTopicIsHiddenToggled, .messageGame, .messageGift,
            .messageGiftedGrams, .messageGiftedPremium, .messageGiftedStars, .messageGiveaway,
            .messageGiveawayCompleted, .messageGiveawayPrizeStars, .messageGiveawayWinners, .messageGroupCall,
            .messageInviteVideoChatParticipants, .messageInvoice, .messageLiveLocation, .messageLocation,
            .messageManagedBotCreated, .messagePaidMedia, .messagePaidMessagePriceChanged,
            .messagePaidMessagesRefunded, .messagePassportDataReceived, .messagePassportDataSent,
            .messagePaymentRefunded, .messagePaymentSuccessful, .messagePaymentSuccessfulBot, .messagePhoto,
            .messagePoll, .messagePollOptionAdded, .messagePollOptionDeleted, .messagePremiumGiftCode,
            .messageProximityAlertTriggered, .messageRefundedUpgradedGift, .messageRichMessage, .messageStakeDice,
            .messageSticker, .messageStory, .messageSuggestedPostApprovalFailed, .messageSuggestedPostPaid,
            .messageSuggestedPostRefunded, .messageText, .messageTonConnectRequest, .messageTonWalletTransfer,
            .messageUnpaidMessagesAllowedByLink, .messageUnsupported, .messageUpgradedGift,
            .messageUpgradedGiftOnChainPurchaseOffer, .messageUpgradedGiftPurchaseOffer,
            .messageUpgradedGiftPurchaseOfferRejected, .messageUsersShared, .messageVenue, .messageVideo,
            .messageVideoChatEnded, .messageVideoChatScheduled, .messageVideoNote, .messageVoiceNote,
            .messageWebAppDataReceived, .messageWebAppDataSent, .messageWidget:
            return nil
        }
    }

    public static func referencedUserIds(in message: Message) -> [Int64] {
        var ids = [senderUserId(message)]
        switch message.content {
        case .messageChatAddMembers(let added):
            ids += added.memberUserIds
        case .messageChatDeleteMember(let removed):
            ids.append(removed.userId)
        case .messageChatOwnerLeft(let owner):
            ids.append(owner.newOwnerUserId)
        case .messageChatOwnerChanged(let owner):
            ids.append(owner.newOwnerUserId)
        default:
            break
        }
        return ids.filter { $0 != 0 }
    }

    public static func senderUserId(_ message: Message) -> Int64 {
        if case .messageSenderUser(let sender) = message.senderId {
            return sender.userId
        }
        return 0
    }

    private static var unknownName: String {
        localized("Contacts.UnknownName")
    }

    private static func displayName(_ id: Int64, userName: (Int64) -> String?) -> String {
        userName(id) ?? unknownName
    }

    private static func userList(_ ids: [Int64], userName: (Int64) -> String?) -> String {
        ids.map { displayName($0, userName: userName) }.joined(separator: ", ")
    }

    private static func creation(title: String, actor: String?, isChannel: Bool) -> String {
        if isChannel {
            return localized("Notification.CreatedChannel")
        }
        if let actor, !title.isEmpty {
            return format("Notification.CreatedChatWithTitle", [actor, title])
        }
        if let actor {
            return format("Notification.CreatedChat", [actor])
        }
        return localized("Notification.CreatedGroup")
    }

    private static func localized(_ key: String) -> String {
        String(localized: String.LocalizationValue(key))
    }

    private static func format(_ key: String, _ arguments: [String]) -> String {
        String(format: localized(key), arguments: arguments.map { $0 as CVarArg })
    }
}
