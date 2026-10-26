function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {key = "FrozenAccount.Title"},
        sections = {
            {component = "dynamic_section", id = "violation", header = {key = "FrozenAccount.Violation.Title"},
                footer = {key = "FrozenAccount.Violation.Text"}, dynamic = "violationRows"},
            {component = "dynamic_section", id = "read_only", header = {key = "FrozenAccount.ReadOnly.Title"},
                footer = {key = "FrozenAccount.ReadOnly.Text"}, dynamic = "readOnlyRows"},
            {
                id = "appeal",
                header = {key = "FrozenAccount.Appeal.Title"},
                footer = {source = "appealFooterText"},
                rows = {
                    {component = "action_row", id = "submit", title = {key = "FrozenAccount.SubmitAppeal"},
                        action = "appealPressed", visible = "hasAppealLink"},
                },
            },
        },
    }
end
