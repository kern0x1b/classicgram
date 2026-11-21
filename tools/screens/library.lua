local PARAM_TYPES = {
    identifier = {pattern = "^[a-z][a-z0-9_]*$"},
    getter = {pattern = "^[a-z][A-Za-z0-9]*$"},
    setter = {pattern = "^[a-z][A-Za-z0-9]*:$", request = true},
    action = {pattern = "^[a-z][A-Za-z0-9]*$", request = true},
    tone = {one_of = {accent = true, info = true}},
    localized = {table = true},
    text = {table = true},
    rows = {table = true},
    boolean = {boolean = true},
}

local CONSTANT_WORDS = {"return", "end", "true", "false", "nil"}
local FORBIDDEN_WORDS = {"if", "then", "else", "elseif", "for", "while", "repeat", "until", "do", "local", "goto",
    "break", "function", "and", "or", "not"}

local function set_of(list)
    local set = {}
    for _, word in ipairs(list) do
        set[word] = true
    end
    return set
end

local CONSTANTS = set_of(CONSTANT_WORDS)
local FORBIDDEN = set_of(FORBIDDEN_WORDS)

local function code_only(text)
    local out = {}
    local index, length = 1, #text
    while index <= length do
        local character = text:sub(index, index)
        if character == '"' or character == "'" then
            local scan = index + 1
            while scan <= length and text:sub(scan, scan) ~= character do
                if text:sub(scan, scan) == "\\" then
                    scan = scan + 1
                end
                scan = scan + 1
            end
            table.insert(out, '""')
            index = scan + 1
        else
            table.insert(out, character)
            index = index + 1
        end
    end
    return table.concat(out)
end

local function lint_text(name, text, entry, placeholders_allowed)
    local code = code_only(text)
    if code:find("--", 1, true) or code:find("[[", 1, true) then
        raise(name .. ": comments and long strings are not allowed")
    end
    if code:find("..", 1, true) then
        raise(name .. ": a text is one localization key, string concatenation is not allowed")
    end
    if code:find("==", 1, true) then
        raise(name .. ": comparisons are not allowed")
    end
    if not placeholders_allowed and text:find("$", 1, true) then
        raise(name .. ": a $ placeholder is only valid inside a component")
    end
    local body = code:gsub("function%s+" .. entry .. "%s*%(%)", "", 1)
    if body:find("[%+%-%*/%%%^#<>~:%[%]%(%)]") then
        raise(name .. ": expressions, calls, indexing and method calls are not allowed, a file holds literals, tokens and components")
    end
    local stripped = body:gsub("%f[%w_][%a_][%w_]*%s*=", "")
    for word in stripped:gmatch("%f[%w_][%a_][%w_]*") do
        if FORBIDDEN[word] then
            raise(name .. ": '" .. word .. "' is not allowed, conditions and loops belong in the bridge")
        end
        if not CONSTANTS[word] then
            raise(name .. ": '" .. word .. "' is a bare name, a file holds literals, tokens and components only")
        end
    end
end

local function module_of(file)
    local name = path.basename(file):gsub("%.lua$", "")
    return import(name, {rootdir = path.directory(file)})
end

local function lint_file(name, file, entry, placeholders_allowed)
    lint_text(name, io.readfile(file), entry, placeholders_allowed)
    local module = module_of(file)
    if type(module[entry]) ~= "function" then
        raise(name .. ": " .. entry .. "() must be defined")
    end
    return module[entry]
end

function parse_description(name, file)
    local source = lint_file(name, file, "description", false)()
    if type(source) ~= "table" then
        raise(name .. ": description() must return a table")
    end
    return source
end

function parse_registry(name, file)
    local list = lint_file(name, file, "registry", false)()
    if type(list) ~= "table" then
        raise(name .. ": registry() must return a list")
    end
    return list
end

function parse_component(name, file)
    local component = lint_file(name, file, "component", true)()
    if type(component) ~= "table" then
        raise(name .. ": component() must return a table")
    end
    return check_component(name, component)
end

function parse_token(name, file)
    local value = lint_file(name, file, "tokens", false)()
    if type(value) ~= "table" then
        raise(name .. ": tokens() must return a table")
    end
    return value
end

local function lua_files(dir)
    local files = os.files(path.join(dir, "**.lua")) or {}
    table.sort(files)
    return files
end

local function module_name(root, file)
    return (path.relative(file, root):gsub("%.lua$", ""))
end

function placeholders(node, found)
    if type(node) == "string" and node:sub(1, 1) == "$" then
        local optional = node:sub(-1) == "?"
        local name = node:sub(2):gsub("%?$", "")
        if found[name] == nil then
            found[name] = {optional = optional}
        else
            found[name].optional = found[name].optional and optional
        end
        return found
    end
    if type(node) == "table" then
        for _, value in pairs(node) do
            placeholders(value, found)
        end
    end
    return found
end

