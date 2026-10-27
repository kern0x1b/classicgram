function registry()
    return {
        {class = "TGChatListViewController", kind = "custom", reason = "header banners, folder strip, story tray, batch panel, mute picker and swipe and compose chrome are not table rows"},
        {class = "TGGroupCallViewController", kind = "custom", reason = "call UI: live participant tiles and call controls, not a table of rows"},
        {class = "TGInstantViewController", kind = "custom", reason = "instant view article: rich text and media blocks laid out to read, not a table of rows"},
        {class = "TGMediaViewController", kind = "custom", reason = "media viewer: full-screen paged photo and video, not a table of rows"},
        {class = "TGProfileViewController", kind = "custom", reason = "profile header: photo overlay, download progress and action buttons above the table are not table rows"},
        {class = "TGStarsViewController", kind = "pending"},
    }
end
