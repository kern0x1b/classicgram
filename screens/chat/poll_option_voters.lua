function description()
    return {
        style = "plain",
        fidelity = "media_list",
        title = {source = "screenTitle"},
        refresh = {action = "loadFirstPage"},
        sections = {
            {
                id = "voters",
                dynamic = "voterRows",
                more = {available = "canLoadMore", action = "loadMoreVoters"},
                status = {
                    loading = "isLoading",
                    loading_text = {key = "Channel.NotificationLoading"},
                    failed = "didFail",
                    failed_text = {key = "Chat.CouldNotLoadVoters"},
                    empty_text = {key = "Chat.NoneYet"},
                },
            },
        },
    }
end
