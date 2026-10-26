function description()
    return {
        style = "grouped",
        fidelity = {separator = "system", alignment = "leading", link_highlight = "white", appear = "reload"},
        title = {key = "PrivacySettings.Passcode"},
        sections = {
            {
                id = "lock",
                footer = {key = "Passcode.OnFooter"},
                rows = {
                    {id = "lock", kind = "switch", title = {key = "PrivacySettings.Passcode"},
                        on = "isPasscodeSet", action = "setPasscodeLockOn:"},
                },
            },
            {
                id = "security",
                visible = "isPasscodeSet",
                footer = {key = "Passcode.AutoLockAndSimpleFooter"},
                rows = {
                    {id = "auto_lock", kind = "disclosure", title = {key = "PasscodeSettings.AutoLock"},
                        value = "autoLockTitle", action = "chooseAutoLock"},
                    {id = "simple", kind = "switch", title = {key = "PasscodeSettings.SimplePasscode"},
                        on = "isSimplePasscode", action = "setSimplePasscodeOn:"},
                    {id = "change", kind = "link", title = {key = "PasscodeSettings.ChangePasscode"},
                        tone = "accent", action = "changePasscode"},
                },
            },
        },
    }
end
