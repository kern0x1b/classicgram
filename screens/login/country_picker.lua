function description()
    return {
        style = "plain",
        fidelity = "settings_grouped",
        title = {key = "Login.SelectCountry.Title"},
        left = {title = {key = "Common.Cancel"}, action = "cancelPressed"},
        search = {placeholder = {key = "Common.Search"}, changed = "applyQuery:"},
        section_list = "countrySections",
        section_index = "countryIndexTitles",
    }
end
