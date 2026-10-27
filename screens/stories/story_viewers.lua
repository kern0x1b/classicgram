function description()
    return {
        style = "plain",
        fidelity = "settings_grouped",
        title = {key = "Story.ViewList.TitleViewers"},
        right = {title = {key = "Contacts.Sort"}, action = "sortPressed"},
        sections = {
            {
                id = "viewers",
                footer = {source = "footerText"},
                dynamic = "viewerRows",
                more = {available = "canLoadMore", action = "loadMore"},
            },
        },
    }
end
