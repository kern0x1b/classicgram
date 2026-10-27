function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {source = "screenTitle"},
        bottom_button = {title = "joinTitle", action = "joinPressed", enabled = "canJoin", visible = "needsJoinAction"},
        sections = {
            {
                id = "chats",
                header = {source = "missingTitle"},
                footer = {source = "addedText"},
                dynamic = "chatRows",
            },
        },
    }
end
