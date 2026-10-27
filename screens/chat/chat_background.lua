function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {key = "Wallpaper.Title"},
        sections = {
            {
                id = "custom",
                footer = {key = "Chat.WallpaperChatOnlyFooter"},
                rows = {
                    {id = "set_custom", kind = "action", title = {key = "Wallpaper.SetCustomBackground"}, action = "setCustomBackground"},
                    {id = "reset", kind = "action", title = {key = "Business.Intro.ResetToDefault"}, action = "resetBackground"},
                    {id = "blur", kind = "switch", title = {key = "Story.Editor.Blur.Title"}, on = "blurred", action = "setBlurred:"},
                },
            },
            {
                id = "backgrounds",
                dynamic = "backgroundRows",
                status = {
                    loading = "backgroundsPending",
                    loading_text = {key = "Channel.NotificationLoading"},
                    failed = "backgroundsFailed",
                    failed_text = {key = "Wallpaper.ListLoadFailed"},
                    empty_text = {key = "Wallpaper.ListEmpty"},
                },
            },
        },
    }
end
