local byte = string.byte
local cache, last_text, last_hit = {}, nil, nil

local function sequence(s, i, c)
    if c < 0x80 then return c, 1 end
    local need = (c >= 0xC2 and c <= 0xDF and 1) or (c >= 0xE0 and c <= 0xEF and 2) or (c >= 0xF0 and c <= 0xF4 and 3)
    if not need then return 0xFFFD, 1 end
    local value = c & (0x3F >> need)
    for k = 1, need do
        local b = byte(s, i + k)
        if not b or b < 0x80 or b > 0xBF then return 0xFFFD, 1 end
        value = (value << 6) | (b & 0x3F)
    end
    return value, need + 1
end

function decode(s)
    if s ~= last_text then
        local cps, n = {}, #s
        if s:find("[\128-\255]") then
            local i = 1
            n = 0
            while i <= #s do
                local cp, width = sequence(s, i, byte(s, i))
                n = n + 1
                cps[n] = cp
                i = i + width
            end
        else
            for i = 1, n, 4096 do table.move({byte(s, i, math.min(i + 4095, n))}, 1, 4096, i, cps) end
        end
        last_text, last_hit = s, {cps = cps, n = n}
    end
    return last_hit
end

function encode(cps, from, to)
    local out = {}
    for i = from, to do out[#out + 1] = utf8.char(cps[i]) end
    return table.concat(out)
end


function slice(s, a, b)
    local hit = decode(s)
    if hit.n == #s then return string.sub(s, a + 1, math.min(b, hit.n)) end
    return encode(hit.cps, a + 1, math.min(b, hit.n))
end

function line_at(s, offset)
    local hit = decode(s)
    if not hit.breaks then
        hit.breaks = {}
        for index = 1, hit.n do if hit.cps[index] == 10 then hit.breaks[#hit.breaks + 1] = index end end
    end
    local line = 1
    for _, index in ipairs(hit.breaks) do if index <= offset then line = line + 1 end end
    return line
end

local function lookup(test)
    local low = {}
    for c = 0, 255 do low[c] = test(c) end
    return function(c) if c < 256 then return low[c] end return test(c) end
end

local function ranges(list)
    return lookup(function(c)
        for _, r in ipairs(list) do if c >= r[1] and c <= r[2] then return true end end
        return false
    end)
end

local function negate(test) return function(c) return not test(c) end end

local WORD = ranges({{48, 57}, {65, 90}, {95, 95}, {97, 122}, {170, 170}, {181, 181}, {186, 186}, {192, 214},
    {216, 246}, {248, 767}, {880, 8191}, {12352, 40959}, {44032, 55203}, {63744, 65023}, {65136, 65276}, {65313, 65370}})
local SPACE = ranges({{9, 13}, {28, 32}, {133, 133}, {160, 160}, {5760, 5760}, {8192, 8202}, {8232, 8233},
    {8239, 8239}, {8287, 8287}, {12288, 12288}})
local DIGIT = ranges({{48, 57}})
local CLASS = {w = WORD, W = negate(WORD), s = SPACE, S = negate(SPACE), d = DIGIT, D = negate(DIGIT)}
local ESCAPED = {n = 10, t = 9, r = 13, f = 12, v = 11}
local GROUP_PREFIXES = {{"?:", "plain"}, {"?!", "neg"}, {"?=", "look"}, {"?<!", "behind"}}

local function escaped(c) return ESCAPED[c] or byte(c) end

local function literal(code) return function(x) return x == code end end

local function first_of(node)
    if node.t == "set" then return node.test end
    if node.t == "cap" then return first_of(node.inner) end
    if node.t == "seq" then
        for _, item in ipairs(node.list) do if item.t ~= "at" and item.t ~= "look" and item.t ~= "behind" then return first_of(item) end end
        return nil
    end
    if node.t == "rep" and node.min >= 1 then return first_of(node.inner) end
    if node.t ~= "alt" then return nil end
    local tests = {}
    for index, alt in ipairs(node.list) do
        tests[index] = first_of(alt)
        if not tests[index] then return nil end
    end
    return function(x)
        for _, test in ipairs(tests) do
            if test(x) then return true end
        end
        return false
    end
end

local function literal_run(root)
    local best, run = "", ""
    for _, node in ipairs(root.t == "seq" and root.list or {root}) do
        run = node.lit and node.lit < 128 and run .. string.char(node.lit) or ""
        if #run > #best then best = run end
    end
    return best
end

local function compile(pattern, flags)
    local st = {multi = flags:find("m", 1, true) ~= nil, dotall = flags:find("s", 1, true) ~= nil, caps = {}}
    local p = {i = 1, groups = 0}
    local alternation, group, run

    local function fail(message) raise("%s", "regex: " .. message .. " in " .. pattern) end

    local function look(offset) local at = p.i + (offset or 0) return pattern:sub(at, at) end

    local function eat(text)
        local hit = pattern:sub(p.i, p.i + #text - 1) == text
        p.i = hit and p.i + #text or p.i
        return hit
    end

    local function take()
        local c = look()
        if c == "" then fail("unexpected end of pattern") end
        p.i = p.i + 1
        return c
    end

    local function class()
        local negated, items, first = eat("^"), {}, true
        while true do
            local c = take()
            if c == "]" and not first then break end
            first = false
            if c == "\\" and CLASS[look()] then
                items[#items + 1] = CLASS[take()]
            else
                local lo = c == "\\" and escaped(take()) or byte(c)
                local hi = lo
                if look() == "-" and look(1) ~= "]" then
                    p.i = p.i + 1
                    local h = take()
                    hi = h == "\\" and escaped(take()) or byte(h)
                end
                items[#items + 1] = function(x) return x >= lo and x <= hi end
            end
        end
        return lookup(function(x)
            for _, item in ipairs(items) do
                if item(x) then return not negated end
            end
            return negated
        end)
    end

    local function quantifier()
        local c = look()
        if c == "*" or c == "+" or c == "?" then
            p.i = p.i + 1
            return c == "+" and 1 or 0, c == "?" and 1 or nil
        end
        local a, b, after = pattern:match("^{(%d+),(%d*)}()", p.i)
        if a then
            p.i = after
            return tonumber(a), tonumber(b)
        end
    end

    local function atom()
        local c = take()
        if c == "(" then return group() end
        if c == "[" then return {t = "set", test = class()} end
        if c == "." then return {t = "set", test = function(x) return st.dotall or x ~= 10 end} end
        if c == "^" then return {t = "at", f = function(i) return i == 1 or (st.multi and st.cps[i - 1] == 10) end} end
        if c == "$" then return {t = "at", f = function(i) local n = st.n return i == n + 1 or (st.multi and st.cps[i] == 10) or (not st.multi and i == n and st.cps[n] == 10) end} end
        if c ~= "\\" then return {t = "set", test = literal(byte(c)), lit = byte(c)} end
        local e = take()
        if e == "b" or e == "B" then
            local negated = e == "B"
            return {t = "at", f = function(i)
                local before = i > 1 and WORD(st.cps[i - 1])
                local after = i <= st.n and WORD(st.cps[i])
                return (before ~= after) ~= negated
            end}
        end
        if CLASS[e] then return {t = "set", test = CLASS[e]} end
        return {t = "set", test = literal(escaped(e)), lit = escaped(e)}
    end

    local function sequence()
        local list = {}
        while p.i <= #pattern and not pattern:find("^[|)]", p.i) do
            local node = atom()
            local low, high = quantifier()
            if low then node = {t = "rep", inner = node, min = low, max = high, lazy = eat("?")} end
            list[#list + 1] = node
        end
        if #list == 1 then return list[1] end
        return {t = "seq", list = list}
    end

    group = function()
        local kind = "cap"
        for _, entry in ipairs(GROUP_PREFIXES) do if eat(entry[1]) then kind = entry[2] break end end
        if kind == "cap" then p.groups = p.groups + 1 end
        local index, inner = p.groups, alternation()
        if not eat(")") then fail("unclosed group") end
        if kind == "plain" then return inner end
        if kind == "cap" then return {t = "cap", n = index, inner = inner} end
        if kind == "look" or kind == "neg" then return {t = "look", neg = kind == "neg", inner = inner} end
        return {t = "behind", neg = true, test = inner.t == "set" and inner.test or fail("lookbehind needs one character")}
    end

    alternation = function()
        local alts = {sequence()}
        while eat("|") do alts[#alts + 1] = sequence() end
        if #alts == 1 then return alts[1] end
        return {t = "alt", list = alts}
    end

    local function fast(node, i, k)
        local test, cps, n, low, high = node.inner.test, st.cps, st.n, node.min, node.max
        if node.lazy then
            local count = 0
            while true do
                if count >= low and k(i + count) then return true end
                if (high and count >= high) or i + count > n or not test(cps[i + count]) then return false end
                count = count + 1
            end
        end
        local m = 0
        while (not high or m < high) and i + m <= n and test(cps[i + m]) do m = m + 1 end
        for count = m, low, -1 do
            if k(i + count) then return true end
        end
        return false
    end

    local function repeated(node, i, count, k)
        local function again()
            return (not node.max or count < node.max) and run(node.inner, i, function(j)
                return not (j == i and count >= node.min) and repeated(node, j, count + 1, k)
            end)
        end
        if node.lazy then return (count >= node.min and k(i)) or again() end
        return again() or (count >= node.min and k(i))
    end

    run = function(node, i, k)
        local t = node.t
        if t == "set" then
            return i <= st.n and node.test(st.cps[i]) and k(i + 1)
        elseif t == "seq" then
            local list = node.list
            local function step(index, j)
                if index > #list then return k(j) end
                return run(list[index], j, function(m) return step(index + 1, m) end)
            end
            return step(1, i)
        elseif t == "alt" then
            for _, alt in ipairs(node.list) do
                if run(alt, i, k) then return true end
            end
            return false
        elseif t == "cap" then
            local a, b = 2 * node.n - 1, 2 * node.n
            return run(node.inner, i, function(j)
                local caps = st.caps
                local ps, pe = caps[a], caps[b]
                caps[a], caps[b] = i, j
                local ok = k(j)
                if not ok then caps[a], caps[b] = ps, pe end
                return ok
            end)
        elseif t == "look" then
            return (not not run(node.inner, i, function() return true end)) ~= node.neg and k(i)
        elseif t == "behind" then
            return (not not (i > 1 and node.test(st.cps[i - 1]))) ~= node.neg and k(i)
        elseif t == "at" then
            return node.f(i) and k(i)
        elseif node.inner.t == "set" then
            return fast(node, i, k)
        end
        return repeated(node, i, 0, k)
    end

    local root = alternation()
    if p.i <= #pattern then fail("unbalanced parenthesis") end
    local needles = {}
    for _, alt in ipairs(root.t == "alt" and root.list or {root}) do needles[#needles + 1] = literal_run(alt) end
    return {st = st, groups = p.groups, first = first_of(root), needles = needles,
        run = function(i, k) return run(root, i, k) end}
end

local function compiled(pattern, flags)
    local key = flags .. "\0" .. pattern
    cache[key] = cache[key] or compile(pattern, flags)
    return cache[key]
end

local function exec(pattern, text, from, flags, anchored)
    local prog = compiled(pattern, flags or "")
    local present = false
    for _, needle in ipairs(prog.needles) do present = present or needle == "" or string.find(text, needle, from, true) ~= nil end
    if not present then return nil end
    local hit = decode(text)
    local st = prog.st
    st.cps, st.n, st.caps = hit.cps, hit.n, {}
    local stop
    local function accept(j) stop = j return true end
    for start = from, anchored and from or hit.n + 1 do
        if (not prog.first or (start <= hit.n and prog.first(hit.cps[start]))) and prog.run(start, accept) then
            return {start = start - 1, stop = stop - 1, text = text, caps = st.caps}
        end
    end
    return nil
end

function search(pattern, text, flags, from) return exec(pattern, text, (from or 0) + 1, flags, false) end

function match(pattern, text, flags) return exec(pattern, text, 1, flags, true) end

function group(m, n)
    if n == 0 then return slice(m.text, m.start, m.stop) end
    local a, b = m.caps[2 * n - 1], m.caps[2 * n]
    return a and slice(m.text, a - 1, b - 1) or nil
end

function finditer(pattern, text, flags)
    local found, from, n = {}, 0, decode(text).n
    while from <= n do
        local m = search(pattern, text, flags, from)
        if not m then break end
        found[#found + 1] = m
        from = m.stop > m.start and m.stop or m.stop + 1
    end
    return found
end

function findall(pattern, text, flags)
    local out, groups = {}, compiled(pattern, flags or "").groups
    for _, m in ipairs(finditer(pattern, text, flags)) do out[#out + 1] = group(m, groups) end
    return out
end
