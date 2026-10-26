function description()
    return {
        style = "plain",
        fidelity = "settings_grouped",
        title = {key = "Chat.SeenBy"},
        sections = {
            {
                id = "viewers",
                footer = {source = "statusText"},
                dynamic = "viewerRows",
                status = {
                    loading = "isLoading",
                    loading_text = {key = "Channel.NotificationLoading"},
                },
            },
        },
    }
end
