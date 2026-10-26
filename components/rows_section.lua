function component()
    return {
        kind = "section",
        params = {id = "identifier", header = "text", footer = "text", rows = "rows", visible = "getter"},
        template = {id = "$id", header = "$header?", footer = "$footer", rows = "$rows", visible = "$visible?"},
    }
end
