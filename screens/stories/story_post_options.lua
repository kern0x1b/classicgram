function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {key = "Notification.LockScreenStoryPlaceholder"},
        left = {title = {key = "Common.Cancel"}, action = "cancelPressed"},
        right = {title = {key = "Stars.Transaction.Reaction.Post"}, action = "postPressed", bold = false},
        sections = {
            {
                id = "caption",
                header_slot = {slot = "story_preview", height = 148, preview = "previewImage"},
                rows = {
                    {id = "caption", kind = "text", value = "caption", changed = "setCaption:", placeholder = {key = "MediaPicker.AddCaption"}},
                },
            },
            {
                id = "chat",
                visible = "showsChat",
                rows = {
                    {id = "chat", kind = "value", title = {key = "Story.Privacy.PostStoryAs"}, value = "chatTitle",
                        disclosure = true, action = "changeChat"},
                },
            },
            {
                id = "privacy",
                visible = "showsPrivacy",
                rows = {
                    {id = "privacy", kind = "value", title = {key = "Story.Context.Privacy"}, value = "privacyDetail",
                        disclosure = true, action = "changePrivacy"},
                    {id = "privacy_except", kind = "value", title = {key = "Story.Privacy.HideFrom"}, value = "privacyExceptDetail",
                        disclosure = true, visible = "showsPrivacyExceptions", action = "changePrivacyExceptions"},
                },
            },
            {
                id = "period",
                footer = {source = "periodFooter"},
                rows = {
                    {id = "period", kind = "value", title = {key = "Stories.ExpiresIn"}, value = "periodDetail",
                        disclosure = true, action = "changePeriod"},
                },
            },
            {
                id = "areas",
                footer = {source = "areasFooter"},
                rows = {
                    {id = "areas", kind = "value", title = {key = "Story.Areas.Title"}, value = "areasDetail",
                        disclosure = true, action = "editAreas"},
                },
            },
            {
                id = "page",
                footer = {source = "pageFooter"},
                rows = {
                    {id = "page", kind = "switch", title = {key = "Story.Privacy.KeepOnMyPage"}, on = "toProfile", action = "setToProfile:"},
                },
            },
        },
    }
end
