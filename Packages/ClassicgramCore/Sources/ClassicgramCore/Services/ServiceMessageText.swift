import Foundation
import TDLibSwift

public enum ServiceMessageText {
    public struct Names {
        public let user: (Int64) -> String?
        public let chat: (Int64) -> String?
        public let myUserId: Int64?

        public init(user: @escaping (Int64) -> String?, chat: @escaping (Int64) -> String?, myUserId: Int64?) {
            self.user = user
            self.chat = chat
            self.myUserId = myUserId
        }
    }

    public static func line(for message: Message, isChannel: Bool, names: Names) -> String? {
        let sender = senderId(of: message)
        let known = sender == 0 ? nil : resolvedName(of: sender, names: names)
        let named = known != nil
        let actor = known ?? someone
        let mine = message.isOutgoing

        switch message.content {
        case .messageBasicGroupChatCreate(let created):
            return creation(title: created.title, actor: named ? actor : nil, isChannel: isChannel)
        case .messageSupergroupChatCreate(let created):
            return creation(title: created.title, actor: named ? actor : nil, isChannel: isChannel)
        case .messageChatChangeTitle(let change):
            if named && !isChannel {
                return format("Notification.ChangedGroupName", actor, change.title)
            }
            return format("Channel.MessageTitleUpdated", change.title)
        case .messageChatChangePhoto(let change):
            let video = change.photo.animation != nil
            if isChannel {
                return localized(video ? "Channel.MessageVideoUpdated" : "Channel.MessagePhotoUpdated")
            }
            if named {
                return format(video ? "Notification.ChangedGroupVideo" : "Notification.ChangedGroupPhoto", actor)
            }
            return localized(video ? "Group.MessageVideoUpdated" : "Group.MessagePhotoUpdated")
        case .messageChatDeletePhoto:
            if isChannel {
                return localized("Channel.MessagePhotoRemoved")
            }
            if named {
                return format("Notification.RemovedGroupPhoto", actor)
            }
            return localized("Group.MessagePhotoRemoved")
        case .messageChatAddMembers(let added):
            if added.memberUserIds.count == 1 && added.memberUserIds[0] == sender {
                return format(isChannel ? "Notification.JoinedChannel" : "Notification.JoinedChat", actor)
            }
            return format("Notification.Invited", actor, userList(added.memberUserIds, names: names))
        case .messageChatDeleteMember(let removed):
            if removed.userId == sender {
                return format(isChannel ? "Notification.LeftChannel" : "Notification.LeftChat", actor)
            }
            return format("Notification.Kicked", actor, displayName(of: removed.userId, names: names))
        case .messageChatJoinByLink:
            return mine ? localized("Notification.JoinedGroupByLinkYou") : format("Notification.JoinedGroupByLink", actor)
        case .messageChatJoinByRequest:
            if mine {
                return localized(isChannel ? "Notification.JoinedChannelByRequestYou" : "Notification.JoinedGroupByRequestYou")
            }
            return format("Notification.JoinedGroupByRequest", actor)
        case .messageChatOwnerLeft(let owner):
            return format("Notification.GroupCreatorChangePending", actor, displayName(of: owner.newOwnerUserId, names: names))
        case .messageChatOwnerChanged(let owner):
            return format("Notification.GroupCreatorChangeApplied", actor, displayName(of: owner.newOwnerUserId, names: names))
        case .messageChatHasProtectedContentToggled(let toggled):
            if toggled.newHasProtectedContent {
                return mine ? localized("Notification.CopyProtection.EnabledYou") : format("Notification.CopyProtection.Enabled", actor)
            }
            return mine ? localized("Notification.CopyProtection.DisabledYou") : format("Notification.CopyProtection.Disabled", actor)
        case .messageChatHasProtectedContentDisableRequested:
            return mine ? localized("Notification.CopyProtection.RequestYou") : format("Notification.CopyProtection.Request", actor)
        case .messageChatAddedToCommunity(let added):
            guard let title = names.chat(added.communityId), !title.isEmpty else {
                return nil
            }
            if isChannel {
                return format("Notification.CommunityAddedChannel", title)
            }
            return mine ? format("Notification.CommunityAddedGroupYou", title) : format("Notification.CommunityAddedGroup", actor, title)
        case .messageChatRemovedFromCommunity:
            if isChannel {
                return localized("Notification.CommunityRemovedChannel")
            }
            return mine ? localized("Notification.CommunityRemovedGroupYou") : format("Notification.CommunityRemovedGroup", actor)
        case .messagePinMessage:
            return format("Message.PinnedGenericMessage", actor)
        case .messageScreenshotTaken:
            return mine ? localized("Notification.SecretChatMessageScreenshotSelf") : format("Notification.SecretChatMessageScreenshot", actor)
        case .messageChatSetTheme(let change):
            var themeName: String?
            if case .chatThemeEmoji(let theme)? = change.theme {
                themeName = theme.name
            }
            guard let themeName, !themeName.isEmpty else {
                return mine ? localized("Notification.YouDisabledTheme") : format("Notification.DisabledTheme", actor)
            }
            return mine ? format("Notification.YouChangedTheme", themeName) : format("Notification.ChangedTheme", actor, themeName)
        case .messageChatSetBackground:
            if isChannel {
                return localized("Notification.ChannelChangedWallpaper")
            }
            return mine ? localized("Notification.YouChangedWallpaper") : format("Notification.ChangedWallpaper", actor)
        case .messageChatSetMessageAutoDeleteTime(let timer):
            let seconds = Int(timer.messageAutoDeleteTime)
            let words = timeWords(seconds)
            if isChannel {
                return seconds > 0
                    ? format("Conversation.AutoremoveTimerSetChannel", words)
                    : localized("Conversation.AutoremoveTimerRemovedChannel")
            }
            let fromName = timer.fromUserId == 0 ? actor : displayName(of: timer.fromUserId, names: names)
            if seconds > 0 {
                return mine
                    ? format("Conversation.AutoremoveTimerSetUserYou", words)
                    : format("Conversation.AutoremoveTimerSetUser", fromName, words)
            }
            return mine
                ? localized("Conversation.AutoremoveTimerRemovedUserYou")
                : format("Conversation.AutoremoveTimerRemovedUser", fromName)
        case .messageChatBoost(let boost):
            if boost.boostCount > 1 {
                let times = counted(Int(boost.boostCount), "Notification.Boost.Times")
                return mine ? format("Notification.Boost.MultipleYou", times) : format("Notification.Boost.Multiple", actor, times)
            }
            return mine ? localized("Notification.Boost.SingleYou") : format("Notification.Boost.Single", actor)
        case .messageVideoChatStarted:
            if isChannel {
                return localized("Notification.LiveStreamStarted")
            }
            return named ? format("Notification.VoiceChatStarted", actor) : localized("Notification.VoiceChatStartedChannel")
        case .messageVideoChatEnded(let ended):
            let length = clockLength(Int(ended.duration))
            if isChannel {
                return format("Notification.LiveStreamEnded", length)
            }
            return named ? format("Notification.VoiceChatEndedGroup", actor, length) : format("Notification.VoiceChatEnded", length)
        case .messageVideoChatScheduled(let scheduled):
            let when = dateWords(Int(scheduled.startDate))
            if isChannel {
                return format("Notification.LiveStreamScheduled", when)
            }
            return named ? format("Notification.VoiceChatScheduled", actor, when) : format("Notification.VoiceChatScheduledChannel", when)
        case .messageInviteVideoChatParticipants(let invite):
            if let me = names.myUserId, invite.userIds.contains(me) {
                return format("Notification.VoiceChatInvitationForYou", actor)
            }
            return format("Notification.VoiceChatInvitation", actor, userList(invite.userIds, names: names))
        case .messageContactRegistered:
            return format("Notification.Joined", actor)
        case .messageCustomServiceAction(let action):
            return action.text.isEmpty ? nil : action.text
        case .messageGameScore(let game):
            let score = Int(game.score)
            return mine ? format("Notification.GameScoreYou", score) : format("Notification.GameScore", actor, score)
        case .messageManagedBotCreated(let bot):
            return format("Notification.ManagedBotCreated", displayName(of: bot.botUserId, names: names))
        case .messagePaymentSuccessful(let paid):
            let who = names.chat(paid.invoiceChatId) ?? actor
            return format("Notification.PaymentSentNoTitle", amount(paid.currency, paid.totalAmount), who)
        case .messagePaymentSuccessfulBot(let paid):
            return format("Notification.PaymentSentNoTitle", amount(paid.currency, paid.totalAmount), actor)
        case .messagePaymentRefunded(let refund):
            return format(
                "Notification.PaidMessageRefund",
                displayName(of: senderId(of: refund.ownerId), names: names),
                amount(refund.currency, refund.totalAmount)
            )
        case .messagePaidMessagesRefunded(let refund):
            return format("Notification.PaidMessageRefund", actor, stars(refund.starCount))
        case .messagePaidMessagePriceChanged(let change):
            return mine
                ? format("Notification.PaidMessagePriceChangedYou", stars(change.paidMessageStarCount))
                : format("Notification.PaidMessagePriceChanged", actor, stars(change.paidMessageStarCount))
        case .messageDirectMessagePriceChanged(let change):
            guard change.isEnabled else {
                return format("Notification.ChannelMessageDisabled", actor)
            }
            guard change.paidMessageStarCount > 0 else {
                return format("Notification.ChannelMessagePriceZeroChangedAndEnabledChannelMessage", actor)
            }
            return counted(Int(change.paidMessageStarCount), "Notification.ChannelMessagePriceChangedAndEnabledChannelMessage")
                .replacingOccurrences(of: "{name}", with: actor)
        case .messageGiveawayCreated(let giveaway):
            if giveaway.starCount > 0 {
                return format(
                    isChannel ? "Notification.GiveawayStartedStars" : "Notification.GiveawayStartedStarsGroup",
                    actor,
                    String(giveaway.starCount)
                )
            }
            return format(isChannel ? "Notification.GiveawayStarted" : "Notification.GiveawayStartedGroup", actor)
        case .messageGiveawayCompleted(let completed):
            let winners = Int(completed.winnerCount)
            if winners < 1 {
                return localized("Notification.GiveawayCompletedNoWinners")
            }
            let winnersText = counted(winners, "Notification.GiveawayWinnersCount")
            if completed.unclaimedPrizeCount > 0 {
                return format("Notification.GiveawayCompletedPartial", winnersText, Int(completed.unclaimedPrizeCount))
            }
            return format("Notification.GiveawayCompletedAllClaimed", winnersText)
        case .messageProximityAlertTriggered(let proximity):
            let metres = Int(proximity.distance)
            let span = metres >= 1000
                ? String(format: "%.1f km", Double(metres) / 1000)
                : "\(metres) m"
            return format(
                "Notification.ProximityReached",
                displayName(of: senderId(of: proximity.travelerId), names: names),
                span,
                displayName(of: senderId(of: proximity.watcherId), names: names)
            )
        case .messageSuggestProfilePhoto:
            return localized("Notification.SuggestedProfilePhoto")
        case .messageSuggestBirthdate:
            return localized("Notification.SuggestBirthdate")
        case .messagePassportDataSent(let sent):
            let recipient = names.chat(message.chatId) ?? actor
            return format("Notification.PassportValuesSentMessage", recipient, passportKinds(sent.types))
        case .messagePollOptionAdded(let option):
            return option.text.text.isEmpty ? nil : format("Notification.PollAddedOption", actor, option.text.text)
        case .messagePollOptionDeleted(let option):
            return option.text.text.isEmpty ? nil : format("Notification.PollDeletedOption", actor, option.text.text)
        case .messageChecklistTasksDone(let done):
            if !done.markedAsDoneTaskIds.isEmpty {
                return format("Notification.TodoMultipleCompleted", actor, counted(done.markedAsDoneTaskIds.count, "Notification.TodoTasks"))
            }
            if !done.markedAsNotDoneTaskIds.isEmpty {
                return format("Notification.TodoMultipleIncompleted", actor, counted(done.markedAsNotDoneTaskIds.count, "Notification.TodoTasks"))
            }
            return nil
        case .messageChecklistTasksAdded(let added):
            return format("Notification.ChecklistTasksAdded", actor, counted(added.tasks.count, "Notification.TodoTasks"))
        case .messageSuggestedPostApproved:
            return localized(mine ? "Chat.PostApproval.Status.UserApproved" : "Chat.PostApproval.Status.AdminApproved")
        case .messageSuggestedPostDeclined(let declined):
            let base = localized(mine ? "Chat.PostApproval.Status.UserRejected" : "Chat.PostApproval.Status.AdminRejected")
            return declined.comment.isEmpty ? base : base + "\n" + declined.comment
        case .messageSuggestedPostApprovalFailed(let failed):
            let text: String
            switch failed.price {
            case .suggestedPostPriceStar(let price):
                text = stars(price.starCount)
            case .suggestedPostPriceGram(let price):
                text = tonAmount(Double(price.gramCentCount) / 100)
            }
            return format(
                mine ? "Chat.PostApproval.DetailStatus.UserApprovalFailed" : "Chat.PostApproval.DetailStatus.AdminApprovalFailed",
                text
            )
        case .messageSuggestedPostPaid(let paid):
            let channel = names.chat(message.chatId) ?? localized("ChatList.UnnamedChat")
            let text = paid.starAmount.starCount > 0
                ? stars(paid.starAmount.starCount)
                : tonAmount(Double(paid.gramAmount) / 1_000_000_000)
            return format("Chat.PostApproval.DetailStatus.PostedPaid", channel, text)
        case .messageSuggestedPostRefunded(let refunded):
            switch refunded.reason {
            case .suggestedPostRefundReasonPostDeleted:
                return localized("Chat.PostApproval.DetailStatus.FailedDeleted")
            case .suggestedPostRefundReasonPaymentRefunded:
                return localized("Chat.PostApproval.DetailStatus.PaymentRefunded")
            }
        case .messageGiftedPremium(let gifted):
            return premiumGift(mine: mine, actor: actor, months: gifted.monthCount, days: gifted.dayCount)
        case .messagePremiumGiftCode(let code):
            if code.isFromGiveaway {
                return localized("Notification.GiftLink")
            }
            return premiumGift(mine: mine, actor: actor, months: code.monthCount, days: code.dayCount)
        case .messageGiftedStars(let gifted):
            let text = stars(gifted.starCount)
            return mine ? format("Notification.StarsGift.SentYou", text) : format("Notification.StarsGift.Sent", actor, text)
        case .messageGiftedGrams(let gifted):
            let text = tonAmount(Double(gifted.gramAmount) / 1_000_000_000)
            return mine ? format("Notification.GiftedTon.SentYou", text) : format("Notification.GiftedTon.Sent", actor, text)
        case .messageGiveawayPrizeStars:
            return localized("Notification.StarsPrize")
        case .messageGift(let gift):
            return mine
                ? format("Notification.Gift.SentYou", displayName(of: senderId(of: gift.receiverId), names: names))
                : format("Notification.Gift.Sent", displayName(of: senderId(of: gift.senderId), names: names))
        case .messageUpgradedGift:
            return mine ? localized("Notification.StarsGift.UpgradeSelf") : format("Notification.StarsGift.Upgrade", actor)
        case .messageRefundedUpgradedGift:
            return localized("Notification.GiftUpgradeRefunded")
        case .messageForumTopicCreated:
            return localized("Notification.ForumTopicCreated")
        case .messageForumTopicEdited(let edited):
            return forumTopicEdited(name: edited.name, iconEdited: edited.editIconCustomEmojiId, named: named, actor: actor)
        case .messageForumTopicIsClosedToggled(let toggled):
            if named {
                return format(toggled.isClosed ? "Notification.ForumTopicClosedAuthor" : "Notification.ForumTopicReopenedAuthor", actor)
            }
            return localized(toggled.isClosed ? "Notification.ForumTopicClosed" : "Notification.ForumTopicReopened")
        case .messageForumTopicIsHiddenToggled(let toggled):
            if named {
                return format(toggled.isHidden ? "Notification.ForumTopicHiddenAuthor" : "Notification.ForumTopicUnhiddenAuthor", actor)
            }
            return localized(toggled.isHidden ? "Notification.ForumTopicHidden" : "Notification.ForumTopicUnhidden")
        case .messageUsersShared(let shared):
            let people = shared.users.compactMap(sharedUserName).joined(separator: ", ")
            return people.isEmpty ? nil : format("Notification.RequestedPeer", people, bot(isChannel: isChannel, actor: actor))
        case .messageChatShared(let shared):
            guard !shared.chat.title.isEmpty else {
                return nil
            }
            return format("Notification.RequestedPeer", shared.chat.title, bot(isChannel: isChannel, actor: actor))
        case .messageBotWriteAccessAllowed(let allowed):
            return botWriteAccess(allowed.reason)
        case .messageChatUpgradeTo, .messageChatUpgradeFrom:
            return nil
        case .messageAnimatedEmoji, .messageAnimation, .messageAudio, .messageBotInvite, .messageCall,
            .messageChatJoinFromCommunity, .messageChecklist, .messageContact, .messageDice, .messageDocument,
            .messageExpiredPhoto, .messageExpiredVideo, .messageExpiredVideoNote, .messageExpiredVoiceNote,
            .messageGame, .messageGroupCall, .messageGiveaway, .messageGiveawayWinners, .messageInvoice,
            .messageLiveLocation, .messageLocation, .messagePaidMedia, .messagePassportDataReceived,
            .messagePhoto, .messagePoll, .messageRichMessage, .messageStakeDice, .messageSticker, .messageStory,
            .messageText, .messageTonConnectRequest, .messageTonWalletTransfer, .messageUnpaidMessagesAllowedByLink,
            .messageUnsupported, .messageUpgradedGiftOnChainPurchaseOffer, .messageUpgradedGiftPurchaseOffer,
            .messageUpgradedGiftPurchaseOfferRejected, .messageVenue, .messageVideo, .messageVideoNote,
            .messageVoiceNote, .messageWebAppDataReceived, .messageWebAppDataSent, .messageWidget:
            return nil
        }
    }

