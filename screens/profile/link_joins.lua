function description()
    return {
        style = "plain",
        fidelity = "settings_grouped",
        title = {key = "InviteLink.JoinedListTitle"},
        sections = {
            {
                id = "joins",
                header = {source = "headerText"},
                dynamic = "joinRows",
                more = {available = "canLoadMore", action = "loadMoreJoins"},
            },
        },
    }
end
