function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {key = "DataUsage.Header"},
        sections = {
            {
                id = "total",
                header = {key = "Stats.Total"},
                dynamic = "totalRows",
            },
            {
                id = "media",
                header = {key = "StorageManagement.TabMedia"},
                dynamic = "mediaRows",
                status = {
                    loading = "isMediaLoading",
                    loading_text = {key = "Channel.NotificationLoading"},
                },
            },
            {
                id = "calls",
                header = {key = "Calls.TabTitle"},
                footer = {key = "DataUsage.CallsSectionFooter"},
                dynamic = "callRows",
            },
            {
                id = "reset",
                footer = {source = "resetFooter"},
                rows = {
                    {id = "reset", kind = "destructive", title = {key = "NetworkUsageSettings.ResetStats"},
                        action = "confirmResetUsage"},
                },
            },
        },
    }
end
