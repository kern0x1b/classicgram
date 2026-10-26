function description()
    return {
        style = "plain",
        fidelity = "settings_grouped",
        title = {key = "TimeZoneSelection.Title"},
        reveal_checked = true,
        sections = {
            {
                id = "zones",
                dynamic = "zoneRows",
            },
        },
    }
end