    public static func referencedIds(in message: Message) -> (users: [Int64], chats: [Int64]) {
        var users = [senderId(of: message)]
        var chats: [Int64] = [message.chatId]
        switch message.content {
        case .messageChatAddMembers(let added):
            users += added.memberUserIds
        case .messageChatDeleteMember(let removed):
            users.append(removed.userId)
        case .messageChatOwnerLeft(let owner):
            users.append(owner.newOwnerUserId)
        case .messageChatOwnerChanged(let owner):
            users.append(owner.newOwnerUserId)
        case .messageChatAddedToCommunity(let added):
            chats.append(added.communityId)
        case .messagePaymentSuccessful(let paid):
            chats.append(paid.invoiceChatId)
        case .messagePaymentRefunded(let refund):
            users.append(senderId(of: refund.ownerId))
        case .messageInviteVideoChatParticipants(let invite):
            users += invite.userIds
        case .messageManagedBotCreated(let bot):
            users.append(bot.botUserId)
        case .messageProximityAlertTriggered(let proximity):
            users += [senderId(of: proximity.travelerId), senderId(of: proximity.watcherId)]
        case .messageGift(let gift):
            users += [senderId(of: gift.receiverId), senderId(of: gift.senderId)]
        case .messageChatSetMessageAutoDeleteTime(let timer):
            users.append(timer.fromUserId)
        case .messageBasicGroupChatCreate(let created):
            users += created.memberUserIds
        default:
            break
        }
        return (users.filter { $0 != 0 }, chats.filter { $0 != 0 })
    }

