local BINDINGS = {dto = true, item = true, delegate = true, actions = true, styles = true, tokens = true}

local OPERATORS = {
    {"...", "spread is not in the spec subset"},
    {"===", "comparison is not in the spec subset"},
    {"!==", "comparison is not in the spec subset"},
    {"=>", "arrow function is not in the spec subset; use a list template or a delegate method"},
    {"&&", "&& is not in the spec subset; use when={...} on the element"},
    {"||", "|| is not in the spec subset"},
    {"??", "?? is not in the spec subset"},
    {"==", "comparison is not in the spec subset"},
    {"!=", "comparison is not in the spec subset"},
    {"<=", "comparison is not in the spec subset"},
    {">=", "comparison is not in the spec subset"},
    {"?", "conditional (? :) is not in the spec subset; use when={...} on the element"},
    {"(", "call expression is not in the spec subset; use a delegate method or a list template"},
    {"[", "computed member access is not in the spec subset"},
    {".", "member access is not in the spec subset; bind a path instead"},
    {"=", "assignment is not in the spec subset"},
    {"<", "comparison is not in the spec subset"},
    {">", "comparison is not in the spec subset"},
    {"+", "arithmetic is not in the spec subset"},
    {"-", "arithmetic is not in the spec subset"},
    {"*", "arithmetic is not in the spec subset"},
    {"/", "arithmetic is not in the spec subset"},
    {"%", "arithmetic is not in the spec subset"},
    {"!", "negation is not in the spec subset"},
    {"`", "template string is not in the spec subset"},
}

local ESCAPES = {n = "\n", t = "\t", ["\\"] = "\\", ['"'] = '"', ["'"] = "'"}

function line_starts(text)
    local starts = {1}
    for at in text:gmatch("()\n") do
        table.insert(starts, at + 1)
    end
    return starts
end

function new_scanner(text, file)
    return {text = text, file = file, pos = 1, starts = line_starts(text), allow_paths = false}
end

function locate(s, at)
    local lo, hi = 1, #s.starts
    while lo < hi do
        local mid = math.floor((lo + hi + 1) / 2)
        if s.starts[mid] <= at then
            lo = mid
        else
            hi = mid - 1
        end
    end
    return lo, at - s.starts[lo] + 1
end

function fail(s, at, message)
    local line, column = locate(s, at or s.pos)
    raise("%s:%d:%d: %s", s.file, line, column, message)
end

function char_at(s, at)
    return s.text:sub(at or s.pos, at or s.pos)
end

function at_end(s)
    return s.pos > #s.text
end

function skip_space(s)
    while not at_end(s) do
        local c = char_at(s)
        local pair = s.text:sub(s.pos, s.pos + 1)
        if pair == "//" or pair == "/*" then
            fail(s, s.pos, "comments are not in the spec subset")
        elseif c == " " or c == "\t" or c == "\r" or c == "\n" then
            s.pos = s.pos + 1
        else
            return
        end
    end
end

function read_word(s)
    local word = s.text:match("^[%a_][%w_]*", s.pos)
    if word then
        s.pos = s.pos + #word
    end
    return word
end

function read_name(s, what)
    local word = read_word(s)
    if not word then
        if at_end(s) then
            fail(s, s.pos, "expected " .. what .. " at the end of the file")
        end
        fail(s, s.pos, "expected " .. what .. ", found '" .. char_at(s) .. "'")
    end
    return word
end

function read_string(s)
    local quote = char_at(s)
    local start = s.pos
    local parts = {}
    s.pos = s.pos + 1
    while true do
        if at_end(s) then
            fail(s, start, "unterminated string")
        end
        local c = char_at(s)
        if c == quote then
            s.pos = s.pos + 1
            break
        elseif c == "\n" then
            fail(s, start, "unterminated string")
        elseif c == "`" then
            fail(s, s.pos, "template string is not in the spec subset")
        elseif c == "\\" then
            local escape = char_at(s, s.pos + 1)
            if not ESCAPES[escape] then
                fail(s, s.pos, "escape '\\" .. escape .. "' is not in the spec subset")
            end
            table.insert(parts, ESCAPES[escape])
            s.pos = s.pos + 2
        else
            table.insert(parts, c)
            s.pos = s.pos + 1
        end
    end
    return table.concat(parts)
