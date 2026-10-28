function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {key = "Notifications.AlertTones"},
        sections = {
            {
                id = "sounds",
                footer = {source = "soundsFooter"},
                dynamic = "soundRows",
                status = {
                    loading = "isLoading",
                    loading_text = {key = "Channel.NotificationLoading"},
                    failed = "loadFailedNotice",
                    failed_text = {key = "Notifications.SavedSoundsLoadFailed"},
                },
            },
        },
    }
end
