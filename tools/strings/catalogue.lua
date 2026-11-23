local specifiers = import("specifiers", {rootdir = os.scriptdir()})
local strings_file = import("strings_file", {rootdir = os.scriptdir()})
local byte_less = import("lib.text", {rootdir = path.join(os.scriptdir(), "..")}).byte_less

local PLURAL_SUFFIXES = {"_1", "_any"}

local function plural_base(key)
    for _, suffix in ipairs(PLURAL_SUFFIXES) do
        if key:sub(-#suffix) == suffix then
            return key:sub(1, #key - #suffix)
        end
    end
    return nil
end

function accessor_name(key, prefix)
    local name = key:gsub("%.", "_")
    return (prefix or "TGStr_") .. name
end

function build(parsed)
    local values = parsed.values
    local problems = {}
    local function problem(key, message)
        problems[#problems + 1] = string.format("%s: %s", key, message)
    end

    local families, members = {}, {}
    for key in pairs(values) do
        local base = plural_base(key)
        if base then
            if values[base .. "_1"] == nil or values[base .. "_any"] == nil then
                problem(key, "a plural form needs both " .. base .. "_1 and " .. base .. "_any")
            end
            members[key] = base
            families[base] = true
        end
    end

    local keys = {}
    for key in pairs(values) do
        keys[#keys + 1] = key
    end
    for base in pairs(families) do
        if values[base] == nil then
            keys[#keys + 1] = base
        else
            problem(base, "a plural family cannot also have text of its own")
        end
    end
    table.sort(keys, byte_less)

    local by_key, names = {}, {}
    for _, key in ipairs(keys) do
        local info
        if members[key] then
            info = {kind = "member", base = members[key]}
            local specs, reason = specifiers.parse(values[key])
            if not specs or not specifiers.counts_only(specs) then
                local detail = reason and (": " .. reason) or ""
                problem(key, "a plural form may only hold the count (%d, %i, %u or %@ with a length)" .. detail)
            end
        elseif families[key] then
            info = {kind = "plural", name = accessor_name(key)}
        else
            info = {kind = "plain", name = accessor_name(key), types = {}}
            if values[key]:find("%", 1, true) then
                info.kind = "format"
                local specs, reason = specifiers.parse(values[key])
                if not specs then
                    problem(key, reason)
                else
                    local types, argument_problem = specifiers.arguments(specs)
                    if not types then
                        problem(key, argument_problem)
                    else
                        info.types = types
                    end
                end
                info.format_name = accessor_name(key, "TGStrFormat_")
            end
        end
        for _, name in ipairs({info.name, info.format_name}) do
            if names[name] then
                problem(key, "accessor " .. name .. " is also the accessor of " .. names[name])
            end
            names[name] = key
        end
        by_key[key] = info
    end

    return {
        values = values,
        keys = keys,
        by_key = by_key,
        problems = problems,
    }
end
