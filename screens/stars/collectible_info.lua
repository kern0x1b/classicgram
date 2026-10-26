function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {source = "screenTitle"},
        sections = {
            {
                id = "info",
                footer = {source = "infoSentence"},
                rows = {
                    {component = "action_row", id = "learn_more", title = {key = "CollectibleItemInfo.ButtonOpenInfo"},
                        action = "learnMore", visible = "hasFragmentUrl"},
                },
            },
        },
    }
end
