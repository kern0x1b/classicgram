function description()
    return {
        style = "grouped",
        fidelity = {separator = "system", alignment = "system", link_highlight = "system", appear = "keep"},
        title = {key = "FrozenAccount.Title"},
        sections = {
            {
                id = "violation",
                header = {key = "FrozenAccount.Violation.Title"},
                footer = {key = "FrozenAccount.Violation.Text"},
                dynamic = "violationRows",
            },
            {
                id = "read_only",
                header = {key = "FrozenAccount.ReadOnly.Title"},
                footer = {key = "FrozenAccount.ReadOnly.Text"},
                dynamic = "readOnlyRows",
            },
            {
                id = "appeal",
                header = {key = "FrozenAccount.Appeal.Title"},
                footer = {source = "appealFooterText"},
                rows = {
                    {id = "submit", kind = "action",
                        title = {key = "FrozenAccount.SubmitAppeal"},
                        action = "appealPressed", visible = "hasAppealLink"},
                },
            },
        },
    }
end
