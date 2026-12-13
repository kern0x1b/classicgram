function spec()
    return {
        entities = {
            chat = {ctor = "chat", id = "chat_id", keep_when_empty = {positions = true}},
            user = {ctor = "user", id = "user_id"},
            supergroup = {ctor = "supergroup", id = "supergroup_id"},
            basicGroup = {ctor = "basicGroup", id = "basic_group_id"},
        },
        excluded = {
            updateForumTopic = "scoped to one forum topic: it carries forum_topic_id, so its counters are not the chat's",
        },
        ignored = {
            updateChatAccentColors = "declared ignored: routed to TGUpdateGroupIgnored, not applied to the chat",
            updateChatAvailableReactions = "declared ignored: routed to TGUpdateGroupIgnored, not applied to the chat",
            updateChatBusinessBotManageBar = "declared ignored: routed to TGUpdateGroupIgnored, not applied to the chat",
            updateChatDefaultDisableNotification = "declared ignored: routed to TGUpdateGroupIgnored, not applied to the chat",
            updateChatHasWelcomeMessages = "declared ignored: routed to TGUpdateGroupIgnored, not applied to the chat",
            updateChatTextCompositionParameters = "declared ignored: default AI text-composition parameters for the chat, which the client has no screen for; routed to TGUpdateGroupIgnored, not applied to the chat",
            updateChatUnreadPollVoteCount ="declared ignored: routed to TGUpdateGroupIgnored, not applied to the chat",
            updateChatViewAsTopics = "declared ignored: routed to TGUpdateGroupIgnored, not applied to the chat",
            updateMessageContainsUnreadPollVotes = "declared ignored: routed to TGUpdateGroupIgnored, not applied to the chat",
        },
    }
end
