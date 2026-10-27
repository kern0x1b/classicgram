function description()
    return {
        style = "grouped",
        title = {key = "PhoneLabel.Title"},
        fidelity = "settings_grouped",
        left = {title = {key = "Common.Cancel"}, action = "cancelTapped"},
        sections = {
            {
                id = "labels",
                dynamic = "labelRows",
            },
        },
    }
end
