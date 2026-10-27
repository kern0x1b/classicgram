function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {key = "Settings.MyAccount"},
        sections = {
            {
                id = "identity",
                footer = {key = "Settings.PublicLinkFooter"},
                rows = {
                    {id = "name", kind = "value", title = {key = "Contacts.SortByName"}, value = "nameText", action = "nameTapped"},
                    {id = "phone", kind = "value", title = {key = "Contacts.PhoneNumber"}, value = "phoneText", action = "phoneTapped"},
                    {id = "username", kind = "value", title = {key = "Username.Title"}, value = "usernameText", action = "usernameTapped"},
                    {id = "public_link", kind = "value", title = {key = "GroupInfo.PublicLink"}, value = "publicLinkText", action = "publicLinkTapped"},
                },
            },
            {
                id = "profile",
                header = {key = "Settings.ProfileHeader"},
                rows = {
                    {id = "photos", kind = "value", title = {key = "Settings.ProfilePhotos"}, value = "photosText", action = "photosTapped"},
                    {id = "birthday", kind = "value", title = {key = "Settings.Birthday"}, value = "birthdayText", action = "birthdayTapped"},
                    {id = "personal_channel", kind = "value", title = {key = "Settings.PersonalChannelItem"}, value = "personalChannelText", action = "personalChannelTapped"},
                    {id = "colour", kind = "disclosure", title = {key = "NameColor.Title.Account"}, value = "colourText", action = "colourTapped"},
                    {id = "emoji_status", kind = "disclosure", title = {key = "Premium.EmojiStatus"}, value = "emojiStatusText", action = "emojiStatusTapped"},
                    {id = "profile_music", kind = "disclosure", title = {key = "Attachment.ProfileMusic"}, action = "profileMusicTapped"},
                },
            },
            {
                id = "email",
                header = {key = "CheckoutInfo.ReceiverInfoEmail"},
                footer = {key = "Settings.LoginEmailFooter"},
                rows = {
                    {id = "login_email", kind = "action", title = {key = "PrivacySettings.LoginEmail"}, action = "loginEmailTapped"},
                    {id = "verify_email", kind = "action", title = {key = "LoginEmail.Title"}, action = "verifyEmailTapped"},
                },
            },
        },
    }
end
