function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {key = "Preview.SaveToCameraRoll"},
        sections = {
            {
                id = "private",
                header = {key = "ChatSettings.PrivateChats"},
                status = {
                    loading = "isLoading",
                    loading_text = {key = "Channel.NotificationLoading"},
                    failed = "autosaveFailed",
                    failed_text = {key = "Stats.LoadFailed"},
                },
                dynamic = "privateRows",
            },
            {
                id = "groups",
                header = {key = "ChatSettings.Groups"},
                status = {
                    loading = "isLoading",
                    loading_text = {key = "Channel.NotificationLoading"},
                    failed = "autosaveFailed",
                    failed_text = {key = "Stats.LoadFailed"},
                },
                dynamic = "groupRows",
            },
            {
                id = "channels",
                header = {key = "AutoDownloadSettings.Channels"},
                status = {
                    loading = "isLoading",
                    loading_text = {key = "Channel.NotificationLoading"},
                    failed = "autosaveFailed",
                    failed_text = {key = "Stats.LoadFailed"},
                },
                dynamic = "channelRows",
            },
            {
                id = "retry",
                untitled_header = 14,
                visible = "autosaveFailed",
                rows = {
                    {id = "retry", kind = "action", title = {key = "Common.Retry"}, action = "retryPressed"},
                },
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
