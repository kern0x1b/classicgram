function description()
    return {
        style = "plain",
        fidelity = "plain_rows",
        title = {source = "screenTitle"},
        right = {title = {source = "filterTitle"}, action = "filterPressed", bold = false},
        search = {placeholder = {key = "Common.Search"}, changed = "searchChanged:", submitted = "searchSubmitted"},
        section_list = "eventSections",
    }
end
