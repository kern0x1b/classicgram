function component()
    return {
        kind = "row",
        params = {id = "identifier", title = "localized", value = "getter", action = "action", visible = "getter"},
        template = {id = "$id", kind = "disclosure", title = "$title", value = "$value?", action = "$action", visible = "$visible?"},
    }
end
