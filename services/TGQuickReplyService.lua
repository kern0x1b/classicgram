function facade()
    return {
        {"tdLoadQuickReplyShortcutMessagesWithShortcutId:completion:", as = "loadQuickReplyShortcutMessagesWithShortcutId:completion:"},
        {"tdLoadQuickReplyShortcutsWithCompletion:", as = "loadQuickReplyShortcutsWithCompletion:"},
        {"tdSendQuickReplyShortcutMessagesWithChatId:shortcutId:sendingId:completion:", as = "sendQuickReplyShortcutMessagesWithChatId:shortcutId:completion:", pin = {sendingId = "0"}},
        {"tdReaddQuickReplyShortcutMessagesWithShortcutName:messageIds:completion:", as = "readdQuickReplyShortcutMessagesWithShortcutName:messageIds:completion:"},
        {"tdCheckQuickReplyShortcutNameWithName:completion:", as = "checkQuickReplyShortcutNameWithName:completion:"},
        {"tdSetQuickReplyShortcutNameWithShortcutId:name:completion:", as = "setQuickReplyShortcutNameWithShortcutId:name:completion:"},
        {"tdDeleteQuickReplyShortcutWithShortcutId:completion:", as = "deleteQuickReplyShortcutWithShortcutId:completion:"},
        {"tdDeleteQuickReplyShortcutMessagesWithShortcutId:messageIds:completion:", as = "deleteQuickReplyShortcutMessagesWithShortcutId:messageIds:completion:"},
        {"tdReorderQuickReplyShortcutsWithShortcutIds:completion:", as = "reorderQuickReplyShortcutsWithShortcutIds:completion:"},
        {"tdAddQuickReplyShortcutMessageWithShortcutName:replyToMessageId:inputMessageContent:completion:", as = "addQuickReplyShortcutMessageWithShortcutName:inputMessageContent:completion:", pin = {replyToMessageId = "0"}},
        {"tdEditQuickReplyMessageWithShortcutId:messageId:inputMessageContent:completion:", as = "editQuickReplyMessageWithShortcutId:messageId:inputMessageContent:completion:"},
        {"tdParseMarkdownWithText:completion:", as = "parseMarkdownWithText:completion:"},
    }
end
