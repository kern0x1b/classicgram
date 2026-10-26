function description()
    return {
        style = "plain",
        fidelity = "settings_grouped",
        title = {source = "reactorsTitle"},
        right = {title = {key = "Common.Done"}, action = "close"},
        sections = {
            {
                id = "reactors",
                dynamic = "reactorRows",
                status = {
                    loading = "isLoading",
                    loading_text = {key = "Channel.NotificationLoading"},
                    empty_text = {key = "ReactionPicker.NobodyHasReactedYet"},
                },
            },
        },
    }
end
