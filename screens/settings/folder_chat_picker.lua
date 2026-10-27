function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {source = "pickerTitle"},
        right = {title = {key = "Common.Done"}, action = "finishPicking"},
        sections = {
            {
                id = "chats",
                dynamic = "chatRows",
                status = {
                    loading = "isLoadingChats",
                    loading_text = {key = "Channel.NotificationLoading"},
                    empty_text = {key = "FoldersPicker.NoChatsToChooseFrom"},
                },
                more = {available = "hasMoreChats", action = "loadMoreChats"},
            },
        },
    }
end
