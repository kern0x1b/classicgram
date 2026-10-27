function description()
    return {
        style = "plain",
        fidelity = "media_list",
        title = {source = "screenTitle"},
        sections = {
            {
                id = "messages",
                dynamic = "messageRows",
                more = {available = "canLoadMore", action = "loadMoreMessages"},
            },
        },
    }
end
