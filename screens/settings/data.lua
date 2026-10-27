function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {key = "Settings.ChatSettings"},
        sections = {
            {
                id = "main",
                footer = {key = "Settings.DataSaverFooter"},
                rows = {
                    {id = "cache", kind = "disclosure", title = {key = "ChatSettings.Cache"}, action = "openCache"},
                    {id = "data_usage", kind = "disclosure", title = {key = "DataUsage.Header"}, action = "openDataUsage"},
                    {id = "auto_download", kind = "disclosure", title = {key = "ChatSettings.AutoDownloadEnabled"}, action = "openAutoDownload"},
                    {id = "autosave", kind = "disclosure", title = {key = "Preview.SaveToCameraRoll"}, action = "openAutosave"},
                    {id = "device", kind = "disclosure", title = {key = "Settings.DeviceInformation"}, action = "openDevice"},
                    {id = "web_browser", kind = "disclosure", title = {key = "WebBrowser.Title"}, action = "openWebBrowser"},
                    {id = "data_saver", kind = "switch", title = {key = "Settings.DataSaver"},
                        on = "dataSaver", action = "setDataSaver:"},
                },
            },
            {
                id = "privacy",
                header = {key = "ChatSettings.ContactsAndLinksSection"},
                footer = {key = "ChatSettings.SyncContactsSectionFooter"},
                dynamic = "privacyRows",
            },
            {
                id = "archive",
                header = {key = "ChatList.Archive"},
                dynamic = "archiveRows",
            },
            {
                id = "clear",
                rows = {
                    {id = "clear_cache", kind = "destructive", title = {key = "Cache.ClearCache"}, action = "confirmClearDatabase"},
                },
            },
        },
    }
end
