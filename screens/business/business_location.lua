function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped_reload",
        title = {key = "Business.Location"},
        right = {title = {key = "Common.Save"}, action = "save", enabled = "canSave"},
        sections = {
            {
                id = "address",
                footer = {key = "BusinessLocationSetup.Text"},
                rows = {
                    {
                        id = "address_text",
                        kind = "text",
                        value = "addressText",
                        changed = "setAddressText:",
                        placeholder = {key = "BusinessLocationSetup.AddressPlaceholder"},
                        limit = 96,
                        returns = "done",
                        fill = true,
                    },
                },
            },
            {
                id = "point",
                rows = {
                    {
                        id = "point_switch",
                        kind = "switch",
                        title = {key = "BusinessLocationSetup.SetLocationOnMap"},
                        on = "hasPoint",
                        action = "setPointOn:",
                    },
                    {
                        id = "point_map",
                        kind = "component",
                        visible = "hasPoint",
                        slot = "location_map",
                        height = 160,
                        latitude = "latitude",
                        longitude = "longitude",
                        action = "openPicker",
                    },
                },
            },
            {
                id = "delete",
                visible = "hasDeleteRow",
                rows = {
                    {id = "delete_location", kind = "destructive", title = {key = "BusinessLocationSetup.DeleteLocation"}, action = "deleteLocation"},
                },
            },
        },
    }
end
