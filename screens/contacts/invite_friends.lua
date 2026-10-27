function description()
    return {
        style = "plain",
        fidelity = "settings_grouped",
        title = {key = "Contacts.InviteFriends"},
        right = {title = {source = "inviteButtonTitle"}, action = "invite", enabled = "canInvite"},
        sections = {
            {
                id = "entries",
                dynamic = "entryRows",
            },
        },
    }
end
