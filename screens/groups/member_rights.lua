function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {source = "screenTitle"},
        right = {title = {key = "Common.Done"}, action = "save", enabled = "isSaveEnabled", visible = "showsDone"},
        sections = {
            {
                id = "rank",
                header = {key = "Group.EditAdmin.RankTitle"},
                footer = {source = "rankFooter"},
                visible = "showsRankSection",
                rows = {
                    {
                        id = "rank",
                        kind = "text",
                        value = "customTitle",
                        changed = "setCustomTitle:",
                        placeholder = {key = "Stickers.SuggestNone"},
                        limit = 16,
                        disabled = "isReadOnly",
                        fill = true,
                        exact = true,
                    },
                },
            },
            {
                id = "rights",
                header = {source = "rightsHeader"},
                footer = {source = "rightsFooter"},
                dynamic = "rightRows",
                status = {
                    loading = "isLoading",
                    loading_text = {key = "Channel.NotificationLoading"},
                    failed = "showsFailure",
                    failed_text = {key = "Login.UnknownError"},
                },
            },
            {
                id = "duration",
                header = {key = "GroupPermission.Duration"},
                footer = {source = "durationFooter"},
                visible = "showsDurationSection",
                rows = {
                    {
                        id = "duration",
                        kind = "disclosure",
                        title = {key = "GroupPermission.Duration"},
                        value = "durationText",
                        action = "chooseDuration",
                    },
                },
            },
            {
                id = "transfer",
                footer = {source = "transferFooter"},
                visible = "showsTransferSection",
                rows = {
                    {
                        id = "transfer",
                        kind = "destructive",
                        title = {key = "Group.EditAdmin.TransferOwnership"},
                        action = "transferOwnership",
                    },
                },
            },
        },
    }
end
