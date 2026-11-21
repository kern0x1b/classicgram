function main(area, name)
    assert(area and name, "usage: register.lua <area> <name>")
    local app = io.readfile("uigen.app.json")
    local entry = '"' .. name .. '": {"$ref": "screens/' .. area .. '/' .. name .. '.tsx"}'
    if app:find(entry, 1, true) then
        print(name .. " is registered")
        return
    end
    local last_end
    local position = 1
    while true do
        local a, b = app:find('    "[%w_]+": {"%$ref": "screens/[^"]+"}', position)
        if not a then break end
        last_end = b
        position = b + 1
    end
    assert(last_end, "manifest entry")
    app = app:sub(1, last_end) .. ',\n    ' .. entry .. app:sub(last_end + 1)
    io.writefile("uigen.app.json", app)
    print(name .. " registered")
end
