function facade()
    return {
        {"tdGetReadDatePrivacySettingsWithCompletion:", as = "readDatePrivacySettingsWithCompletion:"},
        {"tdSetReadDatePrivacySettingsWithSettings:completion:", as = "setReadDatePrivacySettings:completion:"},
        {"tdSetDefaultMessageAutoDeleteTimeWithMessageAutoDeleteTime:completion:", as = "setDefaultMessageAutoDeleteTime:completion:"},
        "setUser:blocked:completion:",
        "setSender:isChat:blocked:completion:",
        "blockedSendersFromOffset:limit:completion:",
    }
end
