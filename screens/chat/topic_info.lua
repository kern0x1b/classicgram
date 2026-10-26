function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {key = "Topics.TopicInfo"},
        sections = {
            {
                id = "details",
                dynamic = "detailRows",
            },
            {
                id = "recent",
                header = {key = "Topics.Info.RecentMessagesHeader"},
                dynamic = "recentRows",
            },
            {
                id = "unpin",
                visible = "canPinMessages",
                rows = {
                    {id = "unpin", kind = "destructive", title = {key = "Chat.PanelUnpinAllMessages"}, action = "unpinAll"},
                },
            },
        },
    }
end
