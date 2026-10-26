function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {key = "OldChannels.Title"},
        sections = {
            {
                id = "channels",
                header = {key = "OldChannels.ChannelsHeader"},
                dynamic = "chatRows",
            },
        },
    }
end
