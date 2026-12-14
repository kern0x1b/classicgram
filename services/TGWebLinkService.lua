function facade()
    return {
        "chatFolderInviteLinkFromDeepLink:completion:",
        "instantViewForUrl:completion:",
        "recentlyVisitedTMeUrlsWithReferrer:completion:",
        "resolveBoostLink:completion:",
        "resolveLink:completion:",
        "shouldOpenExternallyForUrl:",
        {"tdGetInternalLinkWithType:isHttp:completion:", as = "internalLinkWithType:isHttp:completion:"},
        {"tdGetLinkPreviewWithText:linkPreviewOptions:completion:", as = "linkPreviewWithText:linkPreviewOptions:completion:"},
        {"tdGetExternalLinkInfoWithLink:completion:", as = "externalLinkInfoWithLink:completion:"},
        {"tdGetExternalLinkWithLink:allowWriteAccess:completion:", as = "externalLinkWithLink:allowWriteAccess:completion:"},
        {"tdGetDeepLinkInfoWithLink:completion:", as = "deepLinkInfoWithLink:completion:"},
        {"tdGetOauthLinkInfoWithUrl:inAppOrigin:completion:", as = "oauthLinkInfoWithUrl:completion:", pin = {inAppOrigin = '@""'}},
        {"tdCheckOauthRequestMatchCodeWithUrl:matchCode:completion:", as = "checkOauthRequestMatchCodeWithUrl:matchCode:completion:"},
        {"tdAcceptOauthRequestWithUrl:matchCode:allowWriteAccess:allowPhoneNumberAccess:tonConnectConnectData:completion:", as = "acceptOauthRequestWithUrl:matchCode:allowWriteAccess:allowPhoneNumberAccess:tonConnectConnectData:completion:"},
        {"tdDeclineOauthRequestWithUrl:completion:", as = "declineOauthRequestWithUrl:completion:"},
        {"tdGetChatBoostLinkInfoWithUrl:completion:", as = "chatBoostLinkInfoWithUrl:completion:"},
        {"tdGetFullRichMessageWithChatId:messageId:completion:", as = "fullRichMessageWithChatId:messageId:completion:"},
    }
end
