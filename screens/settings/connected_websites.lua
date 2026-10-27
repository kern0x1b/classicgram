function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {key = "AuthSessions.LoggedInWithTelegram"},
        sections = {
            {
                id = "websites",
                header = {source = "headerText"},
                footer = {source = "footerText"},
                dynamic = "siteRows",
            },
            {
                id = "disconnect",
                visible = "hasWebsites",
                rows = {
                    {
                        id = "disconnect_all",
                        kind = "destructive",
                        title = {key = "AuthSessions.LogOutApplications"},
                        action = {
                            request = "disconnectAll",
                            confirm = {
                                title = {key = "AuthSessions.LogOutApplicationsConfirmTitle"},
                                message = {key = "AuthSessions.LogOutApplicationsConfirmText"},
                                button = {key = "AuthSessions.LogOutApplications"},
                            },
                            on_success = {},
                            on_failure = {"alert"},
                            alert = {key = "AuthSessions.AllWebsitesDisconnectFailed"},
                        },
                    },
                },
            },
        },
    }
end
