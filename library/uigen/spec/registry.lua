local reader = import("reader", {rootdir = os.scriptdir()})
local checker = import("checker", {rootdir = os.scriptdir()})

local ENTRY_KEYS = {"kind", "class", "factory", "args", "props", "children", "placement", "required", "events", "enums", "oneOf", "requires"}
local REQUIRED_KEYS = {"kind", "class", "factory", "props", "children"}
local PLACEMENTS = {row = true, tableHeader = true}
local PRESENTS = {photoViewer = true}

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

local function is_choice(ptype)
    return type(ptype) == "string" and ptype:sub(1, 7) == "choice:"
end

local function is_event(ptype)
    return type(ptype) == "string" and ptype:sub(1, 6) == "event:"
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
        local placement = entry.placement or "row"
        if not PLACEMENTS[placement] then
            fail(where .. " placement is row or tableHeader")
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
        local events = {}
        for name, rule in pairs(entry.events or {}) do
            if not is_event(props[name]) then
                fail(where .. " event " .. tostring(name) .. " is not an event prop")
            elseif type(rule) ~= "table" or type(rule.property) ~= "string" or not rule.property:match("^[%a_][%w_]*$") then
                fail(where .. " event " .. tostring(name) .. " names a property")
            elseif rule.presents ~= nil and not PRESENTS[rule.presents] then
                fail(where .. " event " .. tostring(name) .. " presents is photoViewer")
            end
            events[name] = rule
        end
        local enums = {}
        for name, rule in pairs(entry.enums or {}) do
            if not is_choice(props[name]) then
                fail(where .. " enum " .. tostring(name) .. " is not a choice prop")
            elseif type(rule) ~= "table" or type(rule.values) ~= "table" then
                fail(where .. " enum " .. tostring(name) .. " has no values")
            end
            enums[name] = rule
        end
        for _, group in ipairs(entry.oneOf or {}) do
            for _, prop in ipairs(group) do
                if not props[prop] then
                    fail(where .. " oneOf names " .. tostring(prop) .. " which is not a prop")
                end
            end
        end
        for prop, others in pairs(entry.requires or {}) do
            for _, other in ipairs(others) do
                if not props[prop] or not props[other] then
                    fail(where .. " requires " .. tostring(prop) .. " and " .. tostring(other) .. " are props")
                end
            end
        end
        if type(kind) == "string" then
            kinds[kind] = {kind = kind, class = entry.class, factory = entry.factory, args = args, props = props, children = entry.children, placement = placement, required = entry.required or {}, events = events, enums = enums, oneOf = entry.oneOf or {}, requires = entry.requires or {}}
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
        merged.kinds[name] = {props = kind.props, children = kind.children, required = kind.required, placement = kind.placement}
    end
    return merged
end
