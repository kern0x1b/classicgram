function description()
    return {
        style = "plain",
        fidelity = "media_list",
        title = {key = "Settings.ProfileMusicChoose"},
        sections = {
            {
                id = "saved",
                footer = {source = "pickerFooter"},
                dynamic = "audioRows",
            },
        },
    }
end
