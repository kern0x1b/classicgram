function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {source = "listTitle"},
        segmented = {items = "tabTitles", selected = "selectedTab", select = "selectTab:", placement = "bar", background = "list", inset = 6, touch = "up", style = "pillTabs"},
        sections = {
            {
                id = "rows",
                footer = {source = "commentText"},
                status = {
                    loading = "isLoading",
                    loading_text = {key = "Channel.NotificationLoading"},
                    empty_text = {source = "emptyText"},
                },
                more = {available = "hasMoreRows", action = "loadMoreRows"},
                dynamic = "listRows",
            },
        },
    }
end
