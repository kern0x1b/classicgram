import("tree", {rootdir = os.scriptdir()})
import("regex", {rootdir = os.scriptdir()})

local TYPE_LINE = [==[^([a-zA-Z]\w*)((?:\s+\w+:[\w<>\.]+)*)\s*=\s*[\w<>]+;]==]
local FIELD = [==[(\w+):[\w<>\.]+]==]
local LITERAL_TYPE = [==[@"@type"\s*:\s*@"(\w+)"]==]
local MUTABLE_TYPE = [==[(\w+)\[@"@type"\]\s*=\s*@"(\w+)"]==]
local METHOD_START = [==[^[-+]\s*\(]==]
local TYPE_TAG = [==[@"@type"\]?\s*[:=]\s*@"(\w+)"]==]

local function schema(scheme)
    local functions, names = {}, {}
    local in_functions = false
    for _, line in ipairs(tree.split(tree.read(scheme))) do
        if line:match("^%s*(.-)%s*$") == "---functions---" then
            in_functions = true
        elseif line ~= "" and line:sub(1, 2) ~= "//" and line:sub(1, 1) ~= "@" then
            local m = regex.match(TYPE_LINE, line, "")
            if m then
                local name = regex.group(m, 1)
                names[name] = true
                if in_functions then
                    local fields = {}
                    for _, field in ipairs(regex.findall(FIELD, regex.group(m, 2), "")) do
                        fields[field] = true
                    end
                    functions[name] = fields
                end
            end
        end
    end
    return functions, names
end

local function enclosing_dictionary(text, position)
    local depth = 0
    local index = position
    while index > 1 do
        local character = text:sub(index, index)
        if character == "}" then
            depth = depth + 1
        elseif character == "{" then
            if depth == 0 then
                return text:sub(index - 1, index - 1) == "@" and index or nil
            end
            depth = depth - 1
        end
        index = index - 1
    end
    return nil
end

local function top_level_keys(text, open_brace)
    local keys = {}
    local depth = 0
    local index = open_brace + 1
    local finish = #text
    while index <= finish do
        local character = text:sub(index, index)
        if character == "{" then
            depth = depth + 1
        elseif character == "}" then
            if depth == 0 then
                break
            end
            depth = depth - 1
        elseif character == '"' and depth == 0 and text:sub(index - 1, index - 1) == "@" then
            local closing = text:find('"', index + 1, true)
            if not closing then
                break
            end
            local key = text:sub(index + 1, closing - 1)
            local after = closing + 1
            while after <= finish and text:sub(after, after):find("^[ \t\n]") do
                after = after + 1
            end
            if after <= finish and text:sub(after, after) == ":" then
                keys[#keys + 1] = key
            end
            index = closing
        end
        index = index + 1
    end
    return keys
end

local function byte_offset(text, char_offset)
    return #regex.slice(text, 0, char_offset) + 1
end

local function sorted_set(set)
    local keys = {}
    for key in pairs(set) do
        keys[#keys + 1] = key
    end
    table.sort(keys)
    return keys
end

local function main_checks(root)
    local functions, names = schema(tree.td_api_scheme())
    local unknown_types, unknown_fields = {}, {}
    for _, file in ipairs(tree.walk(root)) do
        local text = tree.read(file)
        local relative = tree.relative(file)
        for _, m in ipairs(regex.finditer(TYPE_TAG, text, "")) do
            local name = regex.group(m, 1)
            if not names[name] then
                unknown_types[#unknown_types + 1] = {relative, tree.line_at(text, m.start), name}
            end
        end
        for _, m in ipairs(regex.finditer(LITERAL_TYPE, text, "")) do
            local name = regex.group(m, 1)
            if functions[name] then
                local brace = enclosing_dictionary(text, byte_offset(text, m.start))
                if brace then
                    local declared = {}
                    for _, key in ipairs(top_level_keys(text, brace)) do
                        declared[key] = true
                    end
                    declared["@type"] = nil
                    for _, key in ipairs(sorted_set(declared)) do
                        if not functions[name][key] then
                            unknown_fields[#unknown_fields + 1] = {relative, tree.line_at(text, m.start), name, key}
                        end
                    end
                end
            end
        end
        local lines = tree.split(text)
        local starts = {}
        for index, line in ipairs(lines) do
            if regex.match(METHOD_START, line, "") then
                starts[#starts + 1] = index
            end
        end
        starts[#starts + 1] = #lines + 1
        for position = 1, #starts - 1 do
            local first, last = starts[position], starts[position + 1] - 1
            local body = table.concat(lines, "\n", first, last)
            for _, m in ipairs(regex.finditer(MUTABLE_TYPE, body, "")) do
                local variable, name = regex.group(m, 1), regex.group(m, 2)
                if functions[name] then
                    local keys = {}
                    for _, key in ipairs(regex.findall(variable .. [==[\[@"(\w+)"\]\s*=]==], body, "")) do
                        keys[key] = true
                    end
                    keys["@type"] = nil
                    local line = first + regex.line_at(body, m.start) - 1
                    for _, key in ipairs(sorted_set(keys)) do
                        if not functions[name][key] then
                            unknown_fields[#unknown_fields + 1] = {relative, line, name, key}
                        end
                    end
                end
            end
        end
    end
    return unknown_types, unknown_fields
end

local function unique_fields(fields)
    local seen, out = {}, {}
    for _, entry in ipairs(fields) do
        local key = table.concat({entry[1], entry[2], entry[3], entry[4]}, "\0")
        if not seen[key] then
            seen[key] = true
            out[#out + 1] = entry
        end
    end
    table.sort(out, function(a, b)
        for index = 1, 4 do
            if a[index] ~= b[index] then
                return a[index] < b[index]
            end
        end
        return false
    end)
    return out
end

function main()
    local unknown_types, unknown_fields = main_checks(tree.src())
    local fields = unique_fields(unknown_fields)
    for _, entry in ipairs(unknown_types) do
        print(string.format('[NEW] %s:%d "%s" is not a type in td_api.tl, so TDLib answers this request with an error instead of doing it', entry[1], entry[2], entry[3]))
    end
    for _, entry in ipairs(fields) do
        print(string.format('[NEW] %s:%d %s has no field "%s"; TDLib ignores it, so whatever that value was meant to carry never reaches the server', entry[1], entry[2], entry[3], entry[4]))
    end
    if #unknown_types > 0 or #fields > 0 then
        print(string.format("lint-tdlib-request-fields: %d unknown type(s), %d unknown field(s)", #unknown_types, #fields))
        return 1
    end
    print("lint-tdlib-request-fields: every request names a real td_api function and only its own fields")
    return 0
end
