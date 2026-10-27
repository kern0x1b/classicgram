function description()
    return {
        style = "plain",
        fidelity = "media_list",
        title = {key = "Premium.Business.Replies.Title"},
        editable = true,
        sections = {
            {
                id = "shortcuts",
                dynamic = "shortcutRows",
                reorder = "moveFrom:to:",
                status = {empty_text = {key = "QuickReplies.EmptyState.Text"}},
            },
        },
    }
end
