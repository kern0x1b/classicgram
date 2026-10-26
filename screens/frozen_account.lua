function description()
    return {
        style = "grouped",
        fidelity = {separator = "system", alignment = "system", link_highlight = "system", appear = "keep"},
        title = {key = "FrozenAccount.Title", fallback = "Your Account is Frozen"},
        sections = {
            {
                id = "violation",
                header = {key = "FrozenAccount.Violation.Title", fallback = "Violation of Terms"},
                footer = {key = "FrozenAccount.Violation.Text",
                    fallback = "Your account was frozen for breaking Telegram's Terms and Conditions."},
                dynamic = "violationRows",
            },
            {
                id = "read_only",
                header = {key = "FrozenAccount.ReadOnly.Title", fallback = "Read-Only Mode"},
                footer = {key = "FrozenAccount.ReadOnly.Text",
                    fallback = "You can access your account but can't send messages or take actions."},
                dynamic = "readOnlyRows",
            },
            {
                id = "appeal",
                header = {key = "FrozenAccount.Appeal.Title", fallback = "Appeal Before Deactivation"},
                footer = {source = "appealFooterText"},
                rows = {
                    {id = "submit", kind = "action",
                        title = {key = "FrozenAccount.SubmitAppeal", fallback = "Submit an Appeal"},
                        action = "appealPressed", visible = "hasAppealLink"},
                },
            },
        },
    }
end
