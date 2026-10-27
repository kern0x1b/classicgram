function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {key = "VoiceChat.Title"},
        sections = {
            {
                id = "speakers",
                header_slot = {slot = "call_summary", height = 76, title = "callTitle", status = "callStatus", live = "callIsLive"},
                footer = {source = "speakersFooter"},
                dynamic = "speakerRows",
            },
        },
    }
end
