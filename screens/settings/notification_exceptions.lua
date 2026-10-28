function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {source = "screenTitle"},
        sections = {
            {
                id = "exceptions",
                footer = {source = "exceptionsFooter"},
                dynamic = "exceptionRows",
                remove = {setter = "removeExceptionAt:", title = {key = "Common.Delete"}},
                status = {
                    loading = "isLoading",
                    loading_text = {key = "Channel.NotificationLoading"},
                    failed = "loadFailedNotice",
                    failed_text = {key = "Notifications.ExceptionsLoadFailed"},
                    empty_text = {key = "Notifications.ExceptionsNone"},
                },
            },
        },
    }
end
