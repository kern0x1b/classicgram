local cache = {}
local decoded = {}
local decoded_count = 0

local byte, char = string.byte, string.char

local function sequence(s, i, c)
    if c < 0x80 then
        return c, 1
    end
    local need, value
    if c >= 0xC2 and c <= 0xDF then
        need, value = 1, c & 0x1F
    elseif c >= 0xE0 and c <= 0xEF then
        need, value = 2, c & 0x0F
    elseif c >= 0xF0 and c <= 0xF4 then
        need, value = 3, c & 0x07
    else
        return 0xFFFD, 1
    end
    for k = 1, need do
        local b = byte(s, i + k)
        if not b or b < 0x80 or b > 0xBF then
            return 0xFFFD, 1
        end
        value = (value << 6) | (b & 0x3F)
    end
    return value, need + 1
end

function decode(s)
    local hit = decoded[s]
    if hit then
        return hit
    end
    local cps, n, i, len = {}, 0, 1, #s
    while i <= len do
        local c = byte(s, i)
        n = n + 1
        local cp, width = sequence(s, i, c)
        cps[n] = cp
        i = i + width
    end
    if decoded_count >= 32 then
        decoded, decoded_count = {}, 0
    end
    decoded_count = decoded_count + 1
    hit = {cps = cps, n = n, text = s, ascii = n == len}
    decoded[s] = hit
    return hit
end

