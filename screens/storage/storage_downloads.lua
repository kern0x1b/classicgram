function description()
    return {
        style = "grouped",
        fidelity = "settings_leading",
        title = {source = "screenTitle"},
        right = {title = {source = "pauseAllTitle"}, enabled = "canPauseAll", action = "pauseAllTapped"},
        sections = {
            {
                id = "downloads",
                header = {source = "downloadsHeader"},
                dynamic = "entryRows",
                more = {available = "showsLoadMore", action = "loadMoreDownloads"},
                status = {
                    loading = "isLoading",
                    loading_text = {key = "Channel.NotificationLoading"},
                    empty_text = {key = "Storage.NothingDownloaded"},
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
