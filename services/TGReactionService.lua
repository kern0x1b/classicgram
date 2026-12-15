function facade()
    return {
        "reactionNotificationSettings",
        "isPremiumAccount",
        "reactionIconPathForEmoji:completion:",
        "reactionIconPathForCustomEmojiId:completion:",
        "addPaidReactionToMessage:inChat:starCount:anonymous:completion:",
        "commitPaidReactionsOnMessage:inChat:completion:",
        {"tdRemovePendingPaidMessageReactionsWithChatId:messageId:completion:", as = "cancelPaidReactionsInChat:messageId:", pin = {completion = "nil"}},
        "defaultPaidReactionIsAnonymous",
        "paidReactionSendersInChat:completion:",
        {"tdClearRecentReactionsWithCompletion:", as = "clearRecentReactionsWithCompletion:"},
    }
end
