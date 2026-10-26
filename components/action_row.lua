function component()
    return {
        kind = "row",
        params = {id = "identifier", title = "localized", action = "action", enabled = "getter", visible = "getter"},
        template = {id = "$id", kind = "action", title = "$title", action = "$action", enabled = "$enabled?", visible = "$visible?"},
    }
end
