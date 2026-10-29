function description()
    return {
        data_source = "TGSessionsDataSource",
        style = "grouped",
        title = {key = "Settings.Devices"},
        fidelity = "settings_grouped_lines",
        sections = {
            {
                id = "link",
                untitled_header = 14,
                footer = {key = "AuthSessions.ScanFooter"},
                rows = {
                    {id = "link", kind = "disclosure", title = {key = "AuthSessions.LinkDesktopDevice"}, action = "scanLoginCode", title_style = "bold17"},
                },
            },
            {
                id = "current",
                header = {key = "AuthSessions.CurrentSession"},
                visible = "hasCurrent",
                dynamic = "currentRows",
            },
            {
                id = "others",
                untitled_header = 14,
                header = {source = "othersTitle"},
                footer = {key = "AuthSessions.TapToSeeDetails"},
                status = {
                    loading = "isLoading",
                    loading_text = {key = "Channel.NotificationLoading"},
                    failed = "loadFailed",
                    failed_text = {key = "AuthSessions.SessionsLoadFailed"},
                    empty_text = {key = "AuthSessions.NoOtherActiveSessions"},
                },
                dynamic = "otherRows",
                remove = {setter = "terminateRowAt:", title = {key = "AuthSessions.Terminate"}},
            },
            {
                id = "terminate",
                untitled_header = 14,
                visible = "hasOthers",
                rows = {
                    {id = "terminate_all", kind = "destructive", title = {key = "AuthSessions.TerminateOtherSessions"}, action = "confirmTerminateAll"},
                },
            },
            {
                id = "ttl",
                header = {key = "AuthSessions.TerminateIfAwayTitle"},
                footer = {key = "AuthSessions.TerminateIfAwayFooter"},
                visible = "isLoaded",
                rows = {
                    {id = "ttl", kind = "disclosure", title = {key = "AuthSessions.TerminateIfAwayFor"}, value = "ttlTitle", action = "showTtlPicker", title_style = "bold17", detail_style = "regular16"},
                },
            },
        },
    }
end
