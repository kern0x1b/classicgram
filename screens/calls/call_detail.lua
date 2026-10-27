function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {source = "peerName"},
        sections = {
            {
                id = "person",
                rows = {
                    {
                        id = "peer",
                        kind = "avatar",
                        title = {source = "peerName"},
                        subtitle = {source = "kindText"},
                        avatar = {source = "userId"},
                        disclosure = true,
                        action = "openProfile",
                    },
                },
            },
            {
                id = "calls",
                header = {source = "callsHeader"},
                dynamic = "callRows",
            },
            {
                id = "actions",
                rows = {
                    {id = "call", kind = "action", title = {key = "Conversation.Call"}, action = "confirmCall"},
                    {id = "message", kind = "action", title = {key = "UserInfo.SendMessage"}, action = "openConversation"},
                    {id = "info", kind = "action", title = {key = "ContactInfo.Title"}, action = "openProfile"},
                },
            },
        },
    }
end
