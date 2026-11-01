function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {key = "Calls.TabTitle"},
        segmented = {items = "modeTitles", selected = "modeIndex", select = "selectMode:", placement = "top", touch = "up", style = "buttonGroup"},
        left = {title = {source = "clearTitle"}, action = "clearHistoryTapped", enabled = "hasCalls", visible = "isTabRoot"},
        right = {title = {source = "rightTitle"}, action = "rightPressed", bold = false},
        sections = {
            {
                id = "calls",
                dynamic = "callRows",
                more = {available = "canLoadMore", action = "loadNextPage"},
                status = {
                    loading = "isLoading",
                    loading_text = {key = "Channel.NotificationLoading"},
                    failed = "didFail",
                    failed_text = {key = "Calls.HistoryLoadFailed"},
                    empty_text = {source = "emptyText"},
                },
            },
        },
    }
end
