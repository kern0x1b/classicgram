function description()
    return {
        style = "grouped",
        fidelity = {separator = "grouped", alignment = "leading", link_highlight = "system", appear = "keep"},
        title = {source = "screenTitle"},
        sections = {
            {
                id = "enable",
                rows = {
                    {id = "accept", kind = "switch",
                        title = {key = "DirectMessages.Accept", fallback = "Accept Direct Messages"},
                        on = "isEnabled", action = "setEnabled:"},
                },
            },
            {
                id = "details",
                visible = "hasDetailSection",
                footer = {source = "priceFooterText"},
                rows = {
                    {id = "price", kind = "disclosure",
                        title = {key = "GroupInfo.Permissions.ChargeForMessages", fallback = "Charge for Messages"},
                        value = "priceRowDetailText", action = "promptForPrice"},
                    {id = "topics", kind = "disclosure", visible = "hasTopicsChat",
                        title = {key = "DirectMessages.OpenDirectMessages", fallback = "Open Direct Messages"},
                        action = "openTopics"},
                },
            },
        },
    }
end
