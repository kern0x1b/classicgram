function component()
    return {
        kind = "row",
        params = {id = "identifier", title = "localized", on = "getter", action = "setter", visible = "getter"},
        template = {id = "$id", kind = "switch", title = "$title", on = "$on", action = "$action", visible = "$visible?"},
    }
end
