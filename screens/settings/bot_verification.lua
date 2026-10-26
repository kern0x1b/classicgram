function description()
    return {
        style = "grouped",
        title = {key = "BotVerification.ChooseChat"},
        fidelity = "settings_grouped",
        sections = {
            {
                id = "bot",
                untitled_header = 0,
                footer = {key = "BotVerification.ChooseBotInfo"},
                rows = {
                    {id = "bot", kind = "disclosure", title = {key = "ChatbotSetup.BotSearchPlaceholder"},
                        value = "botNameText", action = "askForBotUsername"},
                },
            },
            {
                id = "status",
                visible = "isChecked",
                untitled_header = 0,
                untitled_footer = 12,
                rows = {
                    {id = "status", kind = "value",
                        title = {key = "BotVerification.Verify.Placeholder", args = {{format = "text", source = "organizationName"}}},
                        value = "emptyText"},
                },
            },
            {
                id = "actions",
                visible = "isChecked",
                untitled_header = 0,
                untitled_footer = 12,
                rows = {
                    {id = "verify", kind = "action", title = {key = "BotVerification.Verify.Verify"}, action = "askForGrantTarget"},
                    {id = "remove", kind = "destructive", title = {key = "BotVerification.Remove.Remove"}, action = "askForRevokeTarget"},
                },
            },
        },
    }
end
