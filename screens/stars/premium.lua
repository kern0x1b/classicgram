function description()
    return {
        style = "grouped",
        fidelity = "settings_leading",
        title = {key = "Settings.Premium"},
        right = {title = {key = "WebBrowser.Reload"}, action = "reloadTapped", bold = false},
        sections = {
            {
                id = "account",
                header = {key = "Premium.SectionThisAccount"},
                footer = {source = "accountFooter"},
                dynamic = "accountRows",
            },
            {
                id = "limits",
                header = {key = "Premium.SectionLimits"},
                dynamic = "limitRows",
            },
            {
                id = "features",
                header = {key = "Premium.SectionFeatures"},
                footer = {source = "featuresFooter"},
                dynamic = "featureRows",
            },
            {
                id = "boosts",
                header = {key = "Premium.SectionBoosts"},
                footer = {source = "boostsFooter"},
                dynamic = "boostRows",
            },
            {
                id = "gift_code",
                header = {key = "Premium.SectionGiftCode"},
                footer = {key = "Premium.PremiumCannotBeBoughtHere"},
                dynamic = "giftCodeRows",
            },
        },
    }
end
