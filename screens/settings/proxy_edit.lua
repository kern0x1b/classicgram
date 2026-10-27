function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {source = "screenTitle"},
        right_items = {
            {title = {key = "Common.Done"}, action = "save", enabled = "canSave", bold = true},
        },
        sections = {
            {
                id = "type",
                header = {key = "SocksProxySetup.ProxyType"},
                dynamic = "typeRows",
            },
            {
                id = "fields",
                header = {key = "SocksProxySetup.Connection"},
                footer = {source = "fieldsFooter"},
                dynamic = "fieldRows",
            },
            {
                id = "paste",
                visible = "showsPasteRow",
                footer = {key = "SocksProxySetup.PasteLinkFooter"},
                rows = {
                    {id = "paste", kind = "action", title = {key = "SocksProxySetup.PasteFromClipboard"}, action = "pasteLink"},
                },
            },
        },
    }
end
