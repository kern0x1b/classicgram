function unknown_keys(entry, allowed, where)
    if type(entry) ~= "table" then
        return {where .. ": must be a table"}
    end
    local found = {}
    for key in pairs(entry) do
        if not allowed[key] then
            found[#found + 1] = string.format("%s: unknown key %s", where, tostring(key))
        end
    end
    table.sort(found)
    return found
end
