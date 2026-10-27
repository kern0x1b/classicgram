function description()
    return {
        style = "grouped",
        fidelity = "settings_leading",
        title = {key = "Stats.Boosts.PrepaidGiveawaysTitle"},
        sections = {
            {
                id = "giveaways",
                footer = {key = "Stats.Boosts.PrepaidGiveawaysInfo"},
                dynamic = "giveawayRows",
            },
        },
    }
end