end

function node(kind, s, at, fields)
    local line, column = locate(s, at)
    fields = fields or {}
    fields.kind = kind
    fields.line = line
    fields.col = column
    return fields
end

function operator_at(s)
    for _, entry in ipairs(OPERATORS) do
        local op = entry[1]
        if s.text:sub(s.pos, s.pos + #op - 1) == op then
            return op, entry[2]
        end
    end
    return nil
end

function expect_close(s, closer)
    skip_space(s)
    if char_at(s) == closer then
        s.pos = s.pos + 1
        return
    end
    local op, message = operator_at(s)
    if op then
        fail(s, s.pos, message)
    end
    if at_end(s) then
        fail(s, s.pos, "expected '" .. closer .. "' at the end of the file")
    end
    fail(s, s.pos, "expected '" .. closer .. "', found '" .. char_at(s) .. "'")
end

function read_number(s)
    local digits = s.text:match("^%-?%d+%.?%d*", s.pos)
    s.pos = s.pos + #digits
    return tonumber(digits)
end

function read_path(s)
    local start = s.pos
    local parts = {read_word(s)}
    while char_at(s) == "." and char_at(s, s.pos + 1):match("[%a_]") do
        s.pos = s.pos + 1
        table.insert(parts, read_word(s))
    end
    if not BINDINGS[parts[1]] then
        fail(s, start, "unknown binding '" .. parts[1] .. "'; bindings are dto, item, delegate, actions, styles and tokens")
    end
    return node("path", s, start, {parts = parts, text = table.concat(parts, ".")})
end

function read_array(s)
    local start = s.pos
    local items = {}
    s.pos = s.pos + 1
    while true do
        skip_space(s)
        if char_at(s) == "]" then
            s.pos = s.pos + 1
            break
        end
        table.insert(items, read_value(s))
        skip_space(s)
        if char_at(s) == "," then
            s.pos = s.pos + 1
        else
            expect_close(s, "]")
            break
        end
    end
    return node("array", s, start, {items = items})
end

function read_object(s)
    local start = s.pos
    local entries = {}
    local seen = {}
    s.pos = s.pos + 1
    while true do
        skip_space(s)
        local c = char_at(s)
        if c == "}" then
            s.pos = s.pos + 1
            break
        end
        if s.text:sub(s.pos, s.pos + 2) == "..." then
            fail(s, s.pos, "spread is not in the spec subset")
        end
        if c == "[" then
            fail(s, s.pos, "computed keys are not in the spec subset")
        end
        local key_at = s.pos
        local key
        if c == '"' or c == "'" then
            key = read_string(s)
        else
            key = read_word(s)
            if not key then
                fail(s, s.pos, "expected a key, found '" .. c .. "'")
            end
        end
        skip_space(s)
        if char_at(s) ~= ":" then
            fail(s, key_at, "shorthand properties are not in the spec subset; write " .. key .. ": value")
        end
        s.pos = s.pos + 1
        if seen[key] then
            fail(s, key_at, "duplicate key '" .. key .. "'")
        end
        seen[key] = true
        local line, column = locate(s, key_at)
        table.insert(entries, {key = key, value = read_value(s), line = line, col = column})
        skip_space(s)
        if char_at(s) == "," then
            s.pos = s.pos + 1
        else
            expect_close(s, "}")
            break
        end
    end
    return node("object", s, start, {entries = entries})
end

function read_value(s)
    skip_space(s)
    local start = s.pos
    local c = char_at(s)
    local value
    if c == "{" then
        value = read_object(s)
    elseif c == "[" then
        value = read_array(s)
    elseif c == '"' or c == "'" then
        value = node("string", s, start, {value = read_string(s)})
    elseif c:match("%d") or (c == "-" and char_at(s, s.pos + 1):match("%d")) then
        value = node("number", s, start, {value = read_number(s)})
    elseif c == "`" then
        fail(s, start, "template string is not in the spec subset")
    elseif c == "<" then
        fail(s, start, "JSX inside an expression is not in the spec subset")
    elseif c == "(" then
        if arrow_follows(s) then
            fail(s, start, "arrow function is not in the spec subset; use a list template or a delegate method")
        end
        fail(s, start, "parenthesised expression is not in the spec subset")
    elseif c:match("[%a_]") then
        local word = read_word(s)
        if word == "true" or word == "false" then
            value = node("bool", s, start, {value = word == "true"})
        elseif word == "null" then
            value = node("null", s, start)
        elseif s.allow_paths then
            s.pos = start
            value = read_path(s)
        else
            fail(s, start, "'" .. word .. "' is not a literal here; write a string, number, true, false, null, an array or an object")
        end
    elseif at_end(s) then
        fail(s, start, "expected a value at the end of the file")
    else
        fail(s, start, "unexpected '" .. c .. "'")
    end
    return value
end

function arrow_follows(s)
    local depth = 0
    for at = s.pos, #s.text do
        local c = s.text:sub(at, at)
        if c == "(" then
            depth = depth + 1
        elseif c == ")" then
            depth = depth - 1
            if depth == 0 then
                return s.text:match("^%s*=>", at + 1) ~= nil
            end
        end
    end
    return false
end

function read_braced(s)
    s.pos = s.pos + 1
    skip_space(s)
    if char_at(s) == "}" then
        fail(s, s.pos, "empty expression is not in the spec subset")
    end
    local value = read_value(s)
    expect_close(s, "}")
    return value
end

function read_attributes(s, name)
    local attributes = {}
    local seen = {}
    while true do
        skip_space(s)
        local c = char_at(s)
        if at_end(s) then
            fail(s, s.pos, "unterminated element <" .. name .. ">")
        end
        if c == "/" and char_at(s, s.pos + 1) == ">" then
            return attributes, true
        end
        if c == ">" then
            s.pos = s.pos + 1
            return attributes, false
        end
        if c == "{" then
            fail(s, s.pos, "spread attributes are not in the spec subset")
        end
        local at = s.pos
        local attribute = read_word(s)
        if not attribute then
            fail(s, s.pos, "expected an attribute name, found '" .. c .. "'")
        end
        if seen[attribute] then
            fail(s, at, "duplicate attribute '" .. attribute .. "'")
        end
        seen[attribute] = true
        skip_space(s)
        local value
        if char_at(s) == "=" then
            s.pos = s.pos + 1
            skip_space(s)
            local quote = char_at(s)
            if quote == '"' or quote == "'" then
                value = node("string", s, s.pos, {value = read_string(s)})
            elseif quote == "{" then
                value = read_braced(s)
            elseif quote == "<" then
                fail(s, s.pos, "JSX as an attribute value is not in the spec subset")
            else
                fail(s, s.pos, "expected a value after '=', found '" .. quote .. "'")
            end
        else
            value = node("bool", s, at, {value = true, shorthand = true})
        end
        table.insert(attributes, node("attribute", s, at, {name = attribute, value = value}))
    end
end

function read_children(s, name)
    local children = {}
    while true do
        if at_end(s) then
            fail(s, s.pos, "unterminated element <" .. name .. ">")
        end
        local pair = s.text:sub(s.pos, s.pos + 1)
        local c = char_at(s)
        if pair == "</" then
            local at = s.pos
            s.pos = s.pos + 2
            skip_space(s)
            local closing = read_name(s, "a closing element name")
            skip_space(s)
            if char_at(s) ~= ">" then
                fail(s, s.pos, "expected '>' to close </" .. closing .. ">")
            end
            s.pos = s.pos + 1
            if closing ~= name then
                fail(s, at, "closing tag </" .. closing .. "> does not match <" .. name .. ">")
            end
            return children
        elseif c == "<" then
            if char_at(s, s.pos + 1) == ">" then
                fail(s, s.pos, "fragments are not in the spec subset")
            end
            table.insert(children, read_element(s))
        elseif c == "{" then
            local at = s.pos
            table.insert(children, node("expression", s, at, {value = read_braced(s)}))
        else
            local at = s.pos
            local stop = s.pos
            while stop <= #s.text and not s.text:sub(stop, stop):match("[<{]") do
                stop = stop + 1
            end
            local raw = s.text:sub(s.pos, stop - 1)
            s.pos = stop
            local trimmed = raw:match("^%s*(.-)%s*$")
            if trimmed ~= "" then
                table.insert(children, node("text", s, at, {value = trimmed}))
            end
        end
    end
end

function read_element(s)
    local start = s.pos
    s.pos = s.pos + 1
    if char_at(s) == ">" then
        fail(s, start, "fragments are not in the spec subset")
    end
    local name = read_name(s, "an element name")
    local next_char = char_at(s)
    if next_char == "." then
        fail(s, s.pos, "member element names are not in the spec subset")
    elseif next_char == ":" then
        fail(s, s.pos, "namespaced element names are not in the spec subset")
    end
    local attributes, closed = read_attributes(s, name)
    local children = {}
    if not closed then
        children = read_children(s, name)
    else
        s.pos = s.pos + 2
    end
    return node("element", s, start, {name = name, attributes = attributes, children = children})
end

function expect_word(s, word)
    skip_space(s)
    local found = read_word(s)
    if found ~= word then
        fail(s, s.pos, "expected '" .. word .. "'" .. (found and (", found '" .. found .. "'") or ""))
    end
end

function expect_char(s, c)
    skip_space(s)
    if char_at(s) ~= c then
        fail(s, s.pos, "expected '" .. c .. "', found '" .. char_at(s) .. "'")
    end
    s.pos = s.pos + 1
end

function read_import(s)
    local start = s.pos - #"import"
    skip_space(s)
    local names = {}
    local kind = read_word(s)
    if kind == "type" then
        skip_space(s)
    elseif kind then
        fail(s, start, "default imports are not in the spec subset; import names in braces")
    end
    expect_char(s, "{")
    while true do
        skip_space(s)
        if char_at(s) == "}" then
            s.pos = s.pos + 1
            break
        end
        local at = s.pos
        local name = read_name(s, "an imported name")
        skip_space(s)
        if s.text:match("^as%f[^%w_]", s.pos) then
            fail(s, at, "renamed imports are not in the spec subset")
        end
        table.insert(names, name)
        skip_space(s)
        if char_at(s) == "," then
            s.pos = s.pos + 1
        elseif char_at(s) ~= "}" then
            fail(s, s.pos, "expected ',' or '}' in an import, found '" .. char_at(s) .. "'")
        end
    end
    expect_word(s, "from")
    skip_space(s)
    if char_at(s) ~= '"' and char_at(s) ~= "'" then
        fail(s, s.pos, "expected the module name after 'from'")
    end
    local from = read_string(s)
    expect_char(s, ";")
    local line, column = locate(s, start)
    return {names = names, from = from, line = line, col = column}
end

function read_contract(s, module)
    local start = s.pos
    local name = read_name(s, "the contract name")
    if name ~= "contract" then
        fail(s, start, "only one constant, named contract, is in the spec subset")
    end
    skip_space(s)
    if char_at(s) == ":" then
        s.pos = s.pos + 1
        skip_space(s)
        read_name(s, "the contract type")
        skip_space(s)
    end
    expect_char(s, "=")
    s.allow_paths = false
    local value = read_value(s)
    if value.kind ~= "object" then
        fail(s, start, "the contract must be an object literal")
    end
    expect_char(s, ";")
    module.contract = value
end

function read_default(s, module)
    skip_space(s)
    local parenthesised = char_at(s) == "("
    if parenthesised then
        s.pos = s.pos + 1
        skip_space(s)
    end
    if char_at(s) ~= "<" then
        fail(s, s.pos, "the default export must be a JSX element")
    end
    s.allow_paths = true
    module.root = read_element(s)
    s.allow_paths = false
    skip_space(s)
    if parenthesised then
        expect_char(s, ")")
    end
    skip_space(s)
    if char_at(s) == ";" then
        s.pos = s.pos + 1
    end
end

function parse_module(text, file)
    local s = new_scanner(text, file)
    local module = {file = file, imports = {}}
    while true do
        skip_space(s)
        if at_end(s) then
            break
        end
        local at = s.pos
        local word = read_word(s)
        if word == "import" then
            table.insert(module.imports, read_import(s))
        elseif word == "export" then
            skip_space(s)
            local keyword = read_word(s)
            if keyword == "const" then
                skip_space(s)
                read_contract(s, module)
            elseif keyword == "default" then
                read_default(s, module)
            else
                fail(s, at, "'export " .. (keyword or "") .. "' is not in the spec subset; a module exports one contract and one default element")
            end
        else
            fail(s, at, "top-level " .. (word and ("'" .. word .. "'") or ("'" .. char_at(s) .. "'")) .. " is not in the spec subset; a module holds imports, one contract and one default export")
        end
    end
    if not module.contract then
        fail(s, s.pos, "missing 'export const contract'")
    end
    if not module.root then
        fail(s, s.pos, "missing 'export default' element")
    end
    return module
end

function parse_styles(text, file)
    local s = new_scanner(text, file)
    s.allow_paths = true
    local module = {file = file, imports = {}}
    while true do
        skip_space(s)
        if at_end(s) then
            break
        end
        local at = s.pos
        local word = read_word(s)
        if word == "import" then
            table.insert(module.imports, read_import(s))
        elseif word == "export" then
            expect_word(s, "const")
            skip_space(s)
            local name = read_name(s, "tokens or styles")
            expect_char(s, "=")
            if name == "tokens" then
                module.tokens = read_value(s)
            elseif name == "styles" then
                expect_word(s, "StyleSheet")
                expect_char(s, ".")
                expect_word(s, "create")
                expect_char(s, "(")
                module.styles = read_value(s)
                expect_char(s, ")")
            else
                fail(s, at, "'" .. name .. "' is not exported by a style file; a style file exports tokens and styles")
            end
            expect_char(s, ";")
        else
            fail(s, at, "top-level " .. (word and ("'" .. word .. "'") or ("'" .. char_at(s) .. "'")) .. " is not in the style subset; a style file holds imports, tokens and styles")
        end
    end
    if module.tokens and module.tokens.kind ~= "object" then
        fail(s, s.pos, "tokens is an object literal")
    end
    if not module.styles or module.styles.kind ~= "object" then
        fail(s, s.pos, "missing 'export const styles = StyleSheet.create({...})' with an object literal")
    end
    return module
end

function parse_literal(text, file)
    local s = new_scanner(text, file)
    local value = read_value(s)
    skip_space(s)
    if not at_end(s) then
        fail(s, s.pos, "unexpected '" .. char_at(s) .. "' after the value")
    end
    return value
end

function read_literal_file(file)
    return parse_literal(io.readfile(file), file)
end

function sorted_keys(map)
    local keys = {}
    for _, key in ipairs(table.keys(map)) do
        table.insert(keys, key)
    end
    table.sort(keys)
    return keys
end

function plain(value)
    if value.kind == "string" or value.kind == "number" or value.kind == "bool" then
        return value.value
    elseif value.kind == "null" then
        return nil
    elseif value.kind == "array" then
        local list = {}
        for _, item in ipairs(value.items) do
            table.insert(list, plain(item))
        end
        return list
    elseif value.kind == "object" then
        local map = {}
        for _, entry in ipairs(value.entries) do
            map[entry.key] = plain(entry.value)
        end
        return map
    end
    return nil
end
