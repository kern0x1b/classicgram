function description()
    return {
        style = "plain",
        fidelity = "media_list",
        title = {key = "Stats.PublicForwards"},
        refresh = {action = "loadFirstPage"},
        sections = {
            {
                id = "forwards",
                dynamic = "forwardRows",
                more = {available = "canLoadMore", action = "loadMoreForwards"},
                status = {
                    loading = "isLoading",
                    loading_text = {key = "Channel.NotificationLoading"},
                    failed = "didFail",
                    failed_text = {key = "Stats.LoadFailed"},
                    empty_text = {key = "Chat.NoneYet"},
                },
            },
        },
    }
end
