function component()
    return {
        kind = "section",
        params = {id = "identifier", header = "text", footer = "text", dynamic = "getter", visible = "getter"},
        template = {id = "$id", header = "$header", footer = "$footer", dynamic = "$dynamic", visible = "$visible?"},
    }
end
