function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {key = "GroupInfo.PublicLink"},
        right = {title = {key = "Conversation.LinkDialogSave"}, action = "save", enabled = "canSave"},
        sections = {
            {
                id = "link",
                header = {key = "Channel.Edit.LinkItem"},
                footer = {source = "statusText"},
                footer_positive = "isAvailable",
                rows = {
                    {
                        id = "link_name",
                        kind = "text",
                        value = "linkName",
                        changed = "setLinkName:",
                        placeholder = {key = "Group.PublicLink.Placeholder"},
                        prefix = "t.me/",
                        sanitize = "username",
                        exact = true,
                        fill = true,
                        focus = true,
                        debounce = {action = "runCheck", delay = 0.4},
                    },
                },
            },
            {
                id = "remove",
                visible = "hasExistingUsername",
                rows = {
                    {id = "remove_link", kind = "destructive", title = {key = "GroupInfo.RemovePublicLink"}, action = "removePublicLink"},
                },
            },
            {
                id = "chats",
                visible = "hasPublicChats",
                header = {key = "Group.PublicLink.YourPublicLinks"},
                dynamic = "publicChatRows",
            },
        },
    }
end
