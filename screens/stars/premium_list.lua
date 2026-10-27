function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {source = "screenTitle"},
        sections = {
            {
                id = "rows",
                dynamic = "rowItems",
                status = {
                    loading = "isLoadingWithoutRows",
                    loading_text = {key = "Channel.NotificationLoading"},
                    empty_text = {source = "statusText"},
                },
            },
        },
    }
end
