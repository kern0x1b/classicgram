function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped_tall",
        title = {source = "chatTitle"},
        left = {title = {key = "Common.Cancel"}, action = "cancelPicker"},
        sections = {
            {
                id = "messages",
                dynamic = "messageRows",
                status = {
                    loading = "isLoading",
                    loading_text = {key = "Story.Areas.LoadingMessages"},
                    empty_text = {key = "Story.Areas.NoMessage"},
                },
            },
        },
    }
end
