local ROOT = path.absolute(path.join(os.scriptdir(), "..", ".."))

local VALUE_KEYS = {
    kind = true, style = true, fidelity = true, touch = true, placement = true, accessory = true,
    tone = true, keyboard = true, sanitize = true, typed = true, background = true, select = true,
    title_style = true, detail_style = true, editable = true, slot = true, data_source = true,
    appear = true, separator = true, alignment = true, link_highlight = true, row_height = true,
    untitled_header = true, untitled_footer = true, copied = true,
}

local function is_list(value)
    local count = 0
    for key in pairs(value) do
        if type(key) ~= "number" then
            return false
        end
        count = count + 1
    end
    return count > 0
end

local function count_path(counts, spec, key)
    local entry = counts[key]
    if not entry then
        entry = {specs = {}, count = 0}
        counts[key] = entry
    end
    if not entry.specs[spec] then
        entry.specs[spec] = true
        entry.count = entry.count + 1
    end
end

local function walk(counts, spec, node, path_so_far)
    if type(node) ~= "table" then
        return
    end
    if is_list(node) then
        for _, item in ipairs(node) do
            walk(counts, spec, item, path_so_far .. "[]")
        end
        return
    end
    for key, value in pairs(node) do
        local here = path_so_far .. "." .. tostring(key)
        count_path(counts, spec, here)
        if type(value) == "string" and VALUE_KEYS[key] then
            count_path(counts, spec, here .. "=" .. value)
        elseif type(value) == "boolean" then
            count_path(counts, spec, here .. "=" .. tostring(value))
        end
        if type(value) == "table" then
            walk(counts, spec, value, here)
        end
    end
end

local function spec_files(only)
    if #only > 0 then
        return only
    end
    local found = os.files(path.join(ROOT, "screens", "*", "*.lua"))
    table.sort(found)
    return found
end

function main(...)
    local counts = {}
    local files = spec_files({...})
    for _, file in ipairs(files) do
        local dir = path.directory(file)
        local name = path.basename(file):gsub("%.lua$", "")
        local spec = path.relative(file, ROOT)
        local module = import(name, {rootdir = dir})
        walk(counts, spec, module.description(), "screen")
    end
    local rows = {}
    for key, entry in pairs(counts) do
        table.insert(rows, {key = key, count = entry.count})
    end
    table.sort(rows, function (a, b)
        if a.count ~= b.count then
            return a.count > b.count
        end
        return a.key < b.key
    end)
    print("specs " .. #files)
    for _, row in ipairs(rows) do
        print(string.format("%4d  %s", row.count, row.key))
    end
end
