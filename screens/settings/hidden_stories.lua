function description()
    return {
        style = "plain",
        fidelity = "settings_grouped",
        title = {key = "Story.Privacy.HideMyStoriesFrom"},
        sections = {
            {
                id = "posters",
                footer = {key = "HiddenStories.SwipeToUnhideFooter"},
                dynamic = "posterRows",
                remove = {setter = "unhidePosterAt:", title = {key = "ChatList.ThreadUnhideAction"}},
                status = {
                    loading = "isLoading",
                    loading_text = {key = "Channel.NotificationLoading"},
                    failed = "loadFailed",
                    failed_text = {key = "HiddenStories.LoadFailed"},
                    empty_text = {key = "HiddenStories.EmptyFooter"},
                },
            },
        },
    }
end
