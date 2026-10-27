function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {key = "Settings.Title"},
        editable = true,
        sections = {
            {
                id = "identity",
                untitled_header = 0,
                header_slot = {slot = "profile", height = 86, name = "displayName", status = "connectionStatus", avatar = "profileAvatar"},
                rows = {
                    {id = "photo", kind = "action", title = {key = "Settings.SetProfilePhoto"}, action = "changeProfilePhoto"},
                },
            },
            {
                id = "suggestions",
                visible = "showsSuggestions",
                dynamic = "suggestionRows",
            },
            {
                id = "accounts",
                dynamic = "accountRows",
            },
            {
                id = "profile",
                rows = {
                    {id = "my_profile", kind = "disclosure", title = {key = "Settings.MyProfile"}, action = "openMyProfile"},
                    {id = "my_account", kind = "disclosure", title = {key = "Settings.MyAccount"}, action = "openMyAccount"},
                },
            },
            {
                id = "proxy",
                rows = {
                    {id = "proxy", kind = "value", title = {key = "SocksProxySetup.Title"}, value = "proxyDetail",
                        disclosure = true, action = "openProxy"},
                },
            },
            {
                id = "shortcuts",
                rows = {
                    {id = "saved_messages", kind = "disclosure", title = {key = "Settings.SavedMessages"}, action = "openSavedMessages"},
                    {id = "message_tags", kind = "disclosure", title = {key = "Premium.MessageTags"}, action = "openMessageTags"},
                    {id = "recent_calls", kind = "disclosure", title = {key = "CallSettings.RecentCalls"}, action = "openRecentCalls"},
                    {id = "devices", kind = "disclosure", title = {key = "Settings.Devices"}, action = "openDevices"},
                    {id = "chat_folders", kind = "disclosure", title = {key = "Settings.ChatFolders"}, action = "openChatFolders"},
                    {id = "my_stories", kind = "disclosure", title = {key = "Settings.MyStories"}, visible = "showsStories", action = "openMyStories"},
                },
            },
            {
                id = "advanced",
                rows = {
                    {id = "notifications", kind = "disclosure", title = {key = "Settings.NotificationsAndSounds"}, action = "openNotifications"},
                    {id = "privacy", kind = "disclosure", title = {key = "Settings.PrivacySettings"}, action = "openPrivacy"},
                    {id = "data", kind = "disclosure", title = {key = "Settings.ChatSettings"}, action = "openData"},
                    {id = "appearance", kind = "disclosure", title = {key = "Settings.Appearance"}, action = "openAppearance"},
                    {id = "language", kind = "disclosure", title = {key = "Settings.AppLanguage"}, action = "openAppLanguage"},
                },
            },
            {
                id = "payment",
                rows = {
                    {id = "premium", kind = "value", title = {key = "Settings.Premium"}, value = "premiumSummary",
                        disclosure = true, action = "openPremium"},
                    {id = "stars", kind = "disclosure", title = {key = "Stars.Intro.Title"}, action = "openStars"},
                },
            },
            {
                id = "extra",
                rows = {
                    {id = "verify_accounts", kind = "disclosure", title = {key = "PeerInfo.VerifyAccounts"}, action = "openVerifiedAccounts"},
                    {id = "public_posts", kind = "disclosure", title = {key = "DialogList.SearchSectionPublicPosts"}, action = "openPublicPostSearch"},
                },
            },
            {
                id = "help",
                footer = {source = "versionFooter"},
                rows = {
                    {id = "support", kind = "disclosure", title = {key = "Settings.Support"}, action = "openSupport"},
                    {id = "faq", kind = "disclosure", title = {key = "Settings.FAQ"}, action = "openFAQ"},
                    {id = "privacy_policy", kind = "disclosure", title = {key = "Permissions.PrivacyPolicy"}, action = "openPrivacyPolicy"},
                },
            },
            {
                id = "logout",
                visible = "showsLogout",
                rows = {
                    {id = "logout", kind = "destructive", title = {key = "Settings.Logout"}, action = "confirmLogout"},
                },
            },
        },
    }
end
