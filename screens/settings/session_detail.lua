function description()
    return {
        style = "grouped",
        typed = {session = "TDSession"},
        title = {key = "AuthSessions.SessionDetailTitle"},
        fidelity = "settings_grouped",
        sections = {
            {
                id = "info",
                untitled_header = 14,
                dynamic = "infoRows",
            },
            {
                id = "accept",
                header = {key = "AuthSessions.View.AcceptTitle"},
                footer = {key = "AuthSessions.AcceptsFooter"},
                visible = "isOtherDevice",
                rows = {
                    {id = "calls", kind = "switch", title = {key = "AuthSessions.View.AcceptIncomingCalls"}, on = "session.canAcceptCalls", action = "setAcceptsCalls:", title_style = "bold17"},
                    {id = "secrets", kind = "switch", title = {key = "AuthSessions.View.AcceptSecretChats"}, on = "session.canAcceptSecretChats", action = "setAcceptsSecrets:", title_style = "bold17"},
                },
            },
            {
                id = "actions",
                untitled_header = 14,
                visible = "isOtherDevice",
                footer = {source = "unconfirmedFooter"},
                rows = {
                    {id = "confirm", kind = "action", title = {key = "ChatList.SessionReview.PanelConfirm"}, action = "confirmSession", visible = "session.isUnconfirmed"},
                    {id = "terminate", kind = "destructive", title = {key = "AuthSessions.TerminateSession"}, action = "confirmTerminate"},
                },
            },
        },
    }
end
