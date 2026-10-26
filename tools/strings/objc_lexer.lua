local SIMPLE = {
    n = "\n", t = "\t", r = "\r", a = "\a", b = "\b", f = "\f", v = "\v",
    ["\\"] = "\\", ['"'] = '"', ["'"] = "'", ["?"] = "?",
}

local OPENERS = {["("] = ")", ["["] = "]", ["{"] = "}"}
local CLOSERS = {[")"] = true, ["]"] = true, ["}"] = true}

local function encode_utf8(code)
    if code < 0x80 then
        return string.char(code)
    end
    if code < 0x800 then
        return string.char(0xC0 | (code >> 6), 0x80 | (code & 0x3F))
    end
    if code < 0x10000 then
        return string.char(0xE0 | (code >> 12), 0x80 | ((code >> 6) & 0x3F), 0x80 | (code & 0x3F))
    end
    return string.char(0xF0 | (code >> 18), 0x80 | ((code >> 12) & 0x3F),
        0x80 | ((code >> 6) & 0x3F), 0x80 | (code & 0x3F))
end

local function decode(body, where)
    local parts = {}
    local index = 1
    while true do
        local slash = body:find("\\", index, true)
        if not slash then
            parts[#parts + 1] = body:sub(index)
            break
        end
        parts[#parts + 1] = body:sub(index, slash - 1)
        local escape = body:sub(slash + 1, slash + 1)
        local hex = body:match("^x(%x+)", slash + 1)
        local octal = body:match("^([0-7][0-7]?[0-7]?)", slash + 1)
        if SIMPLE[escape] then
            parts[#parts + 1] = SIMPLE[escape]
            index = slash + 2
        elseif hex then
            parts[#parts + 1] = encode_utf8(tonumber(hex, 16))
            index = slash + 2 + #hex
        elseif octal then
            parts[#parts + 1] = encode_utf8(tonumber(octal, 8))
            index = slash + 1 + #octal
        elseif escape == "u" or escape == "U" then
            local width = escape == "u" and 4 or 8
            local digits = body:sub(slash + 2, slash + 1 + width)
            if #digits ~= width or not digits:match("^%x+$") then
                raise("%s", where .. ": malformed unicode escape")
            end
            parts[#parts + 1] = encode_utf8(tonumber(digits, 16))
            index = slash + 2 + width
        else
            raise("%s", where .. ": unsupported escape \\" .. escape)
        end
    end
    return table.concat(parts)
end

local function closing_quote(text, from, quote, where)
    local index = from
    while true do
        local character = text:sub(index, index)
        if character == "" or character == "\n" then
            raise("%s", where .. ": unterminated literal")
        end
        if character == "\\" then
            index = index + 2
        elseif character == quote then
            return index
        else
            index = index + 1
        end
    end
end

function lex(text, name)
    local tokens = {}
    local newlines = {}
    local at = 1
    while true do
        local found = text:find("\n", at, true)
        if not found then
            break
        end
        newlines[#newlines + 1] = found
        at = found + 1
    end

    local function line_of(position)
        local low, high = 1, #newlines
        local before = 0
        while low <= high do
            local middle = (low + high) // 2
            if newlines[middle] < position then
                before = middle
                low = middle + 1
            else
                high = middle - 1
            end
        end
        return before + 1
    end

    local function where(position)
        return string.format("%s:%d", name, line_of(position))
    end

    local length = #text
    local pos = 1
    local starting_line = true
    while pos <= length do
        local character = text:sub(pos, pos)
        if character == "\n" then
            starting_line = true
            pos = pos + 1
        elseif character == " " or character == "\t" or character == "\r" or character == "\f" then
            local _, finish = text:find("^[ \t\r\f]+", pos)
            pos = finish + 1
        elseif text:sub(pos, pos + 1) == "//" then
            pos = (text:find("\n", pos, true) or length + 1)
        elseif text:sub(pos, pos + 1) == "/*" then
            local _, finish = text:find("*/", pos + 2, true)
            if not finish then
                raise("%s", where(pos) .. ": unterminated comment")
            end
            pos = finish + 1
        elseif character == "#" and starting_line then
            local finish = pos
            while true do
                local newline = text:find("\n", finish, true)
                if not newline then
                    finish = length + 1
                    break
                end
                if text:sub(newline - 1, newline - 1) ~= "\\" then
                    finish = newline
                    break
                end
                finish = newline + 1
            end
            pos = finish
        else
            starting_line = false
            local start = pos
            local kind, stop
            if text:sub(pos, pos + 1) == '@"' then
                stop = closing_quote(text, pos + 2, '"', where(pos))
                tokens[#tokens + 1] = {kind = "string", text = text:sub(start, stop),
                    body = text:sub(pos + 2, stop - 1), file = name, s = start, e = stop, line = line_of(start)}
                pos = stop + 1
            elseif character == '"' then
                stop = closing_quote(text, pos + 1, '"', where(pos))
                tokens[#tokens + 1] = {kind = "cstring", text = text:sub(start, stop),
                    body = text:sub(pos + 1, stop - 1), file = name, s = start, e = stop, line = line_of(start)}
                pos = stop + 1
            elseif character == "'" then
                stop = closing_quote(text, pos + 1, "'", where(pos))
                tokens[#tokens + 1] = {kind = "char", text = text:sub(start, stop),
                    s = start, e = stop, line = line_of(start)}
                pos = stop + 1
            elseif character:match("[%a_]") then
                local _, finish = text:find("^[%w_]+", pos)
                tokens[#tokens + 1] = {kind = "ident", text = text:sub(pos, finish),
                    s = start, e = finish, line = line_of(start)}
                pos = finish + 1
            elseif character:match("%d") then
                local _, finish = text:find("^[%w_%.]+", pos)
                tokens[#tokens + 1] = {kind = "number", text = text:sub(pos, finish),
                    s = start, e = finish, line = line_of(start)}
                pos = finish + 1
            else
                tokens[#tokens + 1] = {kind = "punct", text = character,
                    s = start, e = start, line = line_of(start)}
                pos = pos + 1
            end
        end
    end
    return tokens
end

function value(token)
    return decode(token.body, token.file .. ":" .. token.line)
end

function match_brackets(tokens, name)
    local partner = {}
    local stack = {}
    for index, token in ipairs(tokens) do
        if token.kind == "punct" then
            if OPENERS[token.text] then
                stack[#stack + 1] = index
            elseif CLOSERS[token.text] then
                local open = table.remove(stack)
                if not open or OPENERS[tokens[open].text] ~= token.text then
                    raise("%s", string.format("%s:%d: unbalanced '%s'", name, token.line, token.text))
                end
                partner[open] = index
                partner[index] = open
            end
        end
    end
    if #stack > 0 then
        local open = stack[#stack]
        raise("%s", string.format("%s:%d: unclosed '%s'", name, tokens[open].line, tokens[open].text))
    end
    return partner
end

function split_arguments(tokens, partner, first, last)
    local ranges = {}
    if first > last then
        return ranges
    end
    local start = first
    local index = first
    while index <= last do
        local token = tokens[index]
        if token.kind == "punct" and OPENERS[token.text] then
            index = partner[index]
        elseif token.kind == "punct" and token.text == "," then
            ranges[#ranges + 1] = {start, index - 1}
            start = index + 1
        end
        index = index + 1
    end
    ranges[#ranges + 1] = {start, last}
    return ranges
end

function source(text, tokens, first, last)
    return text:sub(tokens[first].s, tokens[last].e)
end
