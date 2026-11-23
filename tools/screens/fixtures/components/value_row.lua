function component()
    return {
        kind = "row",
        params = {id = "identifier", title = "localized", value = "getter", copy = "boolean", visible = "getter"},
        template = {id = "$id", kind = "value", title = "$title", value = "$value", copy = "$copy", visible = "$visible?"},
    }
end