function encode(cps, from, to)
    local parts = {}
    local i = from
    while i <= to do
        local j = math.min(to, i + 3999)
        parts[#parts + 1] = utf8.char(table.unpack(cps, i, j))
        i = j + 1
    end
    return table.concat(parts)
end

function slice(s, a, b)
    local hit = decode(s)
    b = math.min(b, hit.n)
    if hit.ascii then
        return string.sub(s, a + 1, b)
    end
    return encode(hit.cps, a + 1, b)
end

function length(s)
    return decode(s).n
end

function line_at(s, offset)
    local hit = decode(s)
    if not hit.newlines then
        local lines = {}
        for index = 1, hit.n do
            if hit.cps[index] == 10 then
                lines[#lines + 1] = index
            end
        end
        hit.newlines = lines
    end
    local lines = hit.newlines
    local low, high = 0, #lines
    while low < high do
        local mid = (low + high + 1) // 2
        if lines[mid] <= offset then
            low = mid
        else
            high = mid - 1
        end
    end
    return low + 1
end

local function space(c)
    return c == 32 or (c >= 9 and c <= 13) or (c >= 28 and c <= 31) or c == 133 or c == 160
        or c == 5760 or (c >= 8192 and c <= 8202) or c == 8232 or c == 8233 or c == 8239
        or c == 8287 or c == 12288
end

local function letter(c)
    return c == 170 or c == 181 or c == 186 or (c >= 192 and c <= 0x2FF and c ~= 215 and c ~= 247)
        or (c >= 0x370 and c <= 0x1FFF) or (c >= 0x3040 and c <= 0x9FFF) or (c >= 0xAC00 and c <= 0xD7A3)
        or (c >= 0xF900 and c <= 0xFDFF) or (c >= 0xFE70 and c <= 0xFEFC) or (c >= 0xFF21 and c <= 0xFF5A)
end

local function word(c)
    if c < 128 then
        return (c >= 48 and c <= 57) or (c >= 65 and c <= 90) or (c >= 97 and c <= 122) or c == 95
    end
    return letter(c)
end

local function digit(c)
    return c >= 48 and c <= 57
end

local CLASS = {
    w = word, W = function(c) return not word(c) end,
    s = space, S = function(c) return not space(c) end,
    d = digit, D = function(c) return not digit(c) end,
}

local ESCAPED_CHAR = {n = 10, t = 9, r = 13, f = 12, v = 11}

local function fail(message)
    error("regex: " .. message, 0)
end

local function peek(P, ahead)
    local at = P.pos + (ahead or 0)
    return P.pat:sub(at, at)
end

local function take(P)
    local c = P.pat:sub(P.pos, P.pos)
    if c == "" then
        fail("unexpected end of pattern " .. P.pat)
    end
    P.pos = P.pos + 1
    return c
end

local function escaped_code(c)
    return ESCAPED_CHAR[c] or byte(c)
end

local function class_hits(items, c)
    for _, item in ipairs(items) do
        if item.class then
            if CLASS[item.class](c) then
                return true
            end
        elseif c >= item.lo and c <= item.hi then
            return true
        end
    end
    return false
end

local function parse_class(P)
    local negate = peek(P) == "^"
    if negate then
        P.pos = P.pos + 1
    end
    local items = {}
    local first = true
    while true do
        local c = take(P)
        if c == "]" and not first then
            break
        end
        first = false
        local lo
        if c == "\\" then
            local e = take(P)
            if CLASS[e] then
                items[#items + 1] = {class = e}
            else
                lo = escaped_code(e)
            end
        else
            lo = byte(c)
        end
        if lo then
            local hi = lo
            if peek(P) == "-" and peek(P, 1) ~= "]" then
                P.pos = P.pos + 1
                local h = take(P)
                hi = h == "\\" and escaped_code(take(P)) or byte(h)
            end
            items[#items + 1] = {lo = lo, hi = hi}
        end
    end
    local ascii = {}
    for c = 0, 127 do
        ascii[c] = class_hits(items, c) ~= negate
    end
    return {kind = "set", test = function(c)
        if c < 128 then
            return ascii[c]
        end
        return class_hits(items, c) ~= negate
    end}
end

local function quantifier(P)
    local c = peek(P)
    if c == "*" then
        P.pos = P.pos + 1
        return 0, nil
    elseif c == "+" then
        P.pos = P.pos + 1
        return 1, nil
    elseif c == "?" then
        P.pos = P.pos + 1
        return 0, 1
    elseif c == "{" then
        local body, after = P.pat:match("^{([%d,]*)}()", P.pos)
        if not body then
            return nil
        end
        local low, comma, high = body:match("^(%d*)(,?)(%d*)$")
        if not low or (comma == "" and high ~= "") or (comma == "" and low == "") then
            return nil
        end
        P.pos = after
        if comma == "" then
            return tonumber(low), tonumber(low)
        end
        return tonumber(low) or 0, tonumber(high)
    end
    return nil
end

local parse_alt

local function escape_node(P, e)
    if CLASS[e] then
        return {kind = "set", test = CLASS[e]}
    elseif e == "b" then
        return {kind = "wordb", negate = false}
    elseif e == "B" then
        return {kind = "wordb", negate = true}
    end
    local code = escaped_code(e)
    return {kind = "set", test = function(c) return c == code end}
end

local function parse_group(P)
    local kind, negate = "group", false
    if peek(P, 0) == "?" then
        local tag = P.pat:match("^%?(<?[=!:])", P.pos)
        if not tag then
            fail("unsupported group in " .. P.pat)
        end
        P.pos = P.pos + 1 + #tag
        if tag == ":" then
            kind = "plain"
        elseif tag == "=" or tag == "!" then
            kind, negate = "ahead", tag == "!"
        else
            kind, negate = "behind", tag == "<!"
        end
    end
    local index
    if kind == "group" then
        P.groups = P.groups + 1
        index = P.groups
    end
    local inner = parse_alt(P)
    if take(P) ~= ")" then
        fail("unclosed group in " .. P.pat)
    end
    if kind == "plain" then
        return inner
    elseif kind == "group" then
        return {kind = "group", index = index, node = inner}
    end
    return {kind = kind, negate = negate, node = inner}
end

local function parse_atom(P)
    local c = take(P)
    if c == "(" then
        return parse_group(P)
    elseif c == "[" then
        return parse_class(P)
    elseif c == "." then
        return {kind = "set", test = P.dotall and function() return true end or function(x) return x ~= 10 end}
    elseif c == "^" then
        return {kind = "bol"}
    elseif c == "$" then
        return {kind = "eol"}
    elseif c == "\\" then
        return escape_node(P, take(P))
    end
    local code = byte(c)
    return {kind = "set", test = function(x) return x == code end}
end

local function parse_seq(P)
    local items = {}
    while P.pos <= #P.pat do
        local c = peek(P)
        if c == "|" or c == ")" then
            break
        end
        local atom = parse_atom(P)
        local low, high = quantifier(P)
        if low then
            local lazy = peek(P) == "?"
            if lazy then
                P.pos = P.pos + 1
            end
            atom = {kind = "rep", node = atom, min = low, max = high, lazy = lazy}
        end
        items[#items + 1] = atom
    end
    return {kind = "seq", items = items}
end

function parse_alt(P)
    local alts = {parse_seq(P)}
    while peek(P) == "|" do
        P.pos = P.pos + 1
        alts[#alts + 1] = parse_seq(P)
    end
    if #alts == 1 then
        return alts[1]
    end
    return {kind = "alt", items = alts}
end

local function width(node)
    if node.kind == "set" then
        return 1
    elseif node.kind == "seq" then
        local total = 0
        for _, item in ipairs(node.items) do
            total = total + width(item)
        end
        return total
    elseif node.kind == "alt" then
        local first = width(node.items[1])
        for _, item in ipairs(node.items) do
            if width(item) ~= first then
                fail("lookbehind needs one width")
            end
        end
        return first
    elseif node.kind == "group" then
        return width(node.node)
    elseif node.kind == "rep" then
        if node.min ~= node.max then
            fail("lookbehind needs one width")
        end
        return node.min * width(node.node)
    elseif node.kind == "ahead" or node.kind == "behind" or node.kind == "bol" or node.kind == "eol" or node.kind == "wordb" then
        return 0
    end
    fail("lookbehind needs one width")
end

local ZERO_WIDTH = {bol = true, eol = true, wordb = true, ahead = true, behind = true}

local function first_test(node)
    if node.kind == "set" then
        return node.test
    elseif node.kind == "seq" then
        for _, item in ipairs(node.items) do
            if not ZERO_WIDTH[item.kind] then
                return first_test(item)
            end
        end
        return nil
    elseif node.kind == "group" then
        return first_test(node.node)
    elseif node.kind == "rep" and node.min >= 1 then
        return first_test(node.node)
    end
    return nil
end

local function seq(fns)
    local count = #fns
    if count == 0 then
        return function(i, k) return k(i) end
    end
    local f = fns[count]
    for index = count - 1, 1, -1 do
        local a, b = fns[index], f
        f = function(i, k)
            return a(i, function(j) return b(j, k) end)
        end
    end
    return f
end

local function alt(fns)
    return function(i, k)
        for _, f in ipairs(fns) do
            if f(i, k) then
                return true
            end
        end
        return false
    end
end

local function rep_single(st, test, low, high, lazy)
    if lazy then
        return function(i, k)
            local cps, n, j, count = st.cps, st.n, i, 0
            while count < low do
                if j > n or not test(cps[j]) then
                    return false
                end
                j, count = j + 1, count + 1
            end
            while true do
                if k(j) then
                    return true
                end
                if (high and count >= high) or j > n or not test(cps[j]) then
                    return false
                end
                j, count = j + 1, count + 1
            end
        end
    end
    return function(i, k)
        local cps, n, j = st.cps, st.n, i
        local limit = high and math.min(n + 1, i + high) or n + 1
        while j < limit and test(cps[j]) do
            j = j + 1
        end
        while j - i >= low do
            if k(j) then
                return true
            end
            j = j - 1
        end
        return false
    end
end

local function rep_general(inner, low, high, lazy)
    local go
    go = function(i, count, k)
        if lazy then
            if count >= low and k(i) then
                return true
            end
            if high and count >= high then
                return false
            end
            return inner(i, function(j)
                if j == i and count >= low then
                    return false
                end
                return go(j, count + 1, k)
            end)
        end
        if not high or count < high then
            if inner(i, function(j)
                if j == i and count >= low then
                    return false
                end
                return go(j, count + 1, k)
            end) then
                return true
            end
        end
        return count >= low and k(i)
    end
    return function(i, k)
        return go(i, 0, k)
    end
end

local function compile_node(node, st)
    local kind = node.kind
    if kind == "set" then
        local test = node.test
        return function(i, k)
            if i <= st.n and test(st.cps[i]) then
                return k(i + 1)
            end
            return false
        end
    elseif kind == "seq" then
        local fns = {}
        for index, item in ipairs(node.items) do
            fns[index] = compile_node(item, st)
        end
        return seq(fns)
    elseif kind == "alt" then
        local fns = {}
        for index, item in ipairs(node.items) do
            fns[index] = compile_node(item, st)
        end
        return alt(fns)
    elseif kind == "group" then
        local inner = compile_node(node.node, st)
        local a, b = 2 * node.index - 1, 2 * node.index
        return function(i, k)
            return inner(i, function(j)
                local caps = st.caps
                local ps, pe = caps[a], caps[b]
                caps[a], caps[b] = i, j
                if k(j) then
                    return true
                end
                caps[a], caps[b] = ps, pe
                return false
            end)
        end
    elseif kind == "rep" then
        if node.node.kind == "set" then
            return rep_single(st, node.node.test, node.min, node.max, node.lazy)
        end
        return rep_general(compile_node(node.node, st), node.min, node.max, node.lazy)
    elseif kind == "bol" then
        return function(i, k)
            if i == 1 or (st.multi and st.cps[i - 1] == 10) then
                return k(i)
            end
            return false
        end
    elseif kind == "eol" then
        return function(i, k)
            local n = st.n
            if i == n + 1 or (st.multi and st.cps[i] == 10) or (not st.multi and i == n and st.cps[n] == 10) then
                return k(i)
            end
            return false
        end
    elseif kind == "wordb" then
        local negate = node.negate
        return function(i, k)
            local before = i > 1 and word(st.cps[i - 1]) or false
            local after = i <= st.n and word(st.cps[i]) or false
            if (before ~= after) ~= negate then
                return k(i)
            end
            return false
        end
    elseif kind == "ahead" then
        local inner = compile_node(node.node, st)
        local negate = node.negate
        return function(i, k)
            local hit = inner(i, function() return true end)
            if hit ~= negate then
                return k(i)
            end
            return false
        end
    elseif kind == "behind" then
        local inner = compile_node(node.node, st)
        local negate, w = node.negate, width(node.node)
        return function(i, k)
            local hit = i - w >= 1 and inner(i - w, function(j) return j == i end)
            if hit ~= negate then
                return k(i)
            end
            return false
        end
    end
    fail("unknown node " .. tostring(kind))
end

local function compiled(pattern, flags)
    local key = flags .. "\0" .. pattern
    local prog = cache[key]
    if prog then
        return prog
    end
    local P = {pat = pattern, pos = 1, groups = 0, dotall = flags:find("s", 1, true) ~= nil}
    local tree = parse_alt(P)
    if P.pos <= #pattern then
        fail("unbalanced parenthesis in " .. pattern)
    end
    local st = {multi = flags:find("m", 1, true) ~= nil}
    local stop
    local accept = function(j)
        stop = j
        return true
    end
    prog = {
        st = st,
        groups = P.groups,
        first = first_test(tree),
        run = compile_node(tree, st),
        accept = accept,
        stop = function() return stop end,
    }
    cache[key] = prog
    return prog
end

local function exec(pattern, text, from, flags, anchored)
    local prog = compiled(pattern, flags or "")
    local hit = decode(text)
    local st = prog.st
    st.cps, st.n, st.caps = hit.cps, hit.n, {}
    local last = anchored and from or hit.n + 1
    for start = from, last do
        if not prog.first or (start <= hit.n and prog.first(hit.cps[start])) then
            if prog.run(start, prog.accept) then
                return {start = start - 1, stop = prog.stop() - 1, text = text, caps = st.caps, groups = prog.groups}
            end
        end
    end
    return nil
end

function search(pattern, text, flags, from)
    return exec(pattern, text, (from or 0) + 1, flags, false)
end

function match(pattern, text, flags)
    return exec(pattern, text, 1, flags, true)
end

function group(m, n)
    if n == 0 then
        return slice(m.text, m.start, m.stop)
    end
    local a, b = m.caps[2 * n - 1], m.caps[2 * n]
    if not a then
        return nil
    end
    return slice(m.text, a - 1, b - 1)
end

function finditer(pattern, text, flags)
    local found = {}
    local from = 0
    while from <= length(text) do
        local m = search(pattern, text, flags, from)
        if not m then
            break
        end
        found[#found + 1] = m
        from = m.stop > m.start and m.stop or m.stop + 1
    end
    return found
end

function findall(pattern, text, flags)
    local out = {}
    local groups = compiled(pattern, flags or "").groups
    if groups > 1 then
        fail("findall with more than one group is not used")
    end
    for _, m in ipairs(finditer(pattern, text, flags)) do
        out[#out + 1] = group(m, groups)
    end
    return out
end

function sub(pattern, text, replacement, flags)
    local hit = decode(text)
    local out, pos = {}, 0
    local repl = decode(replacement)
    for _, m in ipairs(finditer(pattern, text, flags)) do
        out[#out + 1] = encode(hit.cps, pos + 1, m.start)
        out[#out + 1] = encode(repl.cps, 1, repl.n)
        pos = m.stop
    end
    out[#out + 1] = encode(hit.cps, pos + 1, hit.n)
    return table.concat(out)
end
