function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {key = "Business.Intro.Title"},
        right = {title = {key = "Common.Save"}, action = "save", enabled = "canSave"},
        sections = {
            {
                id = "intro_title",
                header = {key = "Business.Intro.IntroTitlePlaceholder"},
                rows = {
                    {
                        id = "title_text",
                        kind = "text",
                        value = "titleText",
                        changed = "setTitleText:",
                        placeholder = {key = "Business.Intro.IntroTitlePlaceholder"},
                        limit = 32,
                        returns = "next",
                        fill = true,
                    },
                },
            },
            {
                id = "intro_message",
                header = {key = "Conversation.InputTextPlaceholder"},
                footer = {key = "Business.IntroInfo"},
                rows = {
                    {
                        id = "message_text",
                        kind = "text",
                        value = "messageText",
                        changed = "setMessageText:",
                        placeholder = {key = "Business.Intro.IntroTextPlaceholder"},
                        limit = 70,
                        fill = true,
                    },
                },
            },
            {
                id = "sticker",
                rows = {
                    {id = "sticker", kind = "disclosure", title = {key = "Message.Sticker"}, value = "stickerText", action = "pickSticker"},
                },
            },
            {
                id = "remove_sticker_section",
                visible = "hasSticker",
                rows = {
                    {id = "remove_sticker", kind = "destructive", title = {key = "Business.Intro.RemoveSticker"}, action = "removeSticker"},
                },
            },
        },
    }
end
