function description()
    return {
        style = "grouped",
        fidelity = "plain_rows",
        title = {key = "Channel.AdminLogFilter.Title"},
        left = {title = {key = "Common.Cancel"}, action = "cancelPressed"},
        right = {title = {key = "Common.Done"}, action = "donePressed", enabled = "canDone", bold = true},
        sections = {
            {
                id = "all",
                dynamic = "allRows",
            },
            {
                id = "categories",
                footer = {key = "ChatEvents.OnlySelectedKindsListed"},
                dynamic = "categoryRows",
            },
            {
                id = "admins",
                header = {key = "Channel.AdminLogFilter.AdminsTitle"},
                footer = {key = "ChatEvents.OnlySelectedAdminsListed"},
                visible = "hasAdmins",
                dynamic = "adminRows",
            },
        },
    }
end
