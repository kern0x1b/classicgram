function description()
    return {
        style = "grouped",
        fidelity = "settings_leading",
        title = {source = "screenTitle"},
        right = {title = {key = "Common.Save"}, enabled = "canSave", action = "save"},
        sections = {
            {
                id = "enabled",
                footer = {source = "enabledFooter"},
                dynamic = "enabledRows",
            },
            {
                id = "message",
                header = {source = "messageHeader"},
                dynamic = "messageRows",
            },
            {
                id = "recipients",
                header = {key = "BusinessMessageSetup.RecipientsSectionHeader"},
                footer = {key = "BusinessMessageSetup.Recipients.AwayMessageFooter"},
                dynamic = "recipientRows",
            },
            {
                id = "schedule",
                header = {source = "scheduleHeader"},
                dynamic = "scheduleRows",
            },
        },
    }
end
