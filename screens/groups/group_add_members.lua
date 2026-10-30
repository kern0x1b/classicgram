function description()
    return {
        style = "plain",
        fidelity = "settings_grouped",
        title = {key = "Group.Members.AddMembers"},
        right = {title = {key = "Contacts.AddContact"}, action = "addPicked", enabled = "canAdd", bold = false},
        search = {placeholder = {key = "Common.Search"}, changed = "setSearchText:"},
        sections = {
            {
                id = "users",
                footer = {source = "statusText"},
                dynamic = "userRows",
                status = {
                    loading = "isSearching",
                    loading_text = {key = "Channel.NotificationLoading"},
                },
            },
        },
    }
end
