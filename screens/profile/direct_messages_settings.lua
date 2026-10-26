function description()
    return {
        style = "grouped",
        fidelity = "settings_leading_lines",
        title = {source = "screenTitle"},
        sections = {
            {
                id = "enable",
                rows = {
                    {component = "switch_row", id = "accept", title = {key = "DirectMessages.Accept"},
                        on = "isEnabled", action = "setEnabled:"},
                },
            },
            {
                id = "details",
                visible = "hasDetailSection",
                footer = {source = "priceFooterText"},
                rows = {
                    {component = "disclosure_row", id = "price", title = {key = "GroupInfo.Permissions.ChargeForMessages"},
                        value = "priceRowDetailText", action = "promptForPrice"},
                    {component = "disclosure_row", id = "topics", title = {key = "DirectMessages.OpenDirectMessages"},
                        action = "openTopics", visible = "hasTopicsChat"},
                },
            },
        },
    }
end