    public static func senderId(of message: Message) -> Int64 {
        senderId(of: message.senderId)
    }

    private static func senderId(of sender: MessageSender?) -> Int64 {
        switch sender {
        case .messageSenderUser(let user)?:
            user.userId
        case .messageSenderChat(let chat)?:
            chat.chatId
        case nil:
            0
        }
    }

    private static func resolvedName(of id: Int64, names: Names) -> String? {
        names.user(id) ?? names.chat(id)
    }

    private static func displayName(of id: Int64, names: Names) -> String {
        resolvedName(of: id, names: names) ?? someone
    }

    private static func userList(_ ids: [Int64], names: Names) -> String {
        ids.isEmpty ? localized("Notification.UnknownUserListLowercase") : ids.map { displayName(of: $0, names: names) }.joined(separator: ", ")
    }

    private static func creation(title: String, actor: String?, isChannel: Bool) -> String {
        if isChannel {
            return localized("Notification.CreatedChannel")
        }
        if let actor, !title.isEmpty {
            return format("Notification.CreatedChatWithTitle", actor, title)
        }
        if let actor {
            return format("Notification.CreatedChat", actor)
        }
        return localized("Notification.CreatedGroup")
    }

    private static func premiumGift(mine: Bool, actor: String, months: Int32, days: Int32) -> String {
        let length: String
        if months > 0 {
            length = counted(Int(months), "MessageTimer.Months")
        } else if days > 0 {
            length = counted(Int(days), "MessageTimer.Days")
        } else {
            length = localized("Notification.PremiumGift.Title")
        }
        return mine ? format("Notification.PremiumGift.SentYou", length) : format("Notification.PremiumGift.Sent", actor, length)
    }

