function registry()
    return {
        {class = "TGBusinessChatLinkEditViewController", kind = "custom", reason = "link name row, hint and a free text view placed by hand: a form, not a table of rows"},
        {class = "TGChatListViewController", kind = "custom", reason = "header banners, folder strip, story tray, batch panel, mute picker and swipe and compose chrome are not table rows"},
        {class = "TGInlineQueryResultStrip", kind = "custom", reason = "inline bot result strip over the composer: a view that hosts a result list, not a screen of rows"},
        {class = "TGInstantViewController", kind = "custom", reason = "instant view article: each table row is a rich text or media block laid out by the row bridge, which no schema row kind expresses"},
        {class = "TGMediaViewController", kind = "custom", reason = "media viewer: full-screen paged photo and video, not a table of rows"},
        {class = "TGMentionSuggestionStrip", kind = "custom", reason = "mention suggestion strip over the composer: a view that hosts a suggestion list, not a screen of rows"},
        {class = "TGMusicPlayerViewController", kind = "custom", reason = "player artwork, scrubber and transport above the playlist: the playlist is the only table and the chrome is not rows"},
        {class = "TGProfileViewController", kind = "custom", reason = "profile header: photo overlay, download progress and action buttons above the table are not table rows"},
        {class = "TGQuickReplyPreviewViewController", kind = "custom", reason = "hand-built preview of a quick reply's messages as chat bubbles through the chat layout host, not a table of rows"},
    }
end
