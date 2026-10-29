function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {source = "stepTitle"},
        left = {title = {key = "Common.Cancel"}, action = "cancelPressed", visible = "hasCancel"},
        right = {title = {source = "actionTitle"}, action = "submit", busy = "busy"},
        sections = {
            {
                id = "entry",
                header = {source = "stepCaption"},
                footer = {source = "footerText"},
                rows = {
                    {
                        id = "field",
                        kind = "text",
                        value = "enteredText",
                        changed = "setEnteredText:",
                        placeholder = {source = "placeholder"},
                        secure = "secure",
                        numeric = "numeric",
                        email = "email",
                        exact = true,
                        disabled = "busy",
                        submit = "submit",
                        fill = true,
                        focus = true,
                    },
                },
            },
            {
                id = "skip_section",
                visible = "hasSkip",
                rows = {
                    {id = "skip", kind = "action", title = {source = "skipTitle"}, action = "skip"},
                },
            },
        },
    }
end
