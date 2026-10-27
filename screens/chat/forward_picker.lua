function description()
    return {
        style = "plain",
        fidelity = "chat_picker",
        title = {source = "screenTitle"},
        left = {title = {key = "Common.Cancel"}, action = "cancelPressed"},
        right = {title = {source = "doneTitle"}, action = "donePressed", enabled = "canFinish", visible = "allowsMultiplePicks"},
        search = {placeholder = {key = "Common.Search"}, changed = "searchChanged:"},
        section_list = "pickerSections",
        section_index = "sectionIndexTitles",
    }
end
