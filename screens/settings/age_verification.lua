function description()
    return {
        style = "grouped",
        done = true,
        fidelity = "settings_grouped",
        title = {key = "AgeVerification.Title"},
        sections = {
            {component = "rows_section", id = "verify", footer = {source = "bodyText"}, rows = {
                {component = "action_row", id = "verify", title = {key = "AgeVerification.Verify"},
                    action = "verifyPressed", visible = "hasBotUsername"},
            }},
        },
    }
end
