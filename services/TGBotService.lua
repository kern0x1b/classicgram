function facade()
    return {
        {"tdGetUserFullInfoWithUserId:completion:", as = "userFullInfoWithUserId:completion:"},
        {"tdGetInternalLinkTypeWithLink:completion:", as = "internalLinkTypeWithLink:completion:"},
        {"tdGetInlineQueryResultsWithBotUserId:chatId:userLocation:query:offset:completion:", as = "inlineQueryResultsWithBotUserId:chatId:query:offset:completion:", pin = {userLocation = "nil"}},
        "grantBotVerification:toTargetId:targetIsChat:customDescription:completion:",
        "revokeBotVerification:fromTargetId:targetIsChat:completion:",
        "chatsAcceptingBots:completion:",
        {"tdGetMenuButtonWithUserId:completion:", as = "menuButtonWithUserId:completion:"},
        {"tdOpenBotSimilarBotWithBotUserId:openedBotUserId:completion:", as = "openSimilarBotWithBotUserId:openedBotUserId:completion:"},
        {"tdAllowBotToSendMessagesWithBotUserId:completion:", as = "allowBotToSendMessagesWithBotUserId:completion:"},
        "addBot:toChat:administratorRights:parameter:completion:",
        {"tdSendBotStartMessageWithBotUserId:chatId:parameter:completion:", as = "startBotWithBotUserId:chatId:parameter:completion:"},
    }
end
