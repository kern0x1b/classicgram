function facade()
    return {
        {"tdCheckChatUsernameWithChatId:username:completion:", as = "checkChatUsernameWithChatId:username:completion:"},
        {"tdCanTransferOwnershipWithCompletion:", as = "canTransferOwnershipWithCompletion:"},
        {"tdUpgradeBasicGroupChatToSupergroupChatWithChatId:completion:", as = "upgradeBasicGroupWithChatId:completion:"},
        {"tdBanChatMemberWithChatId:memberId:bannedUntilDate:revokeMessages:completion:", as = "banMemberWithChatId:memberId:bannedUntilDate:completion:", pin = {revokeMessages = "NO"}},
        {"tdSetChatMemberStatusWithChatId:memberId:status:completion:", as = "setMemberStatusWithChatId:memberId:status:completion:"},
        {"tdDeleteChatMessagesBySenderWithChatId:senderId:completion:", as = "deleteMessagesBySenderWithChatId:senderId:completion:"},
        {"tdTransferChatOwnershipWithChatId:userId:password:completion:", as = "transferOwnershipWithChatId:userId:password:completion:"},
        {"tdCreateNewBasicGroupChatWithUserIds:title:messageAutoDeleteTime:completion:", as = "createBasicGroupWithUserIds:title:completion:", pin = {messageAutoDeleteTime = "0"}},
        {"tdSetChatPermissionsWithChatId:permissions:completion:", as = "setChatPermissionsWithChatId:permissions:completion:"},
        {"tdGetChatWithChatId:completion:", as = "chatWithChatId:completion:"},
        {"tdSetSupergroupUsernameWithSupergroupId:username:completion:", as = "setUsernameWithSupergroupId:username:completion:"},
        {"tdToggleSupergroupUsernameIsActiveWithSupergroupId:username:isActive:completion:", as = "toggleUsernameIsActiveWithSupergroupId:username:isActive:completion:"},
        {"tdReorderSupergroupActiveUsernamesWithSupergroupId:usernames:completion:", as = "reorderActiveUsernamesWithSupergroupId:usernames:completion:"},
    }
end