function check_component(name, component)
    if component.kind ~= "row" and component.kind ~= "section" then
        raise("component '" .. name .. "' must declare kind row or section")
    end
    if type(component.params) ~= "table" or type(component.template) ~= "table" then
        raise("component '" .. name .. "' needs params and template tables")
    end
    local used = placeholders(component.template, {})
    for param, kind in pairs(component.params) do
        if PARAM_TYPES[kind] == nil then
            raise("component '" .. name .. "' parameter '" .. param .. "' has unknown type '" .. tostring(kind) .. "'")
        end
        if used[param] == nil then
            raise("component '" .. name .. "' parameter '" .. param .. "' is not used by its template")
        end
    end
    for param in pairs(used) do
        if component.params[param] == nil then
            raise("component '" .. name .. "' template uses undeclared parameter '" .. param .. "'")
        end
    end
    return component
end

local function check_value(context, name, kind, value)
    local rule = PARAM_TYPES[kind]
    if rule.table then
        if type(value) ~= "table" then
            raise(context .. ": parameter '" .. name .. "' must be a localized text, {key = \"Section.Name\"}")
        end
    elseif rule.boolean then
        if type(value) ~= "boolean" then
            raise(context .. ": parameter '" .. name .. "' must be true or false, got '" .. tostring(value) .. "'")
        end
    elseif rule.one_of then
        if type(value) ~= "string" or not rule.one_of[value] then
            raise(context .. ": parameter '" .. name .. "' must be accent or info, got '" .. tostring(value) .. "'")
        end
    elseif rule.request and type(value) == "table" then
        return
    elseif type(value) ~= "string" or not value:match(rule.pattern) then
        raise(context .. ": parameter '" .. name .. "' must be of type " .. kind .. ", got '" .. tostring(value) .. "'")
    end
end

local expand_invocation

local function resolve(node, bindings, library, context)
    if type(node) == "string" and node:sub(1, 1) == "$" then
        if bindings == nil then
            raise(context .. ": the placeholder " .. node .. " is only valid inside a component")
        end
        return bindings[(node:sub(2):gsub("%?$", ""))]
    end
    if type(node) == "table" then
        if node.component ~= nil then
            return expand_invocation(node, bindings, library, context)
        end
        local copy = {}
        for key, value in pairs(node) do
            local resolved = resolve(value, bindings, library, context)
            if resolved ~= nil then
                copy[key] = resolved
            end
        end
        return copy
    end
    return node
end

function expand_invocation(node, outer, library, context, expected)
    local name = node.component
    local component = library.components[name]
    if component == nil then
        raise(context .. ": unknown component '" .. tostring(name) .. "'")
    end
    if expected ~= nil and component.kind ~= expected then
        raise(context .. ": component '" .. name .. "' is a " .. component.kind .. " and cannot be used as a " .. expected)
    end
    library.used[name] = true
    local local_context = context .. " component '" .. name .. "'"
    local bindings = {}
    for key, value in pairs(node) do
        if key ~= "component" then
            if component.params[key] == nil then
                raise(local_context .. ": has no parameter '" .. tostring(key) .. "'")
            end
            bindings[key] = resolve(value, outer, library, context)
        end
    end
    for param, info in pairs(placeholders(component.template, {})) do
        if bindings[param] == nil and not info.optional then
            raise(local_context .. ": needs parameter '" .. param .. "'")
        end
    end
    for param, kind in pairs(component.params) do
        if bindings[param] ~= nil then
            check_value(local_context, param, kind, bindings[param])
        end
    end
    return resolve(component.template, bindings, library, local_context)
end

function expand(source, library, context, expected)
    local slot = {rows = "row", sections = "section"}
    for key, value in pairs(source) do
        if type(value) == "string" and value:sub(1, 1) == "$" then
            raise(context .. ": the placeholder " .. value .. " is only valid inside a component")
        end
        if type(value) == "table" then
            local kind = slot[key]
            if value.component ~= nil then
                source[key] = expand_invocation(value, nil, library, context, expected)
            else
                expand(value, library, context, kind)
            end
        end
    end
    return source
end

function new(tokens, components)
    local library = {tokens = tokens or {}, components = {}, used = {}}
    for name, component in pairs(components or {}) do
        library.components[name] = component
    end
    return library
end

function load_library(root)
    local tokens = {}
    for _, file in ipairs(lua_files(path.join(root, "tokens"))) do
        local name = module_name(path.join(root, "tokens"), file)
        tokens[name] = parse_token("tokens/" .. name, file)
    end
    local components = {}
    for _, file in ipairs(lua_files(path.join(root, "components"))) do
        local name = module_name(path.join(root, "components"), file)
        components[name] = parse_component(name, file)
    end
    return new(tokens, components)
end

function add_fixtures(lib, root)
    local dir = path.join(root, "tools", "screens", "fixtures", "components")
    for _, file in ipairs(lua_files(dir)) do
        local name = module_name(dir, file)
        lib.components[name] = parse_component(name, file)
    end
end

function screens(root)
    local found, names = {}, {}
    for _, file in ipairs(lua_files(path.join(root, "screens"))) do
        local area = module_name(path.join(root, "screens"), file)
        local name = path.basename(area)
        if names[name] then
            raise("screens/" .. area .. ".lua repeats the screen name '" .. name .. "' of screens/" .. names[name] .. ".lua")
        end
        names[name] = area
        table.insert(found, {name = name, area = area, description = parse_description("screens/" .. area, file)})
    end
    return found
end

function unused(library)
    local names = {}
    for name in pairs(library.components) do
        if not library.used[name] then
            table.insert(names, name)
        end
    end
    table.sort(names)
    return names
end
