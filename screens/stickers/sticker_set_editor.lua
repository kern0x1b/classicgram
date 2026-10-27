function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {source = "screenTitle"},
        right_items = {
            {title = {key = "Common.Create"}, action = "createTapped", enabled = "canCreate", visible = "showsCreate", bold = true},
            {title = {key = "Common.More"}, action = "actionsTapped", visible = "showsActions"},
        },
        sections = {
            {id = "pack", visible = "isCreated", dynamic = "fieldRows"},
            {
                id = "stickers",
                footer = {source = "stickersFooterText"},
                dynamic = "stickerRows",
                reorder = "moveSticker:to:",
            },
        },
    }
end
