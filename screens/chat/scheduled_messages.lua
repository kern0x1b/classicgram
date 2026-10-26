function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {key = "VoiceOver.ScheduledMessages"},
        sections = {
            {
                id = "messages",
                footer = {source = "footerText"},
                dynamic = "messageRows",
            },
        },
    }
end
