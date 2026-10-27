function description()
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = {source = "screenTitle"},
        sections = {
            {
                id = "values",
                header = {key = "Privacy.WhoCanSeeThis"},
                footer = {source = "valueFooter"},
                dynamic = "valueRows",
            },
            {
                id = "exceptions",
                header = {key = "Privacy.Exceptions"},
                footer = {key = "Privacy.ExceptionsFooter"},
                dynamic = "exceptionRows",
                visible = "showsExceptions",
            },
        },
    }
end
