function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {key = "Business.Bot"},
        search = {placeholder = {key = "ChatbotSetup.BotSearchPlaceholder"}, changed = "setQuery:"},
        sections = {
            {
                id = "result",
                footer = {source = "footerText"},
                dynamic = "resultRows",
                status = {
                    loading = "isSearching",
                    loading_text = {key = "Channel.NotificationLoading"},
                },
            },
        },
    }
end
