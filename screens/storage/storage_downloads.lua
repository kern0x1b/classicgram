function description()
    return {
        style = "grouped",
        fidelity = "settings_leading",
        title = {source = "screenTitle"},
        right = {title = {source = "pauseAllTitle"}, enabled = "canPauseAll", action = "pauseAllTapped", bold = false},
        sections = {
            {
                id = "downloads",
                header = {source = "downloadsHeader"},
                dynamic = "entryRows",
                more = {available = "showsLoadMore", action = "loadMoreDownloads"},
                status = {
                    loading = "isLoading",
                    loading_text = {key = "Channel.NotificationLoading"},
                    failed = "loadFailed",
                    failed_text = {key = "Stats.LoadFailed"},
                    empty_text = {key = "Storage.NothingDownloaded"},
                },
            },
            {
                id = "retry",
                untitled_header = 14,
                visible = "loadFailed",
                rows = {
                    {id = "retry", kind = "action", title = {key = "Common.Retry"}, action = "retryPressed"},
                },
            },
            {
                id = "clear",
                untitled_header = 14,
                visible = "hasEntries",
                dynamic = "clearRows",
            },
        },
    }
end
