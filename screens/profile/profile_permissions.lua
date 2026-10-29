function description()
    return {
        data_source = "TGProfilePermissionsDataSource",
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
