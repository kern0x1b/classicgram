function description()
    return {
        style = "plain",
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
