function description()
    return {
        style = "grouped",
        fidelity = {separator = "grouped", alignment = "system", link_highlight = "system", appear = "keep"},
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
