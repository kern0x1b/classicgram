function description()
    return {
        style = "plain",
        fidelity = "settings_grouped",
        title = {key = "PeerInfo.PaneRecommendedBots"},
        sections = {
            {
                id = "bots",
                header = {source = "countText"},
                dynamic = "botRows",
                status = {
                    loading = "isLoading",
                    loading_text = {key = "Chat.SimilarBotsLoading"},
                    failed = "loadFailed",
                    failed_text = {key = "Chat.SimilarBotsLoadFailed"},
                    empty_text = {key = "Chat.NoSimilarBotsWereFound"},
                },
            },
        },
    }
end
