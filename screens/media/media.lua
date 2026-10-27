function description()
    return {
        style = "plain",
        fidelity = "plain_rows",
        title = {source = "screenTitle"},
        search = {
            placeholder = {key = "Common.Search"},
            changed = "queryChanged:",
            submitted = "runQuery",
            visible = "searchVisible",
        },
        empty_state = {title = "emptyTitle"},
        section_list = "mediaSections",
    }
end
