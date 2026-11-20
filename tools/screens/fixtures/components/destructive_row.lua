function component()
    return {
        kind = "row",
        params = {id = "identifier", title = "localized", action = "action", visible = "getter"},
        template = {id = "$id", kind = "destructive", title = "$title", action = "$action", visible = "$visible?"},
    }
end