    private static func forumTopicEdited(name: String, iconEdited: Bool, named: Bool, actor: String) -> String? {
        if !name.isEmpty && iconEdited {
            return named
                ? format("Notification.ForumTopicRenamedAndIconChangedAuthor", actor, name)
                : format("Notification.ForumTopicRenamed", name)
        }
        if !name.isEmpty {
            return named ? format("Notification.ForumTopicRenamedAuthor", actor, name) : format("Notification.ForumTopicRenamed", name)
        }
        if iconEdited {
            return named
                ? format("Notification.ForumTopicIconOnlyChangedAuthor", actor)
                : localized("Notification.ForumTopicIconOnlyChanged")
        }
        return nil
    }

    private static func sharedUserName(_ user: SharedUser) -> String? {
        let first = user.firstName.isEmpty ? nil : user.firstName
        let last = user.lastName.isEmpty ? nil : user.lastName
        if let first, let last {
            return "\(first) \(last)"
        }
        if let name = first ?? last {
            return name
        }
        return user.username.isEmpty ? nil : "@" + user.username
    }

    private static func bot(isChannel: Bool, actor: String) -> String {
        isChannel ? localized("Chat.ServiceBot") : actor
    }

    private static func botWriteAccess(_ reason: BotWriteAccessAllowReason) -> String {
        switch reason {
        case .botWriteAccessAllowReasonLaunchedWebApp, .botWriteAccessAllowReasonAcceptedRequest:
            return localized("Notification.BotWriteAllowedRequest")
        case .botWriteAccessAllowReasonConnectedWebsite(let website) where !website.domainName.isEmpty:
            return format("Notification.BotWriteAllowedWebsite", website.domainName)
        case .botWriteAccessAllowReasonConnectedWebsite, .botWriteAccessAllowReasonAddedToAttachmentMenu:
            return localized("Notification.BotWriteAllowedMenu")
        }
    }

