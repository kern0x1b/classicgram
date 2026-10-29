function description()
    return {
        data_source = "TGDirectMessagesSettingsDataSource",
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
                    {id = "price", kind = "disclosure", title = {key = "GroupInfo.Permissions.ChargeForMessages"},
                        value = "priceRowDetailText",
                        action = {request = "setStarCount:", on_success = {}, on_failure = {}, prompt = {
                            title = {key = "ChannelMessages.PriceSectionTitle"},
                            message = {source = "priceFooterText"},
                            button = {key = "Conversation.LinkDialogSave"},
                            keyboard = "number",
                            initial = "starCountText",
                        }}},
                    {component = "disclosure_row", id = "topics", title = {key = "DirectMessages.OpenDirectMessages"},
                        action = "openTopics", visible = "hasTopicsChat"},
                },
            },
        },
    }
end
