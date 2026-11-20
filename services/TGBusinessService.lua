function facade()
    return {
        "cachedQuickReplyShortcutMessages:",
        "businessSettingsWithCompletion:",
        "setBusinessGreetingMessage:completion:",
        "setBusinessAwayMessage:completion:",
        "setBusinessAddress:latitude:longitude:hasPoint:completion:",
        "setBusinessOpeningHours:completion:",
        "setBusinessStartPageTitle:message:sticker:completion:",
        "businessChatLinksWithCompletion:",
        "businessChatLinkCountMaxWithCompletion:",
        "createBusinessChatLinkWithText:title:completion:",
        "editBusinessChatLink:text:formattedText:title:completion:",
        "deleteBusinessChatLink:completion:",
        "businessConnectedBotWithCompletion:",
        "setBusinessConnectedBotUserId:recipients:rights:completion:",
        "deleteBusinessConnectedBotUserId:completion:",
        {"tdLoadQuickReplyShortcutsWithCompletion:", as = "loadQuickReplyShortcuts", pin = {tdLoadQuickReplyShortcutsWithCompletion = "nil"}},
        {"tdSendQuickReplyShortcutMessagesWithChatId:shortcutId:sendingId:completion:", as = "sendQuickReplyShortcutWithChatId:shortcutId:completion:", pin = {sendingId = "0"}},
        "quickReplyShortcuts",
    }
end
