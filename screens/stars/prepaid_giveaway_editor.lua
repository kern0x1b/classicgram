function description()
    return {
        style = "grouped",
        fidelity = "settings_leading",
        title = {key = "BoostGift.StartGiveaway"},
        right = {title = {key = "BoostGift.StartConfirmation.Start"}, action = "launchTapped"},
        sections = {
            {
                id = "prize",
                header = {key = "Stars.Transaction.Giveaway.Prize"},
                dynamic = "prizeRows",
            },
            {
                id = "date",
                header = {key = "Chat.Giveaway.Message.DateTitle"},
                dynamic = "dateRows",
            },
            {
                id = "new_members",
                footer = {key = "BoostGift.Group.LimitMembersInfo"},
                dynamic = "newMemberRows",
            },
            {
                id = "winners",
                footer = {key = "BoostGift.WinnersInfo"},
                dynamic = "winnerRows",
            },
        },
    }
end
