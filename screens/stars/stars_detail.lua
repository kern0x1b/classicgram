function description()
    return {
        style = "grouped",
        title = {source = "screenTitle"},
        fidelity = "settings_grouped_lines",
        sections = {
            {
                id = "details",
                footer = {source = "commentText"},
                dynamic = "pairRows",
            },
            {
                id = "actions",
                footer = {source = "actionsCommentText"},
                visible = "hasActions",
                dynamic = "actionRows",
            },
        },
    }
end
