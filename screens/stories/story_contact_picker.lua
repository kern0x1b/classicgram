function description()
    return {
        style = "plain",
        fidelity = "settings_grouped",
        title = {source = "pickerTitle"},
        left = {title = {key = "Common.Cancel"}, action = "cancelPicker"},
        right = {title = {key = "Common.Done"}, action = "donePicker"},
        sections = {
            {
                id = "contacts",
                dynamic = "contactRows",
            },
        },
    }
end
