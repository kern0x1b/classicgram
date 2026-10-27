function description()
    return {
        style = "plain",
        fidelity = "settings_grouped_lines",
        title = {source = "pageTitle"},
        right = {title = {key = "ChatList.ContextMenuBadgeNew"}, action = "createAlbumPressed", bold = false, visible = "isAlbumsList"},
        sections = {
            {
                id = "stories",
                dynamic = "storyRows",
                more = {available = "canLoadMore", action = "loadMore"},
            },
        },
    }
end
