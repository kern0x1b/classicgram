function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {key = "Business.OpeningHours"},
        right = {title = {key = "Common.Save"}, action = "save", enabled = "canSave"},
        sections = {
            {
                id = "zone",
                dynamic = "zoneRows",
            },
            {
                id = "days",
                dynamic = "dayRows",
                footer = {source = "footerText"},
            },
        },
    }
end
