function description()
    return {
        style = "plain",
        fidelity = "plain_rows",
        title = {source = "screenTitle"},
        search = {placeholder = {key = "Common.Search"}, changed = "searchChanged:", submitted = "searchSubmitted"},
        refresh = {action = "reloadTopics"},
        right_items = {
            {title = {key = "ChatList.ContextMenuBadgeNew"}, action = "newTopicPressed", visible = "showsNewTopicButton", bold = false},
            {title = {key = "Common.Done"}, action = "finishReordering", bold = true, visible = "isReordering"},
        },
        sections = {
            {
                id = "pinned",
                visible = "showsPinnedSection",
                dynamic = "pinnedRows",
                reorder = "moveFrom:to:",
            },
            {
                id = "topics",
                dynamic = "topicRows",
                more = {available = "hasMoreTopics", action = "loadMoreTopics"},
            },
        },
    }
end
