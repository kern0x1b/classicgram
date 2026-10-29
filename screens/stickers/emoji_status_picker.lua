function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {key = "Premium.EmojiStatus"},
        sections = {
            {
                id = "none",
                dynamic = "noneRows",
            },
            {
                id = "icons",
                footer = {source = "footerText"},
                dynamic = "iconRows",
            },
            {
                id = "clear",
                dynamic = "clearRows",
            },
        },
    }
end
