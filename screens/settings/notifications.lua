function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {key = "Notifications.Title"},
        sections = {
            {
                id = "private",
                header = {key = "Notifications.MessageNotifications"},
                dynamic = "privateRows",
            },
            {
                id = "groups",
                header = {key = "Notifications.GroupNotifications"},
                dynamic = "groupRows",
            },
            {
                id = "channels",
                header = {key = "Notifications.ChannelNotifications"},
                dynamic = "channelRows",
            },
            {
                id = "reactions",
                header = {key = "Notifications.Reactions.Title"},
                footer = {key = "Notifications.ReactionsSectionFooter"},
                dynamic = "reactionRows",
            },
            {
                id = "stories",
                header = {key = "Notifications.StoriesTitle"},
                dynamic = "storiesRows",
            },
            {
                id = "contacts",
                header = {key = "Contacts.Title"},
                footer = {key = "Notifications.ContactsSectionFooter"},
                dynamic = "contactRows",
            },
            {
                id = "sounds",
                header = {key = "Notifications.SoundsSection"},
                footer = {key = "Notifications.SoundsSectionFooter"},
                dynamic = "soundRows",
            },
            {
                id = "badge",
                header = {key = "Notifications.Badge"},
                footer = {key = "Notifications.BadgeSectionFooter"},
                dynamic = "badgeRows",
            },
            {
                id = "in_app",
                header = {key = "Notifications.InAppNotifications"},
                footer = {key = "Notifications.InAppSectionFooter"},
                dynamic = "inAppRows",
            },
            {
                id = "reset",
                footer = {key = "Notifications.ResetSectionFooter"},
                rows = {
                    {id = "reset", kind = "destructive", title = {key = "Notifications.ResetAllNotifications"},
                        action = "confirmResetAllNotifications"},
                },
            },
        },
    }
end
