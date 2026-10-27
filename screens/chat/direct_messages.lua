function description()
    return {
        style = "plain",
        fidelity = "settings_grouped",
        title = {source = "screenTitle"},
        sections = {
            {
                id = "topics",
                dynamic = "topicRows",
                status = {
                    loading = "isLoading",
                    loading_text = {key = "Channel.NotificationLoading"},
                    empty_text = {key = "ChatList.MonoforumEmptyText"},
                },
            },
        },
    }
end
