local ESCAPES = {['"'] = '"', n = "\n", t = "\t", r = "\r"}

function byte_less(a, b)
    local length = math.min(#a, #b)
    for index = 1, length do
        local x, y = a:byte(index), b:byte(index)
        if x ~= y then
            return x < y
        end
    end
    return #a < #b
end

function parse(text, name)
    local entries, values = {}, {}
    local length = #text
    local pos, line = 1, 1

    local function fail(at, message)
        raise("%s", string.format("%s:%d: %s", name, at, message))
    end

    local function consume(to)
        local _, count = text:sub(pos, to - 1):gsub("\n", "")
        line = line + count
        pos = to
    end

    local function skip_space()
        local _, finish = text:find("^[ \t\r\n]*", pos)
        consume(finish + 1)
    end

    local function read_quoted()
        local start_line = line
        local index = pos + 1
        local parts = {}
        while true do
            local found = text:find('["\\]', index)
            if not found then
                fail(start_line, "unterminated quoted string")
            end
            parts[#parts + 1] = text:sub(index, found - 1)
            if text:sub(found, found) == '"' then
                consume(found + 1)
                return table.concat(parts)
            end
            local escape = text:sub(found + 1, found + 1)
            if ESCAPES[escape] then
                parts[#parts + 1] = ESCAPES[escape]
                index = found + 2
            elseif escape == "\\" then
                fail(line, "a doubled backslash prints a backslash; a table value holds the characters themselves")
            elseif escape == "u" or escape == "U" then
                fail(line, "a unicode escape \\" .. escape .. " is not allowed; write the character itself")
            else
                fail(line, "unsupported escape \\" .. escape)
            end
        end
    end

    skip_space()
    while pos <= length do
        if text:sub(pos, pos) ~= '"' then
            fail(line, "expected a quoted key")
        end
        local key_line = line
        local key = read_quoted()
        skip_space()
        if text:sub(pos, pos) ~= "=" then
            fail(line, "expected '=' after the key " .. key)
        end
        consume(pos + 1)
        skip_space()
        if text:sub(pos, pos) ~= '"' then
            fail(line, "expected a quoted value for " .. key)
        end
        local value = read_quoted()
        skip_space()
        if text:sub(pos, pos) ~= ";" then
            fail(line, "expected ';' after the value of " .. key)
        end
        consume(pos + 1)
        if values[key] ~= nil then
            fail(key_line, "duplicate key " .. key)
        end
        entries[#entries + 1] = {key = key, value = value, line = key_line}
        values[key] = value
        skip_space()
    end
    return {entries = entries, values = values}
end

function read(path)
    local text = io.readfile(path)
    if not text then
        raise("%s", "cannot read " .. path)
    end
    return text
end
