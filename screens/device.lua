function description()
    return {
        style = "grouped",
        fidelity = {separator = "grouped", alignment = "system", link_highlight = "system", appear = "reload"},
        title = {key = "AuthSessions.View.Device", fallback = "Device"},
        copied = {key = "Device.Copied", fallback = "copied"},
        sections = {
            {
                id = "hardware",
                header = {key = "Device.Hardware", fallback = "Hardware"},
                footer = {
                    key = "Device.HardwareFooter",
                    fallback = "Vintage: iPhone 3GS and 4, iPod touch 4. Legacy: iPhone 4S, 5 and 5c, " ..
                        "iPad 2 and later armv7 iPads, iPod touch 5. Modern: iPhone 5s and 6. " ..
                        "Full: 6s and later. Tap a row to copy it.",
                },
                rows = {
                    {id = "model", kind = "value", title = {key = "Device.Model", fallback = "Model"},
                        value = "modelName", copy = true},
                    {id = "identifier", kind = "value", title = {key = "Device.Identifier", fallback = "Identifier"},
                        value = "machine", copy = true},
                    {id = "chip", kind = "value", title = {key = "Device.ChipAndMemory", fallback = "Chip and memory"},
                        value = "chipAndMemory", copy = true},
                    {id = "screen", kind = "value", title = {key = "Device.Screen", fallback = "Screen"},
                        value = "screenText", copy = true},
                    {id = "system", kind = "value", title = {key = "AuthSessions.View.OS", fallback = "Operating System"},
                        value = "systemVersion", copy = true},
                    {id = "free", kind = "value", title = {key = "Device.FreeSpace", fallback = "Free space"},
                        value = "freeSpaceText", copy = true},
                    {id = "tier", kind = "value", title = {key = "Device.Tier", fallback = "Tier"},
                        value = "tierName", copy = true},
                },
            },
            {
                id = "features",
                header = {key = "Device.Features", fallback = "Features"},
                footer = {source = "featuresFooter"},
                dynamic = "capabilityRows",
            },
        },
    }
end
