function component()
    return {
        kind = "row",
        params = {id = "identifier", title = "localized", tone = "tone", action = "action", visible = "getter"},
        template = {id = "$id", kind = "link", title = "$title", tone = "$tone", action = "$action", visible = "$visible?"},
    }
end
