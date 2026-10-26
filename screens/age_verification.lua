function description()
    return {
        style = "grouped",
        done = true,
        fidelity = {separator = "system", alignment = "system", link_highlight = "system", appear = "keep"},
        title = {key = "AgeVerification.Title", fallback = "Age Verification"},
        sections = {
            {
                id = "verify",
                footer = {source = "bodyText"},
                rows = {
                    {id = "verify", kind = "action",
                        title = {key = "AgeVerification.Verify", fallback = "Verify My Age"},
                        action = "verifyPressed", visible = "hasBotUsername"},
                },
            },
        },
    }
end
