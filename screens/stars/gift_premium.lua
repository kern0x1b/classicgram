function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {key = "Premium.Gift.ContactSelection.Title"},
        right = {title = {key = "MediaPicker.Send"}, action = "send", enabled = "canSend"},
        sections = {
            {
                id = "tiers",
                header = {source = "tierHeader"},
                dynamic = "tierRows",
                status = {
                    loading = "isLoading",
                    loading_text = {key = "Channel.NotificationLoading"},
                    empty_text = {key = "Premium.GiftOptionsUnavailable"},
                },
            },
            {
                id = "message",
                visible = "hasOptions",
                header = {key = "Gift.Send.Customize.MessagePlaceholder"},
                rows = {
                    {
                        id = "message_text",
                        kind = "text",
                        value = "messageText",
                        changed = "setMessageText:",
                        placeholder = {key = "Gift.Send.Customize.MessageFieldPlaceholder"},
                        returns = "done",
                        fill = true,
                    },
                },
            },
        },
    }
end
