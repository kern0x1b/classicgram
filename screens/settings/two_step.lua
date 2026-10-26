function description()
    return {
        style = "grouped",
        title = {key = "PrivacySettings.TwoStepAuth"},
        fidelity = "settings_grouped",
        sections = {
            {
                id = "loading",
                visible = "isLoading",
                footer = {key = "TwoStepAuth.FooterLoading"},
                dynamic = "loadingRows",
            },
            {
                id = "unset",
                visible = "isUnset",
                footer = {key = "TwoStepAuth.NoPasswordFooter"},
                dynamic = "setPasswordRows",
            },
            {
                id = "status",
                visible = "hasPassword",
                footer = {source = "statusFooter"},
                dynamic = "statusRows",
            },
            {
                id = "changes",
                visible = "hasPassword",
                dynamic = "changeRows",
            },
            {
                id = "removal",
                visible = "hasPassword",
                footer = {source = "removalFooter"},
                dynamic = "removalRows",
            },
        },
    }
end
