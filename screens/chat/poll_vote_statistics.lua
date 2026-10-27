function description()
    return {
        style = "plain",
        fidelity = "media_list",
        title = {key = "PollStats.Title"},
        sections = {
            {
                id = "votes",
                status = {
                    loading = "isLoading",
                    loading_text = {key = "Channel.NotificationLoading"},
                    empty_text = {key = "Chat.NotEnoughVotesYet"},
                },
                rows = {
                    {
                        id = "votes_chart",
                        kind = "component",
                        visible = "hasChart",
                        slot = "chart",
                        height = 220,
                        points = "chartPoints",
                        leftDate = "leftDateText",
                        rightDate = "rightDateText",
                    },
                },
            },
        },
    }
end
