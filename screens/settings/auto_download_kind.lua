function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {source = "screenTitle"},
        sections = {
            {
                id = "enabled",
                footer = {key = "AutoDownloadSettings.OffFooter"},
                rows = {
                    {id = "enabled", kind = "switch", title = {key = "ChatSettings.AutoDownloadEnabled"},
                        on = "autoDownloadEnabled", action = "setAutoDownloadEnabled:"},
                },
            },
            {
                id = "media",
                header = {key = "AutoDownloadSettings.MediaTypes"},
                footer = {key = "AutoDownloadSettings.MediaTypesFooter"},
                dynamic = "mediaRows",
            },
            {
                id = "loading",
                header = {key = "AutoDownloadSettings.WhileLoading"},
                footer = {key = "AutoDownloadSettings.WhileLoadingFooter"},
                dynamic = "loadingRows",
            },
            {
                id = "preset",
                footer = {key = "AutoDownloadSettings.PresetFooter"},
                rows = {
                    {id = "preset", kind = "disclosure", title = {key = "Settings.UseAPreset"}, action = "choosePreset"},
                },
            },
        },
    }
end
