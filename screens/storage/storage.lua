function description()
    return {
        data_source = "TGStorageDataSource",
        style = "grouped",
        title = {key = "Cache.Title"},
        fidelity = "settings_leading",
        sections = {
            {
                id = "summary",
                header = {key = "Cache.Title"},
                header_slot = {slot = "disk_usage", height = 18, total = "diskTotal", free = "diskFree", telegramBytes = "diskTelegramBytes"},
                status = {failed = "statisticsFailed", failed_text = {key = "Stats.LoadFailed"}},
                rows = {
                    {id = "size", kind = "value", title = {key = "Storage.SizeOnDisk"}, value = "sizeText", busy = "isBusy", visible = "showsStatistics"},
                    {id = "files", kind = "value", title = {key = "PeerInfo.PaneFiles"}, value = "filesText", busy = "isBusy", visible = "showsStatistics"},
                    {id = "total", kind = "value", title = {key = "Checkout.TotalAmount"}, value = "totalText", visible = "hasOverview"},
                    {id = "free", kind = "value", title = {key = "ClearCache.StorageFree"}, value = "freeText"},
                    {id = "retry", kind = "action", title = {key = "Common.Retry"}, visible = "showsRetry", action = "retryPressed"},
                },
            },
            {
                id = "types",
                header = {key = "Cache.ByTypeHeader"},
                status = {failed = "detailFailed", failed_text = {key = "Stats.LoadFailed"}},
                dynamic = "typeRows",
            },
            {
                id = "chats",
                header = {key = "Cache.ByChatHeader"},
                visible = "showsChatSection",
                status = {failed = "detailFailed", failed_text = {key = "Stats.LoadFailed"}},
                dynamic = "chatRows",
            },
            {
                id = "policy",
                header = {key = "Cache.LimitsHeader"},
                rows = {
                    {id = "keep_media", kind = "value", title = {key = "Cache.KeepMedia"}, value = "keepMediaText", action = "keepMediaPressed", enabled = "policyEnabled"},
                    {id = "max_cache", kind = "value", title = {key = "Cache.MaximumCacheSize"}, value = "maxCacheText", action = "maxCachePressed", enabled = "policyEnabled"},
                },
            },
            {
                id = "downloads",
                header = {key = "Cache.DownloadsHeader"},
                rows = {
                    {id = "downloads", kind = "disclosure", title = {key = "DownloadList.ClearAlertTitle"}, value = "downloadsDetailText", action = "openDownloads"},
                },
            },
            {
                id = "clear",
                header = {key = "Cache.ClearNone"},
                dynamic = "clearRows",
            },
            {
                id = "everything",
                untitled_header = 14,
                footer = {key = "Cache.ClearedMediaFooter"},
                rows = {
                    {id = "clear_all", kind = "destructive", title = {key = "StorageManagement.ClearAll"}, enabled = "canClear", action = "clearEverythingPressed"},
                },
            },
        },
    }
end
