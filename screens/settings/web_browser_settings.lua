function description()
    return {
        data_source = "TGWebBrowserSettingsDataSource",
        style = "grouped",
        fidelity = "settings_leading",
        title = {key = "WebBrowser.Title"},
        sections = {
            {component = "rows_section", id = "links", footer = {key = "WebBrowser.OpenLinksInfo"}, rows = {
                {component = "switch_row", id = "external", title = {key = "WebBrowser.OpenLinksIn.Title"},
                    on = "opensLinksExternally", action = {request = "setOpensLinksExternally:", on_success = {},
                        on_failure = {"reload", "alert"}, alert = {key = "Privacy.TheSettingCouldNotBeChanged"}}},
            }},
            {component = "dynamic_section", id = "in_app", header = {source = "inAppHeader"},
                footer = {source = "inAppFooter"}, dynamic = "inAppRows"},
            {
                id = "external_list",
                header = {source = "externalHeader"},
                dynamic = "externalRows",
            },
            {
                id = "exceptions",
                rows = {
                    {component = "link_row", id = "add", title = {key = "WebBrowser.Exceptions.AddException"},
                        tone = "info", action = "addException"},
                    {component = "destructive_row", id = "delete_all", title = {key = "WebBrowser.Exceptions.DeleteAll"},
                        action = "deleteAllExceptions", visible = "hasExceptions"},
                },
            },
        },
    }
end
