function facade()
    return {
        {"tdToggleForumTopicIsPinnedWithChatId:forumTopicId:isPinned:completion:", as = "toggleForumTopicIsPinnedWithChatId:forumTopicId:isPinned:completion:"},
        {"tdToggleForumTopicIsClosedWithChatId:forumTopicId:isClosed:completion:", as = "toggleForumTopicIsClosedWithChatId:forumTopicId:isClosed:completion:"},
        {"tdToggleGeneralForumTopicIsHiddenWithChatId:isHidden:completion:", as = "toggleGeneralForumTopicIsHiddenWithChatId:isHidden:completion:"},
        {"tdDeleteForumTopicWithChatId:forumTopicId:completion:", as = "deleteForumTopicWithChatId:forumTopicId:completion:"},
        {"tdCreateForumTopicWithChatId:name:isNameImplicit:icon:completion:", as = "createForumTopicWithChatId:name:icon:completion:", pin = {isNameImplicit = "NO"}},
        {"tdEditForumTopicWithChatId:forumTopicId:name:editIconCustomEmoji:iconCustomEmojiId:completion:", as = "editForumTopicWithChatId:forumTopicId:name:editIconCustomEmoji:iconCustomEmojiId:completion:"},
        {"tdGetForumTopicDefaultIconsWithCompletion:", as = "forumTopicDefaultIconsWithCompletion:"},
        {"tdGetForumTopicLinkWithChatId:forumTopicId:completion:", as = "forumTopicLinkWithChatId:forumTopicId:completion:"},
        {"tdSetPinnedForumTopicsWithChatId:forumTopicIds:completion:", as = "setPinnedForumTopicsWithChatId:forumTopicIds:completion:"},
        {"tdUnpinAllForumTopicMessagesWithChatId:forumTopicId:completion:", as = "unpinAllForumTopicMessagesWithChatId:forumTopicId:completion:"},
        {"tdGetForumTopicHistoryWithChatId:forumTopicId:fromMessageId:offset:limit:completion:", as = "forumTopicHistoryWithChatId:forumTopicId:fromMessageId:limit:completion:", pin = {offset = "0"}},
        {"tdGetForumTopicWithChatId:forumTopicId:completion:", as = "forumTopicWithChatId:forumTopicId:completion:"},
        {"tdSetForumTopicNotificationSettingsWithChatId:forumTopicId:notificationSettings:completion:", as = "setForumTopicNotificationSettingsWithChatId:forumTopicId:notificationSettings:completion:"},
        {"tdReadAllForumTopicMentionsWithChatId:forumTopicId:completion:", as = "readAllForumTopicMentionsWithChatId:forumTopicId:completion:"},
        {"tdReadAllForumTopicReactionsWithChatId:forumTopicId:completion:", as = "readAllForumTopicReactionsWithChatId:forumTopicId:completion:"},
        {"tdReadAllForumTopicPollVotesWithChatId:forumTopicId:completion:", as = "readAllForumTopicPollVotesWithChatId:forumTopicId:completion:"},
        {"tdViewMessagesWithChatId:messageIds:source:forceRead:completion:", as = "viewMessagesWithChatId:messageIds:source:forceRead:completion:"},
    }
end
