local BUILTIN_RESULTS = {Double = true, String = true, Int32 = true, Int53 = true, Int64 = true, Bytes = true, Bool = true}
local BUILTIN_DECLARATIONS = {["vector {t:Type} # [ t ] = Vector t;"] = true}

local function doc_tokens(block)
    local tokens = {}
    local order = {}
    local marks = {}
    local init = 1
    while true do
        local from, to, key = block:find("@([%w_]+)", init)
        if not from then
            break
        end
        if from == 1 or block:sub(from - 1, from - 1):match("%s") then
            table.insert(marks, {from = from, to = to, key = key})
        end
        init = to + 1
    end
    for index, mark in ipairs(marks) do
        local stop = marks[index + 1] and marks[index + 1].from - 1 or #block
        local value = block:sub(mark.to + 1, stop):gsub("^%s+", ""):gsub("%s+$", "")
        if not tokens[mark.key] then
            table.insert(order, mark.key)
        end
        tokens[mark.key] = value
    end
    return tokens, order
end

local function parse_fields(text, where)
    local fields = {}
    for token in text:gmatch("%S+") do
        local name, type_name = token:match("^([%w_]+):([%w_<>]+)$")
        if not name then
            raise("%s: field %s is not name:type", where, token)
        end
        table.insert(fields, {name = name, type = type_name})
    end
    return fields
end

function parse(text, source)
    local origin = source or "td_api.tl"
    local schema = {constructors = {}, functions = {}, classes = {}, class_docs = {}, by_name = {}}
    local section = "types"
    local block = {}
    local number = 0
    for line in (text .. "\n"):gmatch("(.-)\n") do
        number = number + 1
        local trimmed = line:gsub("^%s+", ""):gsub("%s+$", "")
        local where = string.format("%s:%d", origin, number)
        if trimmed == "---functions---" then
            section = "functions"
            block = {}
        elseif trimmed:sub(1, 2) == "//" then
            table.insert(block, (trimmed:sub(3):gsub("^%s+", "")))
        elseif trimmed == "" then
            if #block > 0 then
                local tokens = doc_tokens(table.concat(block, " "))
                if tokens.class then
                    local class_name = tokens.class:match("^([%w_]+)")
                    schema.class_docs[class_name] = tokens.description
                end
            end
            block = {}
        elseif BUILTIN_DECLARATIONS[trimmed] then
            block = {}
        else
            local name, rest, result = trimmed:match("^([%w_]+)%s*(.-)%s*=%s*([%w_<>]+);$")
            if not name then
                raise("%s: not a TL declaration: %s", where, trimmed)
            end
            if not BUILTIN_RESULTS[result] then
                local tokens, order = doc_tokens(table.concat(block, " "))
                local item = {
                    name = name,
                    result = result,
                    fields = parse_fields(rest, where),
                    description = tokens.description,
                    field_docs = tokens,
                    section = section
                }
                if section == "functions" then
                    table.insert(schema.functions, item)
                else
                    table.insert(schema.constructors, item)
                    schema.classes[result] = schema.classes[result] or {}
                    table.insert(schema.classes[result], item)
                end
                schema.by_name[name] = item
            end
            block = {}
        end
    end
    return schema
end

function bot_only(item)
    local description = (item.description or ""):lower()
    return description:find("can be called only by bots", 1, true) ~= nil
        or description:find("for bots only", 1, true) ~= nil
        or description:find("can be used only by bots", 1, true) ~= nil
        or description:find("only by a bot", 1, true) ~= nil
end
