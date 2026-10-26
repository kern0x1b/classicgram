function description()
    return {
        style = "plain",
        fidelity = "settings_grouped",
        title = {key = "UserInfo.GroupsInCommon"},
        sections = {
            {
                id = "chats",
                dynamic = "chatRows",
                status = {
                    loading = "isLoading",
                    loading_text = {key = "Channel.NotificationLoading"},
                    failed = "loadFailedNotice",
                    failed_text = {key = "UserInfo.GroupsInCommonLoadFailed"},
                    empty_text = {key = "UserInfo.GroupsInCommonEmpty"},
                },
            },
        },
    }
end
