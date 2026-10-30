function description()
    return {
        style = "plain",
        fidelity = "plain_rows",
        title = {source = "reactorsTitle"},
        right = {title = {key = "Common.Done"}, action = "close"},
        segmented = {items = "filterTitles", selected = "selectedFilterIndex", select = "selectFilter:", placement = "bar", background = "plate", inset = 8, shown_above = 2, touch = "down", style = "buttonGroup"},
        sections = {
            {
                id = "reactors",
                dynamic = "reactorRows",
                more = {available = "hasMoreRows", action = "loadMoreRows"},
                status = {
                    loading = "isLoading",
                    loading_text = {key = "Channel.NotificationLoading"},
                    empty_text = {key = "ReactionPicker.NobodyHasReactedYet"},
                },
            },
        },
    }
end
