function description()
    return {
        style = "grouped",
        title = {source = "screenTitle"},
        fidelity = "settings_leading",
        sections = {
            {
                id = "summary",
                header = {key = "Storage.CachedInThisChat"},
                status = {failed = "loadFailed", failed_text = {key = "Stats.LoadFailed"}},
                rows = {
                    {id = "size", kind = "value", title = {key = "Storage.SizeOnDisk"}, value = "sizeText", visible = "showsStatistics"},
                    {id = "files", kind = "value", title = {key = "PeerInfo.PaneFiles"}, value = "fileCountText", visible = "showsStatistics"},
                    {id = "retry", kind = "action", title = {key = "Common.Retry"}, visible = "loadFailed", action = "retry"},
                },
            },
            {
                id = "types",
                header = {key = "Cache.ByTypeHeader"},
                status = {
                    loading = "isLoading",
                    loading_text = {key = "Channel.NotificationLoading"},
                    failed = "loadFailed",
                    failed_text = {key = "Stats.LoadFailed"},
                    empty_text = {key = "Storage.NoCachedMedia"},
                },
                dynamic = "typeRows",
            },
            {
                id = "clear",
                untitled_header = 14,
                rows = {
                    {
                        id = "clear",
                        kind = "destructive",
                        title = {key = "Conversation.ClearCache"},
                        enabled = "canClear",
                        action = {
                            request = "clearCache",
                            confirm = {
                                message = {key = "ClearCache.Description"},
                                button = {key = "Conversation.ClearCache"},
                            },
                            on_success = {"reload", "alert"},
                            on_failure = {"reload", "alert"},
                            alert = {source = "clearResultText"},
                        },
                    },
                },
            },
        },
    }
end
