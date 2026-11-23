local function fail(where, message)
    raise("template " .. where .. ": " .. message)
end

local function line_at(text, position)
    local _, count = text:sub(1, position):gsub("\n", "")
    return count + 1
end

local function tokenize(text, where)
    local tokens = {}
    local position = 1
    while position <= #text do
        local open = text:find("{{", position, true)
        if not open then
            tokens[#tokens + 1] = {kind = "text", value = text:sub(position)}
            break
        end
        if open > position then
            tokens[#tokens + 1] = {kind = "text", value = text:sub(position, open - 1)}
        end
        local close = text:find("}}", open + 2, true)
        if not close then
            fail(where, "unclosed tag at line " .. line_at(text, open))
        end
        local sigil, name = text:sub(open + 2, close - 1):match("^%s*([#^/>]?)%s*(.-)%s*$")
        if name == "" then
            fail(where, "empty tag at line " .. line_at(text, open))
        end
        if name ~= "." and not name:match("^[%a_][%w_]*$") then
            fail(where, "tag name '" .. name .. "' is not an identifier at line " .. line_at(text, open))
        end
        if name == "." and sigil ~= "" then
            fail(where, "'.' takes no section at line " .. line_at(text, open))
        end
        tokens[#tokens + 1] = {kind = "tag", sigil = sigil, name = name, line = line_at(text, open)}
        position = close + 2
    end
    return tokens
end

local function standalone_lines(tokens)
    local decided = {}
    for index, token in ipairs(tokens) do
        if token.kind == "tag" and (token.sigil == "#" or token.sigil == "^" or token.sigil == "/" or token.sigil == ">") then
            local before = tokens[index - 1]
            local after = tokens[index + 1]
            local before_ok = before == nil
                or (before.kind == "text" and (before.value:match("\n[ \t]*$") or (index == 2 and before.value:match("^[ \t]*$"))))
            local after_ok = after == nil
                or (after.kind == "text" and (after.value:match("^[ \t]*\n") or (index == #tokens - 1 and after.value:match("^[ \t]*$"))))
            if before_ok and after_ok then
                decided[#decided + 1] = index
            end
        end
    end
    for _, index in ipairs(decided) do
        local token = tokens[index]
        local before = tokens[index - 1]
        local after = tokens[index + 1]
        if token.sigil == ">" then
            token.indent = before and before.value:match("([ \t]*)$") or ""
        end
        if before then
            before.value = before.value:gsub("[ \t]*$", "")
        end
        if after then
            if after.value:match("^[ \t]*\n") then
                after.value = after.value:gsub("^[ \t]*\n", "", 1)
            else
                after.value = after.value:gsub("^[ \t]*$", "")
            end
        end
    end
    return tokens
end

local function build(tokens, where)
    local root = {children = {}}
    local stack = {root}
    for _, token in ipairs(tokens) do
        local top = stack[#stack]
        if token.kind == "text" then
            if token.value ~= "" then
                top.children[#top.children + 1] = {kind = "text", value = token.value}
            end
        elseif token.sigil == "" then
            top.children[#top.children + 1] = {kind = "var", name = token.name, line = token.line}
        elseif token.sigil == ">" then
            top.children[#top.children + 1] = {kind = "partial", name = token.name, line = token.line, indent = token.indent or ""}
        elseif token.sigil == "#" or token.sigil == "^" then
            local node = {kind = token.sigil == "#" and "section" or "inverted", name = token.name, line = token.line, children = {}}
            top.children[#top.children + 1] = node
            stack[#stack + 1] = node
        else
            if #stack == 1 then
                fail(where, "closing tag '" .. token.name .. "' at line " .. token.line .. " has no open section")
            end
            if top.name ~= token.name then
                fail(where, "closing tag '" .. token.name .. "' at line " .. token.line .. " does not match '" .. top.name .. "' opened at line " .. top.line)
            end
            stack[#stack] = nil
        end
    end
    if #stack > 1 then
        fail(where, "section '" .. stack[#stack].name .. "' opened at line " .. stack[#stack].line .. " is not closed")
    end
    return root.children
end

local function parse(text, where)
    return build(standalone_lines(tokenize(text, where)), where)
end

local function is_list(value)
    if value[1] ~= nil then
        return true
    end
    for _ in pairs(value) do
        return false
    end
    return true
end

local function lookup(frames, name, where, line)
    if name == "." then
        local top = frames[#frames]
        if top["."] == nil then
            fail(where, "'.' is not a scalar here, at line " .. line)
        end
        return top["."]
    end
    for index = #frames, 1, -1 do
        local value = frames[index][name]
        if value ~= nil then
            return value
        end
    end
    fail(where, "missing value '" .. name .. "' at line " .. line)
end

local function scalar(value, where, name, line)
    local kind = type(value)
    if kind == "string" then
        return value
    end
    if kind == "number" then
        return tostring(value)
    end
    fail(where, "'" .. name .. "' at line " .. line .. " is not a string or a number")
end

local render_nodes

local function render_partial(node, frames, out, loader, where)
    local text, partial_where = loader(node.name)
    if text == nil then
        fail(where, "partial '" .. node.name .. "' at line " .. node.line .. " is not in the template chain")
    end
    local buffer = {}
    render_nodes(parse(text, partial_where), frames, buffer, loader, partial_where)
    local body = table.concat(buffer)
    if node.indent ~= "" then
        body = node.indent .. (body:gsub("\n([^\n])", "\n" .. node.indent .. "%1"))
    end
    out[#out + 1] = body
end

function render_nodes(nodes, frames, out, loader, where)
    for _, node in ipairs(nodes) do
        if node.kind == "text" then
            out[#out + 1] = node.value
        elseif node.kind == "var" then
            out[#out + 1] = scalar(lookup(frames, node.name, where, node.line), where, node.name, node.line)
        elseif node.kind == "partial" then
            render_partial(node, frames, out, loader, where)
        elseif node.kind == "section" then
            local value = lookup(frames, node.name, where, node.line)
            if type(value) == "boolean" then
                if value then
                    render_nodes(node.children, frames, out, loader, where)
                end
            elseif type(value) == "table" then
                if is_list(value) then
                    for _, element in ipairs(value) do
                        local frame = type(element) == "table" and element or {["."] = element}
                        local nested = {table.unpack(frames)}
                        nested[#nested + 1] = frame
                        render_nodes(node.children, nested, out, loader, where)
                    end
                else
                    local nested = {table.unpack(frames)}
                    nested[#nested + 1] = value
                    render_nodes(node.children, nested, out, loader, where)
                end
            else
                fail(where, "section '" .. node.name .. "' at line " .. node.line .. " is not a boolean or a list")
            end
        elseif node.kind == "inverted" then
            local value = lookup(frames, node.name, where, node.line)
            if type(value) == "boolean" then
                if not value then
                    render_nodes(node.children, frames, out, loader, where)
                end
            elseif type(value) == "table" then
                if is_list(value) and #value == 0 then
                    render_nodes(node.children, frames, out, loader, where)
                end
            else
                fail(where, "inverted section '" .. node.name .. "' at line " .. node.line .. " is not a boolean or a list")
            end
        end
    end
end

function render(text, data, loader, where)
    local out = {}
    render_nodes(parse(text, where), {data}, out, loader, where)
    return table.concat(out)
end
