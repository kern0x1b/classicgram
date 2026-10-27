function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {key = "ChatSettings.TextSize"},
        sections = {
            {
                id = "sizes",
                footer = {key = "Appearance.TextSizeFooter"},
                dynamic = "sizeRows",
            },
        },
    }
end
