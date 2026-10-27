function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {key = "Login.TermsOfServiceHeader"},
        right = {title = {key = "Call.Accept"}, action = "acceptTapped", enabled = "canAccept"},
        sections = {
            {
                id = "decline",
                rich_footer = {source = "bodyText", link = "openLink:"},
                rows = {
                    {id = "decline", kind = "destructive", title = {key = "Call.Decline"}, action = "confirmDecline"},
                },
            },
        },
    }
end
