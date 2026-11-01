function description()
    return {
        style = {source = "tableStyle"},
        fidelity = "settings_grouped_lines",
        title = {source = "pageTitle"},
        right_items = {
            {title = {source = "shareTitle"}, action = "sharePressed", visible = "shareVisible", bold = false},
            {title = {source = "addTitle"}, action = "togglePressed", enabled = "toggleEnabled", visible = "addVisible", bold = true},
            {title = {source = "removeTitle"}, action = "togglePressed", enabled = "toggleEnabled", visible = "removeVisible", bold = false},
            {title = {source = "editStickersTitle"}, action = "editStickersPressed", visible = "editStickersVisible", bold = true},
            {title = {source = "editTitle"}, action = "editPressed", visible = "editVisible", bold = "editBold"},
        },
        search = {placeholder = {key = "Stickers.Search"}, changed = "searchChanged:", visible = "searchVisible"},
        bottom_button = {title = "bottomTitle", action = "bottomPressed", enabled = "bottomEnabled", visible = "bottomVisible", destructive = "bottomDestructive", positive = "bottomPositive"},
        section_list = "sections",
    }
end
