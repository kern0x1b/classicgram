function description()
    return {
        style = "plain",
        fidelity = "settings_grouped",
        title = {key = "PeerInfo.PaneRecommended", args = {{format = "count", source = "shownCount"}}},
        sections = {
            {
                id = "chats",
                dynamic = "chatRows",
            },
        },
    }
end