    private static func passportKinds(_ types: [PassportElementType]) -> String {
        var words: [String] = []
        for type in types {
            let word: String?
            switch type {
            case .passportElementTypePersonalDetails:
                word = localized("Notification.PassportValuePersonalDetails")
            case .passportElementTypePassport, .passportElementTypeInternalPassport,
                .passportElementTypeDriverLicense, .passportElementTypeIdentityCard:
                word = localized("Notification.PassportValueProofOfIdentity")
            case .passportElementTypeAddress:
                word = localized("Notification.PassportValueAddress")
            case .passportElementTypeBankStatement, .passportElementTypeUtilityBill, .passportElementTypeRentalAgreement,
                .passportElementTypePassportRegistration, .passportElementTypeTemporaryRegistration:
                word = localized("Notification.PassportValueProofOfAddress")
            case .passportElementTypePhoneNumber:
                word = localized("Notification.PassportValuePhone")
            case .passportElementTypeEmailAddress:
                word = localized("Notification.PassportValueEmail")
            }
            if let word, !words.contains(word) {
                words.append(word)
            }
        }
        return words.isEmpty ? localized("Notification.PassportValueDocuments") : words.joined(separator: ", ")
    }

    private static func amount(_ currency: String, _ amount: Int64) -> String {
        if currency == "XTR" {
            return stars(amount)
        }
        if currency.isEmpty {
            return String(amount)
        }
        return "\(String(amount)) \(currency)"
    }

