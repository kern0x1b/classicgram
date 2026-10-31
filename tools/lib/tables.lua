function sorted_keys(map, less)
    local keys = {}
    for key in pairs(map) do
        keys[#keys + 1] = key
    end
    table.sort(keys, less)
    return keys
end
