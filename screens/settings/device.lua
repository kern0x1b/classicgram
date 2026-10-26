function description()
    return {
        style = "grouped",
        fidelity = "device_info",
        title = {key = "AuthSessions.View.Device"},
        copied = {key = "Device.Copied"},
        sections = {
            {
                id = "hardware",
                header = {key = "Device.Hardware"},
                footer = {key = "Device.HardwareFooter"},
                rows = {
                    {component = "value_row", id = "model", title = {key = "Device.Model"}, value = "modelName", copy = true},
                    {component = "value_row", id = "identifier", title = {key = "Device.Identifier"}, value = "machine", copy = true},
                    {component = "value_row", id = "chip", title = {key = "Device.ChipAndMemory"}, value = "chipAndMemory", copy = true},
                    {component = "value_row", id = "screen", title = {key = "Device.Screen"}, value = "screenText", copy = true},
                    {component = "value_row", id = "system", title = {key = "AuthSessions.View.OS"}, value = "systemVersion", copy = true},
                    {component = "value_row", id = "free", title = {key = "Device.FreeSpace"}, value = "freeSpaceText", copy = true},
                    {component = "value_row", id = "tier", title = {key = "Device.Tier"}, value = "tierName", copy = true},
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
