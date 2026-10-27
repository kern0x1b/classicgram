function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {source = "screenTitle"},
        sections = {
            {
                id = "library",
                dynamic = "libraryRows",
            },
            {
                id = "settings",
                dynamic = "settingsRows",
            },
        },
    }
end
