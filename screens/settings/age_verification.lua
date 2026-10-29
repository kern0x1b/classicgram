function description()
    return {
        data_source = "TGAgeVerificationDataSource",
        style = "grouped",
        done = true,
        fidelity = "settings_grouped",
        title = {key = "AgeVerification.Title"},
        sections = {
            {component = "rows_section", id = "verify",
                footer = {key = "AgeVerification.Text", args = {{format = "count", source = "minAge"}}}, rows = {
                {component = "action_row", id = "verify", title = {key = "AgeVerification.Verify"},
                    action = "verifyPressed", visible = "hasBotUsername"},
            }},
        },
    }
end
