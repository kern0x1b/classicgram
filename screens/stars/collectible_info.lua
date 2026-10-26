function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {source = "screenTitle"},
        sections = {
            {
                id = "phone",
                visible = "hasPhoneInfo",
                footer = {key = "CollectibleItemInfo.PhoneText", args = {
                    {format = "text", source = "screenTitle"},
                    {format = "text", source = "storeName"},
                    {format = "date", source = "purchaseDate", missing = {key = "Error.UnreadableData"}},
                    {format = "text", source = "cryptoText"},
                    {format = "text", source = "fiatText"},
                }},
                rows = {
                    {component = "action_row", id = "learn_phone", title = {key = "CollectibleItemInfo.ButtonOpenInfo"},
                        action = "learnMore", visible = "hasFragmentUrl"},
                },
            },
            {
                id = "username",
                visible = "hasUsernameInfo",
                footer = {key = "CollectibleItemInfo.UsernameText", args = {
                    {format = "text", source = "screenTitle"},
                    {format = "text", source = "storeName"},
                    {format = "date", source = "purchaseDate", missing = {key = "Error.UnreadableData"}},
                    {format = "text", source = "cryptoText"},
                    {format = "text", source = "fiatText"},
                }},
                rows = {
                    {component = "action_row", id = "learn_username", title = {key = "CollectibleItemInfo.ButtonOpenInfo"},
                        action = "learnMore", visible = "hasFragmentUrl"},
                },
            },
        },
    }
end
