function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {key = "Wallpaper.Title"},
        sections = {
            {
                id = "chooser",
                footer = {key = "Wallpaper.BlurSectionFooter"},
                dynamic = "chooserRows",
            },
            {
                id = "builtin",
                header = {key = "Wallpaper.BuiltInSection"},
                footer = {key = "Wallpaper.BuiltInSectionFooter"},
                dynamic = "builtinRows",
            },
            {
                id = "account",
                header = {key = "Wallpaper.FromYourAccountSection"},
                footer = {source = "accountFooter"},
                dynamic = "accountRows",
            },
            {
                id = "reset",
                footer = {key = "Wallpaper.ManageListSectionFooter"},
                rows = {
                    {id = "reset", kind = "destructive", title = {key = "Wallpaper.ResetWallpapers"},
                        action = "confirmClearBackgroundList"},
                },
            },
        },
    }
end
