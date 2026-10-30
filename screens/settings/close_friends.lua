function description()
    return {
        style = "plain",
        fidelity = "settings_grouped",
        title = {key = "Story.Privacy.CategoryCloseFriends"},
        right = {title = {key = "Common.Done"}, action = "commit", enabled = "canSave"},
        sections = {
            {
                id = "friends",
                footer = {source = "captionText"},
                status = {
                    failed = "loadFailed",
                    failed_text = {key = "CloseFriends.LoadFailedFooter"},
                },
                dynamic = "friendRows",
            },
        },
    }
end
