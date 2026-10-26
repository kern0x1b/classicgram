function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {key = "ChatbotSetup.TitleItem"},
        right = {title = {key = "Common.Save"}, action = "save", enabled = "canSave"},
        sections = {
            {
                id = "bot",
                footer = {key = "ChatbotSetup.Text"},
                rows = {
                    {id = "bot", kind = "disclosure", title = {key = "Business.Bot"}, value = "botDetail", action = "askForBotUsername"},
                },
            },
            {
                id = "recipients",
                header = {key = "BusinessMessageSetup.RecipientsSectionHeader"},
                dynamic = "recipientRows",
            },
            {
                id = "rights",
                header = {key = "ChatbotSetup.PermissionsSectionHeader"},
                dynamic = "rightRows",
            },
            {
                id = "disconnect",
                visible = "hasBot",
                rows = {
                    {id = "disconnect", kind = "destructive", title = {key = "Business.DisconnectBot"}, action = "confirmDisconnect"},
                },
            },
        },
    }
end
