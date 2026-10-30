function description()
    return {
        style = "plain",
        fidelity = "settings_grouped",
        title = {key = "Settings.BlockedUsers"},
        right = {title = {key = "Common.Add"}, action = "addSender", bold = false},
        sections = {
            {
                id = "senders",
                footer = {key = "BlockedUsers.SwipeToUnblockFooter"},
                dynamic = "senderRows",
                remove = {setter = "unblockSenderAt:", title = {key = "BlockedUsers.Unblock"}},
                more = {available = "canLoadMore", action = "loadMoreSenders"},
                status = {
                    loading = "isLoading",
                    loading_text = {key = "Channel.NotificationLoading"},
                    failed = "loadFailedNotice",
                    failed_text = {key = "BlockedUsers.LoadFailed"},
                    empty_text = {key = "BlockedUsers.EmptyFooter"},
                },
            },
        },
    }
end
