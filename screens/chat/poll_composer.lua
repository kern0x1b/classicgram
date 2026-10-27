function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {key = "CreatePoll.Title"},
        left = {title = {key = "Common.Cancel"}, action = "cancelPressed"},
        right = {title = {key = "MediaPicker.Send"}, action = "sendPressed", enabled = "canSend"},
        sections = {
            {
                id = "question",
                header = {key = "CreatePoll.TextHeader"},
                rows = {
                    {
                        id = "question_text",
                        kind = "text",
                        value = "questionText",
                        changed = "setQuestionText:",
                        placeholder = {key = "CreatePoll.TextPlaceholder"},
                        limit = 255,
                        returns = "next",
                        fill = true,
                        focus = true,
                    },
                },
            },
            {
                id = "options",
                header = {key = "CreatePoll.OptionsTitle"},
                dynamic = "optionRows",
                footer = {source = "optionsFooter"},
            },
            {
                id = "settings",
                header = {key = "CreatePoll.SettingsTitle"},
                footer = {source = "settingsFooter"},
                rows = {
                    {
                        id = "anonymous",
                        kind = "switch",
                        title = {key = "CreatePoll.Anonymous"},
                        on = "anonymous",
                        action = "setAnonymous:",
                    },
                    {
                        id = "multiple",
                        kind = "switch",
                        title = {key = "CreatePoll.MultiAnswer"},
                        on = "multipleAnswers",
                        action = "setMultipleAnswers:",
                        visible = "allowsMultiple",
                    },
                    {
                        id = "quiz",
                        kind = "switch",
                        title = {key = "CreatePoll.Quiz"},
                        on = "quizMode",
                        action = "setQuizMode:",
                    },
                },
            },
            {
                id = "explanation",
                visible = "quizMode",
                header = {key = "CreatePoll.ExplanationHeader"},
                footer = {key = "CreatePoll.ExplanationInfo"},
                rows = {
                    {
                        id = "explanation_text",
                        kind = "text",
                        value = "explanationText",
                        changed = "setExplanationText:",
                        placeholder = {key = "CreatePoll.Explanation"},
                        limit = 200,
                        returns = "done",
                        fill = true,
                    },
                },
            },
        },
    }
end
