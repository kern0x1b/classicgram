function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {key = "DataUsage.Header"},
        sections = {
            {
                id = "total",
                header = {key = "Stats.Total"},
                status = {
                    loading = "isUsageLoading",
                    loading_text = {key = "Channel.NotificationLoading"},
                    failed = "loadFailed",
                    failed_text = {key = "Stats.LoadFailed"},
                },
                dynamic = "totalRows",
            },
            {
                id = "retry",
                untitled_header = 14,
                visible = "loadFailed",
                rows = {
                    {id = "retry", kind = "action", title = {key = "Common.Retry"}, action = "retryPressed"},
                },
            },
            {
                id = "media",
                header = {key = "StorageManagement.TabMedia"},
                visible = "hasUsage",
                dynamic = "mediaRows",
            },
            {
                id = "calls",
                header = {key = "Calls.TabTitle"},
                footer = {key = "DataUsage.CallsSectionFooter"},
                visible = "hasUsage",
                dynamic = "callRows",
            },
            {
                id = "reset",
                footer = {source = "resetFooter"},
                visible = "hasUsage",
                rows = {
                    {
                        id = "reset",
                        kind = "destructive",
                        title = {key = "NetworkUsageSettings.ResetStats"},
                        action = {
                            request = "resetUsage",
                            confirm = {
                                title = {key = "NetworkUsageSettings.ResetStats"},
                                message = {key = "NetworkUsageSettings.ResetStatsConfirmation"},
                                button = {key = "Notifications.Reset"},
                            },
                            on_success = {"reload"},
                            on_failure = {"alert"},
                            alert = {source = "resetResultText"},
                        },
                    },
                },
            },
        },
    }
end
