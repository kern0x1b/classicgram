function description()
    return {
        style = "plain",
        fidelity = "settings_grouped",
        title = {key = "Settings.ChatList"},
        sections = {
            {
                id = "layouts",
                footer = {key = "ChatSettings.ChatListLayoutFooter"},
                dynamic = "layoutRows",
            },
        },
    }
end
