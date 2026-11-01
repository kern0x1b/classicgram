function description()
    return {
        style = "plain",
        fidelity = "settings_grouped",
        title = {key = "Business.Links"},
        right = {title = {key = "Common.Add"}, action = "createLink", bold = false},
        sections = {
            {
                id = "links",
                dynamic = "linkRows",
                remove = {setter = "deleteLinkAt:", title = {key = "Common.Delete"}},
                status = {
                    loading = "isLoading",
                    loading_text = {key = "Channel.NotificationLoading"},
                    failed = "loadFailed",
                    failed_text = {key = "Business.LinksLoadFailed"},
                    empty_text = {key = "Business.LinksInfo"},
                },
            },
        },
    }
end
