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
                        title = {key = "DirectMessages.Accept"},
                        on = "isEnabled", action = "setEnabled:"},
                },
            },
            {
                id = "details",
                visible = "hasDetailSection",
                footer = {source = "priceFooterText"},
                rows = {
                    {id = "price", kind = "disclosure",
                        title = {key = "GroupInfo.Permissions.ChargeForMessages"},
                        value = "priceRowDetailText", action = "promptForPrice"},
                    {id = "topics", kind = "disclosure", visible = "hasTopicsChat",
                        title = {key = "DirectMessages.OpenDirectMessages"},
                        action = "openTopics"},
                },
            },
        },
    }
end
