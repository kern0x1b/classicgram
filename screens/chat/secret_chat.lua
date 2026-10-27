function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {source = "screenTitle"},
        sections = {
            {
                id = "state",
                header = {source = "stateHeader"},
                footer = {source = "stateFooter"},
                dynamic = "stateRows",
            },
            {
                id = "autodelete",
                header = {source = "autodeleteHeader"},
                footer = {source = "autodeleteFooter"},
                dynamic = "autodeleteRows",
            },
            {
                id = "terminate",
                untitled_header = 14,
                dynamic = "terminateRows",
            },
            {
                id = "key",
                untitled_header = 14,
                dynamic = "keyRows",
            },
        },
    }
end
