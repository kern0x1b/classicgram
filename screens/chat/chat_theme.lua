function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {key = "Conversation.Theme.Title"},
        sections = {
            {
                id = "themes",
                footer = {key = "Conversation.Theme.Footer"},
                dynamic = "themeRows",
            },
        },
    }
end
