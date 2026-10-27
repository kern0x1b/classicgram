function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {key = "SocksProxySetup.Title"},
        sections = {
            {
                id = "status",
                header = {key = "SocksProxySetup.Connection"},
                rows = {
                    {id = "connection", kind = "subtitle", title = {source = "statusText"}, subtitle = {source = "statusDetail"}},
                },
            },
            {
                id = "proxies",
                header = {key = "SocksProxySetup.SavedProxies"},
                footer = {source = "proxiesFooter"},
                dynamic = "proxyRows",
            },
            {
                id = "actions",
                rows = {
                    {id = "add", kind = "action", title = {key = "SocksProxySetup.AddProxy"}, action = "addTapped"},
                    {id = "scan", kind = "action", title = {key = "SocksProxySetup.ScanProxyQRCode"}, action = "scanTapped"},
                    {id = "paste", kind = "action", title = {key = "SocksProxySetup.AddProxyFromLink"}, action = "pasteTapped", visible = "hasPasteboardLink"},
                },
            },
        },
    }
end
