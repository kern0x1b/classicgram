function description()
    return {
        style = "grouped",
        fidelity = {separator = "system", alignment = "leading", link_highlight = "system", appear = "keep"},
        title = {key = "WebBrowser.Title"},
        sections = {
            {
                id = "links",
                footer = {key = "WebBrowser.OpenLinksInfo"},
                rows = {
                    {id = "external", kind = "switch",
                        title = {key = "WebBrowser.OpenLinksIn.Title"},
                        on = "opensLinksExternally", action = "setOpensLinksExternally:"},
                },
            },
            {
                id = "in_app",
                header = {source = "inAppHeader"},
                footer = {source = "inAppFooter"},
                dynamic = "inAppRows",
            },
            {
                id = "external_list",
                header = {source = "externalHeader"},
                dynamic = "externalRows",
            },
            {
                id = "exceptions",
                rows = {
                    {id = "add", kind = "link",
                        title = {key = "WebBrowser.Exceptions.AddException"},
                        tone = "info", action = "addException"},
                    {id = "delete_all", kind = "destructive", visible = "hasExceptions",
                        title = {key = "WebBrowser.Exceptions.DeleteAll"},
                        action = "deleteAllExceptions"},
                },
            },
        },
    }
end
