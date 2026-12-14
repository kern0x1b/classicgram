local reader = import("reader", {rootdir = os.scriptdir()})
local checker = import("checker", {rootdir = os.scriptdir()})

local ENTRY_KEYS = {"kind", "class", "factory", "args", "props", "children"}
local REQUIRED_KEYS = {"kind", "class", "factory", "props", "children"}

function load_plugins(file)
    local value = reader.plain(reader.read_literal_file(file))
    if not value.plugins then
        raise(file .. " has no plugins list")
    end
    return value.plugins
end

local function labels_of(factory)
    local labels = {}
    for label in factory:gmatch("([%a_][%w_]*):") do
        table.insert(labels, label)
    end
    return labels
end

local function factory_valid(factory, args)
    if type(factory) ~= "string" then
        return false
    end
    if factory:match("^[%a_][%w_]*$") then
        return #args == 0
    end
    local rebuilt = ""
    for _, label in ipairs(labels_of(factory)) do
        rebuilt = rebuilt .. label .. ":"
    end
    return rebuilt == factory and #labels_of(factory) == #args
end

function check_plugins(plugins, catalog, file)
    local errors = {}
    local kinds = {}
    local function fail(message)
        table.insert(errors, file .. ": " .. message)
    end
    for index, entry in ipairs(plugins) do
        local where = "plugins[" .. index .. "]"
        for _, key in ipairs(REQUIRED_KEYS) do
            if entry[key] == nil then
                fail(where .. " has no '" .. key .. "'")
            end
        end
        for key in pairs(entry) do
            if not table.contains(ENTRY_KEYS, key) then
                fail(where .. " has the unknown key '" .. key .. "'")
            end
        end
        local kind = entry.kind
        if type(kind) ~= "string" or not kind:match("^%u%w*$") then
            fail(where .. " kind must be an upper camel name")
        elseif kinds[kind] then
            fail("kind " .. kind .. " is registered twice")
        elseif catalog.kinds[kind] then
            fail("kind " .. kind .. " is a catalog kind")
        end
        if type(entry.class) ~= "string" or not entry.class:match("^[%a_][%w_]*$") then
            fail(where .. " class must be a class name")
        end
        local args = entry.args or {}
        local props = {}
        for name, ptype in pairs(entry.props or {}) do
            props[name] = ptype
        end
        if not factory_valid(entry.factory, args) then
            fail(where .. " factory is a selector whose labels are the args, one label for each arg")
        end
        for _, arg in ipairs(args) do
            if not props[arg] then
                fail(where .. " arg " .. tostring(arg) .. " is not a prop")
            end
        end
        if type(kind) == "string" then
            kinds[kind] = {kind = kind, class = entry.class, factory = entry.factory, args = args, props = props, children = entry.children, required = {}}
        end
    end
    local merged = merged_catalog(catalog, kinds)
    local report = checker.new_report(file)
    checker.check_catalog(merged, report)
    for _, message in ipairs(report.errors) do
        table.insert(errors, message)
    end
    return kinds, errors
end

function catalog_with(catalog, file)
    if not file then
        return catalog, {}
    end
    local kinds, errors = check_plugins(load_plugins(file), catalog, file)
    if #errors > 0 then
        raise(table.concat(errors, "; "))
    end
    return merged_catalog(catalog, kinds), kinds
end

function merged_catalog(catalog, kinds)
    local merged = {common = catalog.common, kinds = {}, unsupported = catalog.unsupported}
    for name, kind in pairs(catalog.kinds) do
        merged.kinds[name] = kind
    end
    for name, kind in pairs(kinds or {}) do
        merged.kinds[name] = {props = kind.props, children = kind.children, required = kind.required}
    end
    return merged
end
