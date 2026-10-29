function description()
    return {
        data_source = "TGNewContactDataSource",
        style = "grouped",
        title = {source = "screenTitle"},
        fidelity = "settings_grouped",
        left = {title = {key = "Common.Cancel"}, action = "cancelTapped"},
        right = {title = {key = "Common.Done"}, action = "doneTapped", enabled = "canSave"},
        sections = {
            {
                id = "phones",
                untitled_header = 10,
                untitled_footer = 0,
                footer = {source = "phoneStatus"},
                dynamic = "phoneRows",
            },
            {
                id = "options",
                untitled_header = 10,
                visible = "hasOptions",
                dynamic = "optionRows",
            },
            {
                id = "qr",
                untitled_header = 10,
                visible = "showsQRSection",
                rows = {
                    {id = "qr", kind = "action", title = {key = "AddContact.AddQR"}, action = "qrTapped"},
                },
            },
        },
    }
end
