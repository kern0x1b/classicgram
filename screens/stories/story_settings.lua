function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {key = "Stories.StorySettings"},
        sections = {
            {
                id = "reactions",
                header = {key = "Notification.Exceptions.StoriesHeader"},
                rows = {
                    {id = "reactions", kind = "disclosure", title = {key = "PeerInfo.AllowedReactions.Title"},
                        value = "reactionSourceTitle", action = "askReactionSource"},
                    {id = "exceptions", kind = "disclosure", title = {key = "Notifications.MessageNotificationsExceptions"},
                        value = "exceptionCountText", action = "openExceptions"},
                },
            },
            {
                id = "preload",
                header = {key = "Stories.PreloadStories"},
                footer = {key = "Stories.PreloadStoriesFooter"},
                rows = {
                    {id = "mobile", kind = "switch", title = {key = "NetworkUsageSettings.Cellular"}, on = "preloadOnMobile",
                        action = {request = "setPreloadOnMobile:", on_success = {}, on_failure = {"reload", "alert"},
                            alert = {key = "Toast.CouldNotChangeStoryPreload"}}},
                    {id = "wifi", kind = "switch", title = {key = "NetworkUsageSettings.Wifi"}, on = "preloadOnWifi",
                        action = {request = "setPreloadOnWifi:", on_success = {}, on_failure = {"reload", "alert"},
                            alert = {key = "Toast.CouldNotChangeStoryPreload"}}},
                },
            },
            {
                id = "audience",
                header = {key = "PrivacySettings.PrivacyTitle"},
                rows = {
                    {id = "close_friends", kind = "disclosure", title = {key = "PrivacySettings.LastSeenCloseFriends"},
                        value = "closeFriendsText", action = "editCloseFriends"},
                    {id = "excluded", kind = "disclosure", title = {key = "Story.Privacy.ExcludedPeople"},
                        value = "hiddenCountText", action = "openHiddenPosters"},
                },
            },
        },
    }
end
