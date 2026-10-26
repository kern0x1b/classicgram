function description()
    return {
        style = "grouped",
        title = {key = "Settings.PrivacySettings"},
        fidelity = "settings_grouped",
        sections = {
            {
                id = "security",
                footer = {key = "Privacy.SecuritySectionFooter"},
                rows = {
                    {id = "blocked", kind = "disclosure", title = {key = "Settings.BlockedUsers"},
                        action = {screen = "blockedUsersController"}},
                    {id = "websites", kind = "disclosure", title = {key = "AuthSessions.LoggedInWithTelegram"},
                        action = {screen = "connectedWebsitesController"}},
                    {id = "passcode", kind = "disclosure", title = {key = "PrivacySettings.Passcode"},
                        value = "passcodeText", action = {screen = "passcodeController"}},
                    {id = "two_step", kind = "disclosure", title = {key = "PrivacySettings.TwoStepAuth"},
                        value = "twoStepText", action = {screen = "twoStepController"}},
                    {id = "auto_delete", kind = "choice", title = {key = "PeerInfo.AutoremoveMessages"},
                        choice = {current = "autoDeleteSeconds", choose = "chooseAutoDelete:", options = {
                            {title = {key = "Autoremove.OptionOff"}, value = 0},
                            {title = {key = "Privacy.AutoDelete.OneDay"}, value = 86400},
                            {title = {key = "Privacy.AutoDelete.OneWeek"}, value = 604800},
                            {title = {key = "Privacy.AutoDelete.OneMonth"}, value = 2678400},
                        }}},
                },
            },
            {
                id = "email",
                footer = {key = "PrivacySettings.LoginEmailSetupInfo"},
                rows = {
                    {id = "login_email", kind = "disclosure", title = {key = "PrivacySettings.LoginEmail"},
                        value = "loginEmailText", action = "startLoginEmail"},
                },
            },
            {
                id = "privacy",
                header = {key = "PrivacySettings.PrivacyTitle"},
                footer = {key = "Privacy.WhoMaySeeAndReachYou"},
                dynamic = "privacyRows",
            },
            {
                id = "delete",
                footer = {key = "PrivacySettings.DeleteAccountHelp"},
                rows = {
                    {id = "account_ttl", kind = "choice", title = {key = "PrivacySettings.DeleteAccountIfAwayFor"},
                        choice = {current = "accountTtlDays", choose = "chooseAccountTtl:", options = {
                            {title = {key = "Privacy.AutoDelete.OneMonth"}, value = 30},
                            {title = {key = "Privacy.AccountTtl.ThreeMonths"}, value = 90},
                            {title = {key = "Privacy.AccountTtl.SixMonths"}, value = 180},
                            {title = {key = "Privacy.AccountTtl.OneYear"}, value = 365},
                        }}},
                    {id = "delete_now", kind = "destructive", title = {key = "DeleteAccount.DeleteNowTitle"},
                        action = "confirmAccountDeletion"},
                },
            },
        },
    }
end
