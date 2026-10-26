function description()
    return {
        style = "grouped",
        fidelity = {separator = "system", alignment = "leading", link_highlight = "white", appear = "reload"},
        title = {key = "PrivacySettings.Passcode", fallback = "Passcode Lock"},
        sections = {
            {
                id = "lock",
                footer = {key = "Passcode.OnFooter",
                    fallback = "When the passcode is on, Telegram asks for it before showing your chats again."},
                rows = {
                    {id = "lock", kind = "switch", title = {key = "PrivacySettings.Passcode", fallback = "Passcode Lock"},
                        on = "isPasscodeSet", action = "setPasscodeLockOn:"},
                },
            },
            {
                id = "security",
                visible = "isPasscodeSet",
                footer = {key = "Passcode.AutoLockAndSimpleFooter",
                    fallback = "Auto-Lock is how long Telegram may stay open in the background before it asks again. " ..
                        "A simple passcode is four digits; turn it off to use letters and numbers instead."},
                rows = {
                    {id = "auto_lock", kind = "disclosure", title = {key = "PasscodeSettings.AutoLock", fallback = "Auto-Lock"},
                        value = "autoLockTitle", action = "chooseAutoLock"},
                    {id = "simple", kind = "switch", title = {key = "PasscodeSettings.SimplePasscode", fallback = "Simple Passcode"},
                        on = "isSimplePasscode", action = "setSimplePasscodeOn:"},
                    {id = "change", kind = "link", title = {key = "PasscodeSettings.ChangePasscode", fallback = "Change Passcode"},
                        tone = "accent", action = "changePasscode"},
                },
            },
        },
    }
end
