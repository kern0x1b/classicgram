function facade()
    return {
        {"tdGetChatWithChatId:completion:", as = "chatWithChatId:completion:"},
        "chatsInList:limit:completion:",
        "loadMoreChatsInList:limit:",
        {"tdGetSupportUserWithCompletion:", as = "supportUserWithCompletion:"},
        "markChatAsRead:completion:",
        "markListAsRead:completion:",
        "setChat:markedAsUnread:completion:",
        "setChat:pinned:inList:completion:",
        "setPinnedChats:inList:completion:",
        "addChat:toList:completion:",
        "listsToAddChat:completion:",
        "setChat:muteForSeconds:completion:",
        "deleteChat:revoke:completion:",
        "updateChat:edit:completion:",
        "chatMarkedAsUnread:completion:",
        "notificationSettingsForChat:completion:",
        "secretChatStatusForChat:completion:",
        {"tdReadAllChatMentionsWithChatId:completion:", as = "readAllChatMentionsWithChatId:completion:"},
        {"tdReadAllChatReactionsWithChatId:completion:", as = "readAllChatReactionsWithChatId:completion:"},
        {"tdReadAllChatPollVotesWithChatId:completion:", as = "readAllChatPollVotesWithChatId:completion:"},
    }
end