    private static func stars(_ count: Int64) -> String {
        counted(Int(count), "Notification.StarsCount")
    }

    private static func tonAmount(_ value: Double) -> String {
        String(format: "%.2f TON", value)
    }

    private static func timeWords(_ seconds: Int) -> String {
        if seconds < 60 {
            return counted(max(seconds, 0), "MessageTimer.Seconds")
        }
        if seconds < 3600 {
            return counted(seconds / 60, "MessageTimer.Minutes")
        }
        if seconds < 86400 {
            return counted(seconds / 3600, "MessageTimer.Hours")
        }
        if seconds < 7 * 86400 {
            return counted(seconds / 86400, "MessageTimer.Days")
        }
        if seconds < 31 * 86400 {
            return counted(seconds / (7 * 86400), "MessageTimer.Weeks")
        }
        return counted(seconds / (30 * 86400), "MessageTimer.Months")
    }

    private static func clockLength(_ seconds: Int) -> String {
        let clamped = max(seconds, 0)
        if clamped >= 3600 {
            return String(format: "%ld:%02ld:%02ld", clamped / 3600, (clamped % 3600) / 60, clamped % 60)
        }
        return String(format: "%ld:%02ld", clamped / 60, clamped % 60)
    }

    private static func dateWords(_ stamp: Int) -> String {
        guard stamp > 0 else {
            return localized("Notification.DateLater")
        }
        return Foundation.Date(timeIntervalSince1970: TimeInterval(stamp)).formatted(date: .abbreviated, time: .shortened)
    }

    private static func counted(_ count: Int, _ base: String) -> String {
        let key = base + (count == 1 ? "_1" : "_any")
        let argument: CVarArg = usesObjectSpecifier(base) ? String(count) : count
        return String(format: localized(key), argument)
    }

    private static func usesObjectSpecifier(_ base: String) -> Bool {
        base == "MessageTimer.Hours" || base == "MessageTimer.Months"
    }

    private static var someone: String {
        localized("Premium.GiftedTitle.Someone")
    }

    private static func localized(_ key: String) -> String {
        String(localized: String.LocalizationValue(key), bundle: .module)
    }

    private static func format(_ key: String, _ arguments: CVarArg...) -> String {
        String(format: localized(key), arguments: arguments)
    }
}
