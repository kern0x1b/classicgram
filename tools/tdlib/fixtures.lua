local schema = import("lib.tdlib_schema", {rootdir = path.join(os.scriptdir(), "..")})
local model = import("lib.tdlib_model", {rootdir = path.join(os.scriptdir(), "..")})

local FIXTURE_GLOBS = {"tests/chat_rows/fixtures/*.json", "tests/update_replay/fixtures/*.jsonl"}

local function skip_space(text, pos)
    return text:find("[^ \t\r\n]", pos) or (#text + 1)
end

local function parse_json(text)
    local pos = 1
    local value

    local function string_node()
        local start = pos
        pos = pos + 1
        while true do
            local c = text:sub(pos, pos)
            if c == "" then
                raise("unterminated string at " .. start)
            elseif c == "\\" then
                pos = pos + 2
            elseif c == '"' then
                pos = pos + 1
                break
            else
                pos = pos + 1
            end
        end
        return {kind = "string", raw = text:sub(start, pos - 1)}
    end

    value = function()
        pos = skip_space(text, pos)
        local c = text:sub(pos, pos)
        if c == "{" then
            pos = skip_space(text, pos + 1)
            local node = {kind = "object", entries = {}}
            if text:sub(pos, pos) == "}" then
                pos = pos + 1
                return node
            end
            while true do
                pos = skip_space(text, pos)
                local key = string_node()
                pos = skip_space(text, pos)
                if text:sub(pos, pos) ~= ":" then
                    raise("expected : at " .. pos)
                end
                pos = pos + 1
                table.insert(node.entries, {name = key.raw:sub(2, -2), value = value()})
                pos = skip_space(text, pos)
                local separator = text:sub(pos, pos)
                pos = pos + 1
                if separator == "}" then
                    break
                elseif separator ~= "," then
                    raise("expected , or } at " .. pos)
                end
            end
            return node
        elseif c == "[" then
            pos = skip_space(text, pos + 1)
            local node = {kind = "array", items = {}}
            if text:sub(pos, pos) == "]" then
                pos = pos + 1
                return node
            end
            while true do
                table.insert(node.items, value())
                pos = skip_space(text, pos)
                local separator = text:sub(pos, pos)
                pos = pos + 1
                if separator == "]" then
                    break
                elseif separator ~= "," then
                    raise("expected , or ] at " .. pos)
                end
            end
            return node
        elseif c == '"' then
            return string_node()
        end
        local literal = text:match("^true", pos) or text:match("^false", pos) or text:match("^null", pos)
        if literal then
            pos = pos + #literal
            return {kind = "literal", raw = literal}
        end
        local number = text:match("^-?%d+%.?%d*[eE][-+]?%d+", pos) or text:match("^-?%d+%.?%d*", pos)
        if not number then
            raise("bad JSON at " .. pos)
        end
        pos = pos + #number
        return {kind = "number", raw = number}
    end

    local root = value()
    if skip_space(text, pos) <= #text then
        raise("trailing data at " .. pos)
    end
    return root
end

local function write_json(node, depth, compact)
    local pad = compact and "" or string.rep("  ", depth + 1)
    local close = compact and "" or string.rep("  ", depth)
    local break_line = compact and "" or "\n"
    local colon = compact and ":" or ": "
    if node.kind == "object" then
        if #node.entries == 0 then
            return "{}"
        end
        local parts = {}
        for _, entry in ipairs(node.entries) do
            table.insert(parts, pad .. '"' .. entry.name .. '"' .. colon .. write_json(entry.value, depth + 1, compact))
        end
        return "{" .. break_line .. table.concat(parts, "," .. break_line) .. break_line .. close .. "}"
    elseif node.kind == "array" then
        if #node.items == 0 then
            return "[]"
        end
        local parts = {}
        for _, item in ipairs(node.items) do
            table.insert(parts, pad .. write_json(item, depth + 1, compact))
        end
        return "[" .. break_line .. table.concat(parts, "," .. break_line) .. break_line .. close .. "]"
    end
    return node.raw
end

local function optional_object(field)
    local info = model.parse_type(field.type)
    return info.depth == 0 and info.kind == "Object"
end

local function zero_node(field)
    local info = model.parse_type(field.type)
    if info.depth > 0 then
        return {kind = "array", items = {}}
    elseif info.kind == "Int64" then
        return {kind = "string", raw = '"0"'}
    elseif info.kind == "String" or info.kind == "Bytes" then
        return {kind = "string", raw = '""'}
    elseif info.kind == "Bool" then
        return {kind = "literal", raw = "false"}
    end
    return {kind = "number", raw = "0"}
end

local function entry_of(node, name)
    for _, entry in ipairs(node.entries) do
        if entry.name == name then
            return entry
        end
    end
    return nil
end

local function constructor_name(node)
    local entry = entry_of(node, "@type")
    if not entry or entry.value.kind ~= "string" then
        return nil
    end
    return entry.value.raw:sub(2, -2)
end

local function visit(node, constructors, fill, report, where)
    if node.kind == "array" then
        for _, item in ipairs(node.items) do
            visit(item, constructors, fill, report, where)
        end
        return
    end
    if node.kind ~= "object" then
        return
    end
    local name = constructor_name(node)
    local ctor = name and constructors[name]
    if name and not ctor then
        report(string.format("%s: unknown constructor %s", where, name))
    elseif ctor then
        local allowed = {["@type"] = true}
        local optional = {}
        for _, field in ipairs(ctor.fields) do
            allowed[field.name] = true
            optional[field.name] = optional_object(field)
        end
        local kept = {}
        for _, entry in ipairs(node.entries) do
            if not allowed[entry.name] then
                report(string.format("%s: %s has no field %s", where, name, entry.name))
                if not fill then
                    table.insert(kept, entry)
                end
            elseif not (fill and optional[entry.name] and entry.value.kind == "literal" and entry.value.raw == "null") then
                table.insert(kept, entry)
            end
        end
        node.entries = kept
        for _, field in ipairs(ctor.fields) do
            if not entry_of(node, field.name) and not optional_object(field) then
                report(string.format("%s: %s is missing field %s", where, name, field.name))
                if fill then
                    table.insert(node.entries, {name = field.name, value = zero_node(field)})
                end
            end
        end
    end
    for _, entry in ipairs(node.entries) do
        visit(entry.value, constructors, fill, report, where)
    end
end

local function constructors_of(root)
    local by_name = {}
    for _, item in ipairs(schema.parse(io.readfile(path.join(root, "tdlib", "td_api.tl"))).constructors) do
        by_name[item.name] = item
    end
    return by_name
end

local function fixture_files(root)
    local files = {}
    for _, glob in ipairs(FIXTURE_GLOBS) do
        for _, file in ipairs(os.files(path.join(root, glob))) do
            table.insert(files, file)
        end
    end
    table.sort(files)
    return files
end

local function process(fill)
    local root = path.directory(path.directory(os.scriptdir()))
    local constructors = constructors_of(root)
    local problems = {}
    local changed = 0
    local function report(message)
        table.insert(problems, message)
    end
    for _, file in ipairs(fixture_files(root)) do
        local relative = path.relative(file, root)
        local text = io.readfile(file)
        local lines = {}
        for line in text:gmatch("[^\n]+") do
            table.insert(lines, line)
        end
        local out = {}
        local is_lines = file:sub(-6) == ".jsonl"
        local documents = is_lines and lines or {text}
        for index, document in ipairs(documents) do
            local where = is_lines and string.format("%s:%d", relative, index) or relative
            local node = parse_json(document)
            visit(node, constructors, fill, report, where)
            table.insert(out, write_json(node, 0, is_lines))
        end
        if fill then
            local rewritten = is_lines and table.concat(out, "\n") .. "\n" or out[1] .. "\n"
            if rewritten ~= text then
                io.writefile(file, rewritten)
                changed = changed + 1
            end
        end
    end
    return problems, changed
end

function main(mode)
    if mode == "--fill" then
        local problems, changed = process(true)
        for _, problem in ipairs(problems) do
            print(problem)
        end
        print(string.format("fixtures: %d files rewritten, %d problems fixed", changed, #problems))
        return
    end
    if mode ~= "--check" then
        raise("usage: fixtures.lua --check | --fill")
    end
    local problems = process(false)
    if #problems > 0 then
        for _, problem in ipairs(problems) do
            print(problem)
        end
        raise(string.format("fixtures: %d problems in the replay and chat-row fixtures", #problems))
    end
    print("fixtures: every fixture carries exactly the fields of its schema constructor")
end
