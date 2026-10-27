function description()
    return {
        style = "plain",
        fidelity = "settings_grouped",
        title = {key = "DialogList.SearchSectionPublicPosts"},
        search = {
            placeholder = {key = "HashtagSearch.SearchPlaceholder"},
            changed = "queryChanged:",
            submitted = "runSearch",
            status = "statusText",
        },
        bottom_button = {title = "paidSearchTitle", action = "paidSearchPressed", visible = "showsPaidSearch"},
        sections = {
            {
                id = "posts",
                dynamic = "postRows",
                more = {available = "canLoadMore", action = "loadMorePosts"},
                status = {loading = "isLoading", loading_text = {key = "Channel.NotificationLoading"}},
            },
        },
    }
end
