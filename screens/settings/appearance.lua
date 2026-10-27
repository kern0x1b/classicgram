function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {key = "Settings.Appearance"},
        sections = {
            {
                id = "background",
                dynamic = "backgroundRows",
            },
            {
                id = "message",
                header = {key = "Appearance.MessageSection"},
                footer = {key = "Appearance.TextSizeFooter"},
                dynamic = "messageRows",
            },
            {
                id = "chats",
                header = {key = "DialogList.Title"},
                footer = {key = "Appearance.ChatsSectionFooter"},
                dynamic = "chatRows",
            },
        },
    }
end
