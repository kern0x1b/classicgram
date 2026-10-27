function description()
    return {
        style = "grouped",
        fidelity = "plain_rows",
        title = {key = "Group.AdminLog.AntiSpamTitle"},
        right = {title = {key = "ReportPeer.Report"}, action = "reportPressed", enabled = "canReport", bold = true},
        sections = {
            {
                id = "entries",
                header = {key = "ChatEvents.RemovedByTheFilter"},
                footer = {key = "ChatEvents.ReportFalsePositivesFooter"},
                dynamic = "entryRows",
            },
        },
    }
end
