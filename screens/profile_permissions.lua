function description()
    return {
        style = "grouped",
        fidelity = {separator = "grouped", alignment = "system", link_highlight = "system", appear = "keep"},
        title = {key = "GroupInfo.Permissions", fallback = "Permissions"},
        sections = {
            {
                id = "permissions",
                header = {key = "GroupInfo.Permissions.SectionTitle", fallback = "WHAT CAN MEMBERS OF THIS GROUP DO?"},
                dynamic = "permissionRows",
            },
        },
    }
end
