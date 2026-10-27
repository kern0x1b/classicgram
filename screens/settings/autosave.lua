function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {key = "Preview.SaveToCameraRoll"},
        sections = {
            {
                id = "private",
                header = {key = "ChatSettings.PrivateChats"},
                dynamic = "privateRows",
            },
            {
                id = "groups",
                header = {key = "ChatSettings.Groups"},
                dynamic = "groupRows",
            },
            {
                id = "channels",
                header = {key = "AutoDownloadSettings.Channels"},
                dynamic = "channelRows",
            },
            {
                id = "exceptions",
                header = {key = "Notifications.ExceptionsTitle"},
                footer = {key = "Autosave.ExceptionsSectionFooter"},
                dynamic = "exceptionRows",
            },
            {
                id = "clear",
                footer = {key = "Autosave.CameraRollSectionFooter"},
                rows = {
                    {id = "clear", kind = "destructive", title = {key = "Autosave.DeleteAllExceptions"},
                        action = "confirmClearAutosaveExceptions"},
                },
            },
        },
    }
end
