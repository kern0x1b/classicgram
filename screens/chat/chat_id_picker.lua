function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {source = "pickerTitle"},
        right = {title = {source = "confirmButtonTitle"}, action = "confirm", enabled = "canConfirm", visible = "showsConfirm"},
        sections = {
            {
                id = "chats",
                header = {source = "promptText"},
                dynamic = "chatRows",
            },
        },
    }
end
