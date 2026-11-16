function facade()
    return {
        "canManageInviteLinksInChat:completion:",
        "primaryInviteLinkForChat:completion:",
        "replacePrimaryInviteLinkForChat:completion:",
        "inviteLinksForChat:revoked:completion:",
        "membersJoinedViaInviteLink:inChat:afterMember:limit:completion:",
        "createInviteLinkForChat:name:expirationDate:memberLimit:requiresApproval:completion:",
        "editInviteLink:inChat:name:expirationDate:memberLimit:requiresApproval:completion:",
        "createSubscriptionInviteLinkForChat:name:starCount:completion:",
        "editSubscriptionInviteLink:inChat:name:completion:",
        "revokeInviteLink:inChat:completion:",
        "deleteRevokedInviteLink:inChat:completion:",
        "deleteAllRevokedInviteLinksInChat:completion:",
        "joinRequestsForChat:inviteLink:query:offsetRequest:limit:completion:",
        "processJoinRequestFromUser:inChat:approve:completion:",
        "processAllJoinRequestsInChat:inviteLink:approve:completion:",
        {"tdJoinChatByInviteLinkWithInviteLink:completion:", as = "joinChatByInviteLink:completion:"},
        {"tdCheckChatInviteLinkWithInviteLink:completion:", as = "checkChatInviteLinkWithInviteLink:completion:"},
    }
end
