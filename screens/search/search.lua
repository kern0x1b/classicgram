function description()
    return {
        style = "plain",
        fidelity = "plain_rows",
        title = {key = "Common.Search"},
        right_items = {
            {title = {key = "Common.Cancel"}, action = "cancel", bold = false},
        },
        search = {
            placeholder = {source = "searchPlaceholder"},
            changed = "searchTextChanged:",
            status = "searchStatusText",
        },
        segmented = {items = "scopeSegments", selected = "scopeIndex", select = "selectScope:", placement = "bar", background = "scope", inset = 6, touch = "down", style = "scopePlates", divided = true},
        section_list = "searchSections",
    }
end
