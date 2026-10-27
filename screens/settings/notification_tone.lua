function description()
    return {
        style = "plain",
        fidelity = "settings_grouped",
        title = {key = "Notifications.TextTone"},
        sections = {
            {
                id = "tones",
                footer = {key = "Notifications.ToneSectionFooter"},
                dynamic = "toneRows",
            },
        },
    }
end
