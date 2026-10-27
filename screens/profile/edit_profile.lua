function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {key = "Settings.MyProfile"},
        right_items = {
            {title = {key = "Conversation.LinkDialogSave"}, action = "save", enabled = "canSave", bold = true},
        },
        sections = {
            {id = "name", dynamic = "nameRows"},
            {id = "username", footer = {key = "EditProfile.UsernameFooter"}, dynamic = "usernameRows"},
            {id = "bio", footer = {key = "EditProfile.BioFooter"}, dynamic = "bioRows"},
        },
    }
end
