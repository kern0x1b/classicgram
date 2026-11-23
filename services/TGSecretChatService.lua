function facade()
    return {
        {"tdCreateNewSecretChatWithUserId:completion:", as = "createNewSecretChatWithUserId:completion:"},
        {"tdGetSecretChatWithSecretChatId:completion:", as = "secretChatWithSecretChatId:completion:"},
        {"tdCreateSecretChatWithSecretChatId:completion:", as = "createSecretChatWithSecretChatId:completion:"},
        {"tdCloseSecretChatWithSecretChatId:completion:", as = "closeSecretChatWithSecretChatId:completion:"},
        {"tdDeleteChatHistoryWithChatId:removeFromChatList:revoke:completion:", as = "deleteChatHistoryWithChatId:completion:", pin = {removeFromChatList = "YES", revoke = "YES"}},
    }
end
