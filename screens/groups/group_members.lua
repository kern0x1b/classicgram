function description()
    return {
        data_source = "TGGroupMembersDataSource",
        style = "plain",
        fidelity = "settings_grouped",
        title = {source = "screenTitle"},
        right = {title = {key = "Media.LimitedAccessManage"}, action = "manageTapped", visible = "hasManageActions", bold = false},
        search = {placeholder = {key = "Common.Search"}, changed = "searchChanged:"},
        segmented = {items = "modeTitles", selected = "mode", select = "selectMode:", placement = "bar", background = "plate", inset = 8, touch = "down", style = "buttonGroup"},
        sections = {
            {
                id = "members",
                header = {source = "sectionCaption"},
                status = {
                    loading = "isLoading",
                    loading_text = {key = "Channel.NotificationLoading"},
                    failed = "loadFailed",
                    failed_text = {key = "Group.Members.LoadFailed"},
                },
                more = {available = "hasMoreMembers", action = "loadMoreMembers"},
                dynamic = "memberRows",
            },
        },
    }
end
