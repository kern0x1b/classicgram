function facade()
    return {
        {"tdGetMessageWithChatId:messageId:completion:", as = "messageWithChatId:messageId:completion:"},
        {"tdGetMessagePropertiesWithChatId:messageId:completion:", as = "messagePropertiesWithChatId:messageId:completion:"},
        {"tdDeleteMessagesWithChatId:messageIds:revoke:completion:", as = "deleteMessagesWithChatId:messageIds:revoke:completion:"},
        {"tdEditMessageSchedulingStateWithChatId:messageId:schedulingState:completion:", as = "sendScheduledMessageNowWithChatId:messageId:completion:", pin = {schedulingState = "nil"}},
        {"tdSendMessageWithChatId:topicId:replyTo:options:replyMarkup:inputMessageContent:completion:", as = "sendMessageWithChatId:topicId:replyTo:options:replyMarkup:inputMessageContent:completion:"},
        {"tdSendInlineQueryResultMessageWithChatId:topicId:replyTo:options:queryId:resultId:hideViaBot:completion:", as = "sendInlineQueryResultMessageWithChatId:topicId:replyTo:options:queryId:resultId:hideViaBot:completion:"},
        "historyForChat:limit:completion:",
        "sharedMessagesInChat:topicId:query:filterName:fromMessageId:limit:completion:",
        {"tdGetPublicPostSearchLimitsWithQuery:completion:", as = "publicPostSearchLimitsForQuery:completion:"},
        {"tdSearchPublicPostsWithQuery:offset:limit:starCount:completion:", as = "searchPublicPostsWithQuery:offset:limit:starCount:completion:"},
        {"tdGetMessageLinkInfoWithUrl:completion:", as = "messageLinkInfoWithUrl:completion:"},
        {"tdGetChatPinnedMessageWithChatId:completion:", as = "pinnedMessageForChat:completion:"},
        {"tdGetMessageThreadWithChatId:messageId:completion:", as = "messageThreadWithChatId:messageId:completion:"},
        {"tdReportChatWithChatId:optionId:messageIds:text:completion:", as = "reportChatWithChatId:optionId:messageIds:text:completion:"},
        {"tdGetMessageAvailableReactionsWithChatId:messageId:rowSize:completion:", as = "availableReactionsWithChatId:messageId:completion:", pin = {rowSize = "7"}},
        {"tdDeleteChatMessagesByDateWithChatId:minDate:maxDate:revoke:completion:", as = "deleteChatMessagesByDateWithChatId:minDate:maxDate:completion:", pin = {revoke = "NO"}},
        {"tdRateSpeechRecognitionWithChatId:messageId:isGood:completion:", as = "rateSpeechRecognitionWithChatId:messageId:isGood:completion:"},
        {"tdStopPollWithChatId:messageId:replyMarkup:completion:", as = "stopPollWithChatId:messageId:completion:", pin = {replyMarkup = "nil"}},
        {"tdGetPollVoteStatisticsWithChatId:messageId:isDark:completion:", as = "pollVoteStatisticsWithChatId:messageId:isDark:completion:"},
        {"tdGetStatisticalGraphWithChatId:token:x:completion:", as = "statisticalGraphWithChatId:token:zoomAtX:completion:"},
    }
end
