function description()
    return {
        style = "grouped",
        fidelity = "media_list",
        editable = "left",
        title = {key = "Attachment.ProfileMusic"},
        right = {title = {key = "Common.Add"}, action = "addTapped", bold = false},
        sections = {
            {
                id = "songs",
                footer = {source = "songsFooter"},
                dynamic = "songRows",
                remove = {setter = "removeSongAt:", title = {key = "Common.Delete"}},
                reorder = "moveSongFrom:to:",
            },
        },
    }
end
