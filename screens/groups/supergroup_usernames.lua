function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {key = "Username.Title"},
        sections = {
            {
                id = "active",
                header = {source = "activeHeader"},
                footer = {key = "Username.SupergroupActiveFooter"},
                dynamic = "activeRows",
            },
            {
                id = "disabled",
                visible = "hasDisabled",
                header = {source = "disabledHeader"},
                footer = {key = "Username.SectionDisabledFooter"},
                dynamic = "disabledRows",
            },
        },
    }
end
