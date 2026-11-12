function facade()
    return {
        {"tdGetMessageWithChatId:messageId:completion:", as = "messageWithChatId:messageId:completion:"},
        {"tdGetMessagePropertiesWithChatId:messageId:completion:", as = "messagePropertiesWithChatId:messageId:completion:"},
        {"tdDeleteMessagesWithChatId:messageIds:revoke:completion:", as = "deleteMessagesWithChatId:messageIds:revoke:completion:"},
        {"tdSendMessageWithChatId:topicId:replyTo:options:replyMarkup:inputMessageContent:completion:", as = "sendMessageWithChatId:topicId:replyTo:options:replyMarkup:inputMessageContent:completion:"},
        "historyForChat:limit:completion:",
        "sharedMessagesInChat:topicId:query:filterName:fromMessageId:limit:completion:",
        {"tdGetPublicPostSearchLimitsWithQuery:completion:", as = "publicPostSearchLimitsForQuery:completion:"},
        {"tdSearchPublicPostsWithQuery:offset:limit:starCount:completion:", as = "searchPublicPostsWithQuery:offset:limit:starCount:completion:"},
        {"tdGetMessageLinkInfoWithUrl:completion:", as = "messageLinkInfoWithUrl:completion:"},
        {"tdGetChatPinnedMessageWithChatId:completion:", as = "pinnedMessageForChat:completion:"},
    }
end
