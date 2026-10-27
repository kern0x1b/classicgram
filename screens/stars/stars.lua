function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {source = "screenTitle"},
        right = {title = {source = "reloadTitle"}, action = "reloadTapped", bold = false},
        sections = {
            {
                id = "balance",
                footer = {source = "balanceFooter"},
                dynamic = "balanceRows",
            },
            {
                id = "transactions",
                header = {source = "transactionsHeader"},
                footer = {source = "transactionsFooter"},
                dynamic = "transactionRows",
            },
            {
                id = "subscriptions",
                header = {source = "subscriptionsHeader"},
                footer = {source = "subscriptionsFooter"},
                dynamic = "subscriptionRows",
            },
            {
                id = "gifts",
                header = {source = "giftsHeader"},
                footer = {source = "giftsFooter"},
                dynamic = "giftRows",
            },
            {
                id = "gift_tools",
                header = {source = "giftToolsHeader"},
                footer = {source = "giftToolsFooter"},
                dynamic = "giftToolRows",
            },
            {
                id = "more",
                header = {source = "moreHeader"},
                footer = {source = "moreFooter"},
                dynamic = "moreRows",
            },
        },
    }
end
