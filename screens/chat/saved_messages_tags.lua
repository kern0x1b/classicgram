function description()
    return {
        style = "plain",
        fidelity = "settings_grouped_lines",
        title = {source = "screenTitle"},
        right = {title = {key = "WebBrowser.Reload"}, action = "reloadTags", bold = false},
        sections = {
            {
                id = "tags",
                dynamic = "tagRows",
                status = {
                    loading = "isLoading",
                    loading_text = {key = "Channel.NotificationLoading"},
                    empty_text = {key = "SavedMessagesTags.TagASavedMessageWithA"},
                },
            },
        },
    }
end
