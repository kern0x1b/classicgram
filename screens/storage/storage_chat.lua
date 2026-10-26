function description()
    return {
        style = "grouped",
        title = {source = "screenTitle"},
        fidelity = "settings_leading",
        sections = {
            {
                id = "summary",
                header = {key = "Storage.CachedInThisChat"},
                rows = {
                    {id = "size", kind = "value", title = {key = "Storage.SizeOnDisk"}, value = "sizeText"},
                    {id = "files", kind = "value", title = {key = "PeerInfo.PaneFiles"}, value = "fileCountText"},
                },
            },
            {
                id = "types",
                header = {key = "Cache.ByTypeHeader"},
                visible = "hasTypeRows",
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
                            on_failure = {},
                            alert = {source = "clearResultText"},
                        },
                    },
                },
            },
        },
    }
end
