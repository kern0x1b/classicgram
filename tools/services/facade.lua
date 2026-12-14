local FOUNDATION_PREFIXES = {NS = true, UI = true, CG = true, CF = true}

local function plain(text)
    local t = text:gsub("_Nullable", ""):gsub("_Nonnull", ""):gsub("_Null_unspecified", "")
    t = t:gsub("%f[%w]nullable%f[%W]", ""):gsub("%f[%w]nonnull%f[%W]", "")
    t = t:gsub("%s+", " "):gsub("%s*%*%s*", " *"):gsub("%(%s", "("):gsub("%s%)", ")")
    return (t:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function count(text, pattern)
    local _, n = text:gsub(pattern, "")
    return n
end

local function any(set)
    for _ in pairs(set) do return true end
    return false
end

local function keywords(selector)
    local kws = {}
    for kw in selector:gmatch("(%w+):") do kws[#kws + 1] = kw end
    return kws
end

local function well_formed(selector)
    return selector:match("^%w+$") ~= nil or (selector:find(":", 1, true) ~= nil and selector:gsub("%w+:", "") == "")
end

local function declarations(text)
    local padded = "\n" .. text
    local found = {}
    for at in padded:gmatch("()\n%s*[%-%+]%s*%(") do
        local from = padded:find("[%-%+]", at + 1)
        local stop = padded:find("[;{]", from)
        found[#found + 1] = {at = from, line = count(padded:sub(1, from), "\n"), text = padded:sub(from, stop - 1)}
    end
    for at in padded:gmatch("()\n%s*@property") do
        local from = padded:find("@property", at, true)
        local stop = padded:find(";", from, true)
        found[#found + 1] = {at = from, line = count(padded:sub(1, from), "\n"), text = padded:sub(from, stop), property = true}
    end
    table.sort(found, function (a, b) return a.at < b.at end)
    return found
end

local function parse_signature(sig)
    local sign, rest = sig:match("^([%+%-])%s*(.*)$")
    if not sign then return nil end
    local ret, after = rest:match("^(%b())%s*(.*)$")
    if not ret then return nil end
    local colons = count(after, ":")
    local params = {}
    if colons > 0 then
        for kw, typ, name in after:gmatch("(%w*):%s*(%b())%s*(%w+)") do
            params[#params + 1] = {kw = kw, type = plain(typ:sub(2, -2)), name = name}
        end
        if #params ~= colons then return nil end
        local parts = {}
        for i, p in ipairs(params) do parts[i] = p.kw .. ":" end
        return {sign = sign, ret = plain(ret:sub(2, -2)), selector = table.concat(parts), params = params}
    end
    local name = after:match("^(%w+)$")
    if not name then return nil end
    return {sign = sign, ret = plain(ret:sub(2, -2)), selector = name, params = params}
end

local function parse_property(text)
    local body = text:match("^@property%s*(.*);$")
    if not body then return nil end
    local attrs = body:match("^%((.-)%)") or ""
    body = body:gsub("^%b()%s*", "")
    local typ, name = body:match("^(.-)%s*(%w+)$")
    if not name then return nil end
    return {
        sign = "-",
        ret = plain(typ),
        selector = name,
        params = {},
        property = true,
        readonly = attrs:find("readonly", 1, true) ~= nil,
        custom_getter = attrs:find("getter=", 1, true) ~= nil,
    }
end

local function signature_key(d)
    local types = {}
    for i, p in ipairs(d.params) do types[i] = p.type end
    return d.sign .. d.ret .. table.concat(types, ",")
end

function client_api(files)
    table.sort(files, function (a, b) return a.path < b.path end)
    local api = {}
    for _, file in ipairs(files) do
        for _, decl in ipairs(declarations(file.text)) do
            local parsed
            if decl.property then
                parsed = parse_property(decl.text)
            else
                parsed = parse_signature(plain(decl.text))
            end
            if parsed then
                parsed.file = file.path
                parsed.line = decl.line
                local known = api[parsed.selector]
                if not known then
                    api[parsed.selector] = parsed
                elseif signature_key(known) ~= signature_key(parsed) then
                    known.ambiguous = true
                end
            end
        end
    end
    return api
end

local function resolve_entry(class, index, entry, api)
    local name = type(entry) == "string" and entry or entry[1]
    local opts = type(entry) == "table" and entry or {}
    local where = "services/" .. class .. ".lua entry " .. index .. " (" .. name .. ")"
    local client = api[name]
    if not client then
        return nil, where .. ": TGClient declares no selector " .. name
    end
    if client.ambiguous then
        return nil, where .. ": TGClient declares " .. name .. " with different signatures"
    end
    local pins = opts.pin or {}
    if opts.writable then
        if not client.property then return nil, where .. ": writable needs a property, " .. name .. " is a method" end
        if client.readonly then return nil, where .. ": writable needs a read-write property, " .. name .. " is read-only" end
        if client.custom_getter then return nil, where .. ": writable cannot derive the setter of " .. name .. " with a custom getter" end
        if opts.as or any(pins) then return nil, where .. ": writable takes neither pin nor as" end
    end
    local known = {}
    for _, p in ipairs(client.params) do known[p.kw] = true end
    for kw in pairs(pins) do
        if not known[kw] then return nil, where .. ": pin " .. kw .. " is not a keyword of " .. name end
    end
    local params, args = {}, {}
    for _, p in ipairs(client.params) do
        if pins[p.kw] then
            args[#args + 1] = {kw = p.kw, value = pins[p.kw]}
        else
            params[#params + 1] = p
            args[#args + 1] = {kw = p.kw, value = p.name}
        end
    end
    local public = opts.as
    if not public and any(pins) then
        if #params == 0 then return nil, where .. ": every argument is pinned, name the public selector with as" end
        local parts = {}
        for i, p in ipairs(params) do parts[i] = p.kw .. ":" end
        public = table.concat(parts)
    end
    public = public or client.selector
    if not well_formed(public) or #keywords(public) ~= #params then
        return nil, where .. ": public selector " .. public .. " does not take " .. #params .. " argument(s)"
    end
    local kws = keywords(public)
    local method = {
        sign = "+",
        selector = public,
        ret = client.ret,
        params = {},
        args = args,
        call = client.selector,
        receiver = client.sign == "+" and "TGClient" or "[TGClient shared]",
        file = client.file,
    }
    for i, p in ipairs(params) do
        method.params[i] = {kw = kws[i], type = p.type, name = p.name}
    end
    if not opts.writable then return {method} end
    local cap = client.selector:sub(1, 1):upper() .. client.selector:sub(2)
    local setter = {
        sign = "+",
        selector = "set" .. cap .. ":",
        ret = "void",
        params = {{kw = "set" .. cap, type = client.ret, name = "value"}},
        args = {},
        call = client.selector,
        receiver = "[TGClient shared]",
        assign = true,
        file = client.file,
    }
    return {method, setter}
end

function resolve(class, entries, api)
    local methods, seen = {}, {}
    for index, entry in ipairs(entries) do
        local found, problem = resolve_entry(class, index, entry, api)
        if not found then return nil, problem end
        for _, method in ipairs(found) do
            if seen[method.selector] then
                return nil, "services/" .. class .. ".lua: " .. method.selector .. " is exposed twice"
            end
            seen[method.selector] = true
            methods[#methods + 1] = method
        end
    end
    return methods
end

local function declaration(m)
    local head = "+ (" .. m.ret .. ")"
    if #m.params == 0 then return head .. m.selector end
    local out = {}
    for i, p in ipairs(m.params) do
        out[i] = p.kw .. ":(" .. p.type .. ")" .. p.name
    end
    out[1] = head .. out[1]
    return table.concat(out, "\n\t")
end

local function message(m)
    if #m.args == 0 then return m.call end
    local parts = {}
    for i, a in ipairs(m.args) do parts[i] = a.kw .. ":" .. a.value end
    return table.concat(parts, " ")
end

local function sorted_keys(set)
    local list = {}
    for key in pairs(set) do list[#list + 1] = key end
    table.sort(list)
    return list
end

local function object_types(methods)
    local names = {}
    for _, m in ipairs(methods) do
        local texts = {m.ret}
        for _, p in ipairs(m.params) do texts[#texts + 1] = p.type end
        for _, text in ipairs(texts) do
            for name in text:gmatch("(%u[%w_]*)%s*%*") do
                if not FOUNDATION_PREFIXES[name:sub(1, 2)] then names[name] = true end
            end
        end
    end
    return names
end

function header(class, methods, imports)
    local out = {"#import <Foundation/Foundation.h>", "", "@class " .. class .. ";"}
    for _, name in ipairs(sorted_keys(object_types(methods))) do
        out[#out + 1] = "@class " .. name .. ";"
    end
    for _, file in ipairs(imports) do
        out[#out + 1] = '#import "' .. file .. '"'
    end
    out[#out + 1] = ""
    out[#out + 1] = "@interface " .. class .. " (Facade)"
    out[#out + 1] = ""
    for _, m in ipairs(methods) do
        out[#out + 1] = declaration(m) .. ";"
        out[#out + 1] = ""
    end
    out[#out + 1] = "@end"
    return table.concat(out, "\n") .. "\n"
end

function implementation(class, methods)
    local files = {}
    for _, m in ipairs(methods) do files[m.file:match("[^/]+$")] = true end
    local out = {'#import "TGClient.h"', '#import "' .. class .. '.h"', '#import "' .. class .. '+Facade.h"'}
    for _, file in ipairs(sorted_keys(files)) do
        out[#out + 1] = '#import "' .. file .. '"'
    end
    out[#out + 1] = ""
    out[#out + 1] = "@implementation " .. class .. " (Facade)"
    out[#out + 1] = ""
    for _, m in ipairs(methods) do
        out[#out + 1] = declaration(m) .. " {"
        if m.assign then
            out[#out + 1] = "\t" .. m.receiver .. "." .. m.call .. " = " .. m.params[1].name .. ";"
        else
            local keyword = m.ret == "void" and "" or "return "
            out[#out + 1] = "\t" .. keyword .. "[" .. m.receiver .. " " .. message(m) .. "];"
        end
        out[#out + 1] = "}"
        out[#out + 1] = ""
    end
    out[#out + 1] = "@end"
    return table.concat(out, "\n") .. "\n"
end

function collisions(methods, source, text)
    local taken, problems = {}, {}
    for _, decl in ipairs(declarations(text)) do
        if not decl.property and decl.text:match("^%s*%+") then
            local parsed = parse_signature(plain(decl.text))
            if parsed then
                taken[parsed.selector] = decl.line
            else
                problems[#problems + 1] = source .. ":" .. decl.line .. " class method could not be read, so the facade cannot be checked against it"
            end
        end
    end
    for _, m in ipairs(methods) do
        local line = taken[m.selector]
        if line then
            problems[#problems + 1] = source .. ":" .. line .. " " .. m.selector .. " is generated for the facade and also written by hand"
        end
    end
    return problems
end
