function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {source = "screenTitle"},
        sections = {
            {
                id = "accent",
                header = {key = "Misc.NameColourSectionTitle"},
                dynamic = "accentRows",
            },
            {
                id = "profile",
                header = {key = "Misc.ProfileColourSectionTitle"},
                footer = {source = "profileFooter"},
                dynamic = "profileRows",
            },
        },
    }
end
