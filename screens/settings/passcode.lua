function description()
    return {
        style = "grouped",
        fidelity = "passcode_lock",
        title = {key = "PrivacySettings.Passcode"},
        sections = {
            {component = "rows_section", id = "lock", footer = {key = "Passcode.OnFooter"}, rows = {
                {component = "switch_row", id = "lock", title = {key = "PrivacySettings.Passcode"},
                    on = "isPasscodeSet", action = "setPasscodeLockOn:"},
            }},
            {component = "rows_section", id = "security", visible = "isPasscodeSet",
                footer = {key = "Passcode.AutoLockAndSimpleFooter"}, rows = {
                {id = "auto_lock", kind = "choice", title = {key = "PasscodeSettings.AutoLock"},
                    choice = {current = "autoLockSeconds", choose = "setAutoLockSeconds:", options = {
                        {title = {key = "Passcode.AutoLockImmediately"}, value = 0},
                        {title = {key = "PasscodeSettings.AutoLock.IfAwayFor_1minute"}, value = 60},
                        {title = {key = "PasscodeSettings.AutoLock.IfAwayFor_5minutes"}, value = 300},
                        {title = {key = "PasscodeSettings.AutoLock.IfAwayFor_1hour"}, value = 3600},
                        {title = {key = "PasscodeSettings.AutoLock.IfAwayFor_5hours"}, value = 18000},
                    }}},
                {component = "switch_row", id = "simple", title = {key = "PasscodeSettings.SimplePasscode"},
                    on = "isSimplePasscode", action = "setSimplePasscodeOn:"},
                {component = "link_row", id = "change", title = {key = "PasscodeSettings.ChangePasscode"},
                    tone = "accent", action = "changePasscode"},
            }},
        },
    }
end
