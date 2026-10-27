function description()
    return {
        style = "grouped",
        fidelity = "plain_rows",
        title = {key = "ChatEvents.OtherActions"},
        sections = {
            {
                id = "categories",
                footer = {key = "ChatEvents.RarerActionsFooter"},
                dynamic = "categoryRows",
            },
        },
    }
end
