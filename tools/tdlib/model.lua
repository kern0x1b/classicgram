import("schema", {rootdir = os.scriptdir()})

local PRIMITIVE = {int32 = "Int32", int53 = "Int53", int64 = "Int64", double = "Double", Bool = "Bool", string = "String", bytes = "Bytes"}

local USER_BOT_FUNCTIONS = {getMenuButton = true}

local RESERVED = {}
for word in ([[auto break case char const continue default do double else enum extern float for goto if inline int long register restrict
    return short signed sizeof static struct switch typedef union unsigned void volatile while bool nil Nil id self super in out inout bycopy byref oneway
    description hash class superclass debugDescription isa zone retain release autorelease retainCount copy mutableCopy isProxy
    kind typeName rawJSON isUnknown jsonRepresentation init new alloc dealloc count]]):gmatch("%S+") do
    RESERVED[word] = true
end

function capitalize(text)
    return text:sub(1, 1):upper() .. text:sub(2)
end

function camel(snake)
    return (snake:gsub("_(%w)", function(letter)
        return letter:upper()
    end))
end

function property_name(field_name)
    local name = camel(field_name)
    if name == "id" then
        return "identifier"
    end
    if name:match("^new%u") or name:match("^copy%u") or name:match("^alloc%u") or name:match("^init%u") or name:match("^mutableCopy%u") then
        return "td" .. capitalize(name)
    end
    if RESERVED[name] then
        return name .. "Value"
    end
    return name
end

function field_named(item, name)
    for _, field in ipairs(item.fields) do
        if field.name == name then
            return field
        end
    end
    return nil
end

function parse_type(token)
    local depth = 0
    local inner = token
    while true do
        local nested = inner:match("^vector<(.+)>$")
        if not nested then
            break
        end
        depth = depth + 1
        inner = nested
    end
    local primitive = PRIMITIVE[inner]
    return {depth = depth, element = inner, primitive = primitive, kind = primitive or "Object"}
end

function build(parsed)
    local model = {parsed = parsed, ctor_class = {}, class_class = {}, abstract = {}, owner = {}}
    local taken = {TDObject = "reserved", TDFunction = "reserved"}

    local function claim(objc_name, origin)
        assert(not taken[objc_name], string.format("class name %s is claimed by both %s and %s", objc_name, taken[objc_name] or "?", origin))
        taken[objc_name] = origin
    end

    local class_names = {}
    for class_name in pairs(parsed.classes) do
        table.insert(class_names, class_name)
    end
    table.sort(class_names)

    for _, class_name in ipairs(class_names) do
        local members = parsed.classes[class_name]
        if #members == 1 then
            local objc_name = "TD" .. capitalize(members[1].name)
            model.class_class[class_name] = objc_name
            model.ctor_class[members[1].name] = objc_name
            claim(objc_name, "constructor " .. members[1].name)
        else
            local objc_name = "TD" .. class_name
            model.class_class[class_name] = objc_name
            model.abstract[class_name] = true
            claim(objc_name, "class " .. class_name)
            for _, member in ipairs(members) do
                local member_name = "TD" .. capitalize(member.name)
                model.ctor_class[member.name] = member_name
                claim(member_name, "constructor " .. member.name)
            end
        end
    end

    model.fn_class = {}
    for _, item in ipairs(parsed.functions) do
        local objc_name = "TD" .. capitalize(item.name)
        model.fn_class[item.name] = objc_name
        claim(objc_name, "function " .. item.name)
    end
    return model
end

function element_class(model, element)
    local first = element:sub(1, 1)
    if first:match("%u") then
        return model.class_class[element]
    end
    return model.ctor_class[element]
end

local function mark_type(model, set, token)
    local info = parse_type(token)
    if info.primitive then
        return
    end
    local first = info.element:sub(1, 1)
    if first:match("%u") then
        local members = model.parsed.classes[info.element]
        assert(members, "unknown class " .. info.element)
        for _, member in ipairs(members) do
            mark_ctor(model, set, member)
        end
    else
        local item = model.parsed.by_name[info.element]
        assert(item and item.section == "types", "unknown constructor " .. info.element)
        mark_ctor(model, set, item)
    end
end

function mark_ctor(model, set, item)
    if set[item.name] then
        return
    end
    set[item.name] = true
    for _, field in ipairs(item.fields) do
        mark_type(model, set, field.type)
    end
end

function select_roots(model, options)
    local parsed = model.parsed
    local decode, encode = {}, {}
    local functions = {}
    -- Bot-only functions are left out by default. classicgram is a user client, and TDLib rejects bot methods
    -- for user accounts, so the generated surface has no use for them. Pass --bots to generate them anyway.
    for _, item in ipairs(parsed.functions) do
        if options.bots or not schema.bot_only(item) or USER_BOT_FUNCTIONS[item.name] then
            table.insert(functions, item)
            mark_type(model, decode, item.result)
            for _, field in ipairs(item.fields) do
                mark_type(model, encode, field.type)
            end
        end
    end
    for _, item in ipairs(parsed.constructors) do
        local bot_update = (item.description or ""):lower():find("for bots only", 1, true)
        if item.result == "Update" and (options.bots or not bot_update) then
            mark_ctor(model, decode, item)
        end
    end
    mark_type(model, decode, "error")
    if options.encode_all then
        for name in pairs(decode) do
            mark_ctor(model, encode, parsed.by_name[name])
        end
    end
    model.decode = decode
    model.encode = encode
    model.functions = functions
    return model
end

function included_constructors(model)
    local list = {}
    for _, item in ipairs(model.parsed.constructors) do
        if model.decode[item.name] or model.encode[item.name] then
            table.insert(list, item)
        end
    end
    table.sort(list, function(a, b)
        return a.name < b.name
    end)
    return list
end

function included_classes(model)
    local by_class = {}
    local names = {}
    for _, item in ipairs(included_constructors(model)) do
        if model.abstract[item.result] then
            if not by_class[item.result] then
                by_class[item.result] = {}
                table.insert(names, item.result)
            end
            table.insert(by_class[item.result], item)
        end
    end
    table.sort(names)
    return names, by_class
end
