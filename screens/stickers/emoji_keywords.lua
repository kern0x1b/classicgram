function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {source = "screenTitle"},
        search = {
            placeholder = {key = "EmojiSearch.SearchEmojiPlaceholder"},
            changed = "searchChanged:",
            visible = "searchVisible",
        },
        sections = {
            {
                id = "categories",
                visible = "showsCategories",
                footer = {source = "categoriesFooter"},
                dynamic = "categoryRows",
                status = {
                    loading = "isLoading",
                    loading_text = {key = "Channel.NotificationLoading"},
                },
            },
            {
                id = "emojis",
                visible = "showsEmojis",
                footer = {source = "emojisFooter"},
                dynamic = "emojiRows",
            },
            {
                id = "exact",
                visible = "isSearching",
                header = {source = "exactHeader"},
                dynamic = "exactRows",
            },
            {
                id = "suggestions",
                visible = "isSearching",
                header = {source = "suggestionsHeader"},
                footer = {source = "suggestionsFooter"},
                dynamic = "suggestionRows",
                status = {
                    loading = "searchPending",
                    loading_text = {key = "Channel.NotificationLoading"},
                },
            },
        },
    }
end
