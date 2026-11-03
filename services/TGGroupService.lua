function facade()
    return {
        {"tdCheckChatUsernameWithChatId:username:completion:", as = "checkChatUsernameWithChatId:username:completion:"},
        {"tdCanTransferOwnershipWithCompletion:", as = "canTransferOwnershipWithCompletion:"},
        {"tdUpgradeBasicGroupChatToSupergroupChatWithChatId:completion:", as = "upgradeBasicGroupWithChatId:completion:"},
        {"tdBanChatMemberWithChatId:memberId:bannedUntilDate:revokeMessages:completion:", as = "banMemberWithChatId:memberId:bannedUntilDate:completion:", pin = {revokeMessages = "NO"}},
        {"tdSetChatMemberStatusWithChatId:memberId:status:completion:", as = "setMemberStatusWithChatId:memberId:status:completion:"},
        {"tdDeleteChatMessagesBySenderWithChatId:senderId:completion:", as = "deleteMessagesBySenderWithChatId:senderId:completion:"},
    }
end
