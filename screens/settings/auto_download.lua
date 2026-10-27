function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {key = "ChatSettings.AutoDownloadEnabled"},
        sections = {
            {
                id = "networks",
                header = {key = "AutoDownloadSettings.DownloadAutomaticallyOn"},
                footer = {key = "AutoDownloadSettings.NetworkStateFooter"},
                dynamic = "networkRows",
            },
            {
                id = "calls",
                header = {key = "Calls.TabTitle"},
                footer = {key = "AutoDownloadSettings.CallsNetworkFooter"},
                rows = {
                    {id = "less_data", kind = "switch", title = {key = "ChatSettings.UseLessDataForCalls"},
                        on = "useLessDataForCalls", action = "setUseLessDataForCalls:"},
                },
            },
        },
    }
end
