function description()
    return {
        style = "grouped",
        fidelity = "settings_leading",
        title = {key = "GroupInfo.InviteLinks"},
        right = {title = {key = "ChatList.ContextMenuBadgeNew"}, visible = "canManage", action = "createTapped", bold = false},
        sections = {
            {
                id = "primary",
                header = {key = "InviteLink.InviteLink"},
                footer = {source = "primaryFooter"},
                dynamic = "primaryRows",
            },
            {
                id = "requests",
                visible = "hasRequests",
                header = {source = "requestsHeader"},
                footer = {source = "requestsFooter"},
                dynamic = "requestRows",
            },
            {
                id = "links",
                visible = "hasLinks",
                header = {key = "InviteLink.AdditionalLinks"},
                footer = {source = "linksFooter"},
                dynamic = "linkRows",
            },
            {
                id = "revoked",
                visible = "hasRevokedLinks",
                header = {key = "InviteLink.RevokedLinks"},
                footer = {key = "InviteLink.RevokedFooter"},
                dynamic = "revokedRows",
            },
        },
    }
end
