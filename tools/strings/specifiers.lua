local NUMERIC = {
    d = {"int", "long", "long long"},
    i = {"int", "long", "long long"},
    u = {"unsigned int", "unsigned long", "unsigned long long"},
    o = {"unsigned int", "unsigned long", "unsigned long long"},
    x = {"unsigned int", "unsigned long", "unsigned long long"},
    X = {"unsigned int", "unsigned long", "unsigned long long"},
}

local LENGTH_INDEX = {[""] = 1, h = 1, hh = 1, l = 2, ll = 3, q = 3}

local FLOATING = {f = true, e = true, g = true, E = true, G = true}

local COUNT_CONVERSIONS = {["@"] = true, d = true, i = true, u = true}

local function parse_at(value, percent)
    local index = percent + 1
    local digits = value:match("^(%d+)%$", index)
    local position = nil
    if digits then
        position = tonumber(digits)
        index = index + #digits + 1
    end
    local flags = value:match("^[-+ #0]*", index)
    index = index + #flags
    local width = value:match("^%d*", index)
    index = index + #width
    local precision = ""
    if value:sub(index, index) == "." then
        precision = value:match("^%.%d*", index)
        index = index + #precision
    end
    local length = value:match("^hh", index) or value:match("^ll", index)
        or value:match("^[hlqLzjt]", index) or ""
    index = index + #length
    local conversion = value:sub(index, index)
    if conversion == "" then
        return nil, "a percent sign at the end of the text"
    end
    return {
        index = position,
        flags = flags,
        width = width,
        precision = precision,
        length = length,
        conversion = conversion,
        text = value:sub(percent, index),
        stop = index,
    }
end

local function c_type(spec)
    local conversion, length = spec.conversion, spec.length
    if spec.flags:find("[ +#']") then
        return nil
    end
    if conversion == "@" then
        if spec.length == "" and spec.flags == "" and spec.width == "" and spec.precision == "" then
            return "NSString *"
        end
        return nil
    end
    if FLOATING[conversion] then
        if spec.length == "" or spec.length == "L" then
            return "double"
        end
        return nil
    end
    local family = NUMERIC[conversion]
    if family and LENGTH_INDEX[length] then
        return family[LENGTH_INDEX[length]]
    end
    return nil
end

function parse(value)
    local specs = {}
    local index = 1
    while true do
        local percent = value:find("%", index, true)
        if not percent then
            return specs
        end
        if value:sub(percent + 1, percent + 1) == "%" then
            index = percent + 2
        else
            local spec, problem = parse_at(value, percent)
            if not spec then
                return nil, problem
            end
            spec.type = c_type(spec)
            if not spec.type then
                return nil, "unsupported conversion " .. spec.text
            end
            specs[#specs + 1] = spec
            index = spec.stop + 1
        end
    end
end

function arguments(specs)
    local positional, plain = false, false
    for _, spec in ipairs(specs) do
        if spec.index then
            positional = true
        else
            plain = true
        end
    end
    if positional and plain then
        return nil, "mixes numbered and plain specifiers"
    end
    local types = {}
    if plain then
        for _, spec in ipairs(specs) do
            types[#types + 1] = spec.type
        end
        return types
    end
    local count = 0
    for _, spec in ipairs(specs) do
        if types[spec.index] and types[spec.index] ~= spec.type then
            return nil, string.format("argument %d is used as both %s and %s",
                spec.index, types[spec.index], spec.type)
        end
        types[spec.index] = spec.type
        count = math.max(count, spec.index)
    end
    local list = {}
    for number = 1, count do
        if not types[number] then
            return nil, string.format("argument %d is never used", number)
        end
        list[number] = types[number]
    end
    return list
end

function counts_only(specs)
    for _, spec in ipairs(specs) do
        if spec.index or spec.flags ~= "" or spec.width ~= "" or spec.precision ~= ""
            or not COUNT_CONVERSIONS[spec.conversion] or not spec.type then
            return false, spec.text
        end
    end
    return true
end
