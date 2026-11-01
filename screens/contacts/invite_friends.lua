function description()
    return {
        style = "plain",
        fidelity = "settings_grouped",
        title = {key = "Contacts.InviteFriends"},
        right = {title = {source = "inviteButtonTitle"}, action = "invite", enabled = "canInvite", bold = false},
        sections = {
            {
                id = "entries",
                dynamic = "entryRows",
            },
        },
    }
end
