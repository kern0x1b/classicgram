function facade()
    return {
        imports = {"TGPrivacyRule.h"},
        "canIgnoreSensitiveContentRestrictions",
        {"ignoresSensitiveContentRestrictions", writable = true},
        {"tdGetReadDatePrivacySettingsWithCompletion:", as = "readDatePrivacySettingsWithCompletion:"},
        {"tdSetReadDatePrivacySettingsWithSettings:completion:", as = "setReadDatePrivacySettings:completion:"},
        {"tdSetDefaultMessageAutoDeleteTimeWithMessageAutoDeleteTime:completion:", as = "setDefaultMessageAutoDeleteTime:completion:"},
        "setUser:blocked:completion:",
        "setSender:isChat:blocked:completion:",
        "blockedSendersFromOffset:limit:completion:",
        "privacyRuleDetailed:completion:",
        "setPrivacyRule:to:allowedUsers:restrictedUsers:allowedChats:restrictedChats:allowBots:restrictBots:allowPremiumUsers:completion:",
        "defaultAutoDeleteSecondsWithCompletion:",
        {"tdGetDefaultMessageAutoDeleteTimeWithCompletion:", as = "defaultMessageAutoDeleteTimeWithCompletion:"},
        "setNewChatPrivacyAllowsUnknownUsers:completion:",
    }
end
