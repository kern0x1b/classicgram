function description()
    return {
        style = "grouped",
        fidelity = {separator = "system", alignment = "system", link_highlight = "system", appear = "keep"},
        title = {source = "screenTitle"},
        sections = {
            {
                id = "info",
                footer = {source = "infoSentence"},
                rows = {
                    {id = "learn_more", kind = "action",
                        title = {key = "CollectibleItemInfo.ButtonOpenInfo", fallback = "Learn More"},
                        action = "learnMore", visible = "hasFragmentUrl"},
                },
            },
        },
    }
end
