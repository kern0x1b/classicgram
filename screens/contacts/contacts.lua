function description()
    return {
        style = "plain",
        fidelity = "plain_rows",
        title = {key = "Contacts.Title"},
        left_items = {
            {title = {key = "Contacts.Sort"}, action = "sortTapped", visible = "showsSortButton"},
        },
        search = {placeholder = {key = "Common.Search"}, changed = "searchChanged:"},
        refresh = {action = "reloadContacts"},
        section_list = "contactSections",
        section_index = "contactIndexTitles",
    }
end
