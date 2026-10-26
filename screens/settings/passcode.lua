function description()
    return {
        style = "grouped",
        fidelity = "passcode_lock",
        title = {key = "PrivacySettings.Passcode"},
        sections = {
            {
                id = "lock",
                footer = {key = "Passcode.OnFooter"},
                rows = {
                    {component = "switch_row", id = "lock", title = {key = "PrivacySettings.Passcode"},
                        on = "isPasscodeSet", action = "setPasscodeLockOn:"},
                },
            },
            {
                id = "security",
                visible = "isPasscodeSet",
                footer = {key = "Passcode.AutoLockAndSimpleFooter"},
                rows = {
                    {component = "disclosure_row", id = "auto_lock", title = {key = "PasscodeSettings.AutoLock"},
                        value = "autoLockTitle", action = "chooseAutoLock"},
                    {component = "switch_row", id = "simple", title = {key = "PasscodeSettings.SimplePasscode"},
                        on = "isSimplePasscode", action = "setSimplePasscodeOn:"},
                    {component = "link_row", id = "change", title = {key = "PasscodeSettings.ChangePasscode"},
                        tone = "accent", action = "changePasscode"},
                },
            },
        },
    }
end
