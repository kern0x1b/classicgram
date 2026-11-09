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
        {"tdCreateNewSupergroupChatWithTitle:isForum:isChannel:descriptionValue:location:messageAutoDeleteTime:forImport:completion:", as = "createSupergroupWithTitle:isForum:isChannel:description:completion:", pin = {location = "nil", messageAutoDeleteTime = "0", forImport = "NO"}},
        {"tdSetChatPermissionsWithChatId:permissions:completion:", as = "setChatPermissionsWithChatId:permissions:completion:"},
        "permissionsForChat:completion:",
        "setPermissions:forChat:completion:",
        {"tdSetSupergroupUsernameWithSupergroupId:username:completion:", as = "setUsernameWithSupergroupId:username:completion:"},
        {"tdToggleSupergroupUsernameIsActiveWithSupergroupId:username:isActive:completion:", as = "toggleUsernameIsActiveWithSupergroupId:username:isActive:completion:"},
        {"tdReorderSupergroupActiveUsernamesWithSupergroupId:usernames:completion:", as = "reorderActiveUsernamesWithSupergroupId:usernames:completion:"},
        {"tdReplacePrimaryChatInviteLinkWithChatId:completion:", as = "replacePrimaryInviteLinkForGroup:completion:"},
        {"tdGetSupergroupFullInfoWithSupergroupId:completion:", as = "supergroupFullInfoWithSupergroupId:completion:"},
        {"tdGetBasicGroupFullInfoWithBasicGroupId:completion:", as = "basicGroupFullInfoWithBasicGroupId:completion:"},
        {"tdGetChatMemberWithChatId:memberId:completion:", as = "chatMemberWithChatId:memberId:completion:"},
        {"tdGetMeWithCompletion:", as = "meWithCompletion:"},
    }
end
