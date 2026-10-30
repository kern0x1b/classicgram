function description()
    return {
        data_source = "TGSavedMessagesDataSource",
        style = "plain",
        fidelity = "plain_rows",
        title = {source = "screenTitle"},
        right = {title = {source = "barTitle"}, action = "barPressed"},
        search = {placeholder = {key = "Chat.SearchTagsPlaceholder"}, changed = "searchChanged:"},
        segmented = {items = "scopeTitles", selected = "scopeIndex", select = "scopeSelected:", placement = "bar", background = "scope", inset = 6, touch = "down", style = "scopePlates"},
        section_list = "sections",
    }
end
