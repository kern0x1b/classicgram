function facade()
    return {
        {"tdGetMessageWithChatId:messageId:completion:", as = "messageWithChatId:messageId:completion:"},
        {"tdGetMessagePropertiesWithChatId:messageId:completion:", as = "messagePropertiesWithChatId:messageId:completion:"},
        {"tdDeleteMessagesWithChatId:messageIds:revoke:completion:", as = "deleteMessagesWithChatId:messageIds:revoke:completion:"},
        {"tdSendMessageWithChatId:topicId:replyTo:options:replyMarkup:inputMessageContent:completion:", as = "sendMessageWithChatId:topicId:replyTo:options:replyMarkup:inputMessageContent:completion:"},
        "historyForChat:limit:completion:",
        "sharedMessagesInChat:topicId:query:filterName:fromMessageId:limit:completion:",
        {"tdGetMessageThreadWithChatId:messageId:completion:", as = "messageThreadWithChatId:messageId:completion:"},
        {"tdReportChatWithChatId:optionId:messageIds:text:completion:", as = "reportChatWithChatId:optionId:messageIds:text:completion:"},
        {"tdGetMessageAvailableReactionsWithChatId:messageId:rowSize:completion:", as = "availableReactionsWithChatId:messageId:completion:", pin = {rowSize = "7"}},
    }
end
