function description()
    return {
        style = "grouped",
        fidelity = {separator = "system", alignment = "leading", link_highlight = "system", appear = "keep"},
        title = {key = "WebBrowser.Title", fallback = "Web Browser"},
        sections = {
            {
                id = "links",
                footer = {key = "WebBrowser.OpenLinksInfo",
                    fallback = "Links you tap in Telegram open here, unless a website below is set to always open the other way."},
                rows = {
                    {id = "external", kind = "switch",
                        title = {key = "WebBrowser.OpenLinksIn.Title", fallback = "Open Links in External Browser"},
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
                        title = {key = "WebBrowser.Exceptions.AddException", fallback = "Add an Exception..."},
                        tone = "info", action = "addException"},
                    {id = "delete_all", kind = "destructive", visible = "hasExceptions",
                        title = {key = "WebBrowser.Exceptions.DeleteAll", fallback = "Delete All Exceptions"},
                        action = "deleteAllExceptions"},
                },
            },
        },
    }
end
