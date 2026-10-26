function description()
    return {
        style = "grouped",
        fidelity = {separator = "grouped", alignment = "system", link_highlight = "system", appear = "reload"},
        title = {key = "AuthSessions.View.Device"},
        copied = {key = "Device.Copied"},
        sections = {
            {
                id = "hardware",
                header = {key = "Device.Hardware"},
                footer = {
                    key = "Device.HardwareFooter",
                },
                rows = {
                    {id = "model", kind = "value", title = {key = "Device.Model"},
                        value = "modelName", copy = true},
                    {id = "identifier", kind = "value", title = {key = "Device.Identifier"},
                        value = "machine", copy = true},
                    {id = "chip", kind = "value", title = {key = "Device.ChipAndMemory"},
                        value = "chipAndMemory", copy = true},
                    {id = "screen", kind = "value", title = {key = "Device.Screen"},
                        value = "screenText", copy = true},
                    {id = "system", kind = "value", title = {key = "AuthSessions.View.OS"},
                        value = "systemVersion", copy = true},
                    {id = "free", kind = "value", title = {key = "Device.FreeSpace"},
                        value = "freeSpaceText", copy = true},
                    {id = "tier", kind = "value", title = {key = "Device.Tier"},
                        value = "tierName", copy = true},
                },
            },
            {
                id = "features",
                header = {key = "Device.Features"},
                footer = {source = "featuresFooter"},
                dynamic = "capabilityRows",
            },
        },
    }
end
