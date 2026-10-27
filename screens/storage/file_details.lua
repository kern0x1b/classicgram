function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {source = "fileTitle"},
        right = {busy = "busy"},
        sections = {
            {
                id = "info",
                header = {key = "Attachment.File"},
                dynamic = "infoTableRows",
            },
            {
                id = "actions",
                dynamic = "actionRows",
            },
        },
    }
end
