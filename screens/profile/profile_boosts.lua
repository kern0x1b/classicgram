function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {key = "Stats.Boosts"},
        sections = {
            {
                id = "summary",
                footer = {source = "summaryFooter"},
                dynamic = "summaryRows",
            },
            {
                id = "actions",
                visible = "hasStatus",
                dynamic = "actionRows",
            },
            {
                id = "boosters",
                header = {key = "ChannelBoost.BoostedBySectionHeader"},
                visible = "hasBoosters",
                dynamic = "boosterRows",
                more = {available = "canLoadMoreBoosters", action = "loadMoreBoosters"},
            },
            {
                id = "features",
                header = {key = "ChannelBoost.LevelUnlocksSectionHeader"},
                visible = "hasFeatureRows",
                dynamic = "featureRows",
            },
        },
    }
end
