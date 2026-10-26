function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped_lines",
        title = {key = "GroupInfo.Permissions"},
        sections = {
            {
                id = "permissions",
                header = {key = "GroupInfo.Permissions.SectionTitle"},
                dynamic = "permissionRows",
            },
        },
    }
end
