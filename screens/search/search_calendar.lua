function description()
    return {
        style = "plain",
        fidelity = "settings_grouped",
        title = {key = "Chat.JumpToDate"},
        sections = {
            {
                id = "days",
                dynamic = "dayRows",
                status = {
                    loading = "isLoading",
                    loading_text = {key = "Channel.NotificationLoading"},
                    empty_text = {key = "Conversation.EmptyPlaceholder"},
                },
            },
        },
    }
end
