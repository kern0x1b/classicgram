function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {key = "Stickers.MyStickerSets"},
        sections = {
            {
                id = "create",
                dynamic = "createRows",
            },
            {
                id = "sets",
                footer = {source = "setsFooter"},
                dynamic = "setRows",
                more = {available = "canLoadMore", action = "loadMoreSets"},
                status = {
                    loading = "isLoading",
                    loading_text = {key = "Channel.NotificationLoading"},
                },
            },
        },
    }
end
