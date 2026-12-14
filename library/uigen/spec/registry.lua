local reader = import("reader", {rootdir = os.scriptdir()})
local checker = import("checker", {rootdir = os.scriptdir()})

local KIND_KEYS = {"kind", "class", "factory", "args", "props", "children", "placement", "required", "events", "eventOrder", "enums", "exactlyOne", "requires", "rowEvents", "properties", "keyed", "childKind", "element", "into"}
local EXTENSION_KEYS = {"extends", "when", "role", "class", "factory", "args", "props", "required", "events", "eventOrder", "enums", "exactlyOne", "requires", "rowEvents", "properties", "keyed"}
local PLACEMENTS = {row = true, tableHeader = true, child = true}
local PRESENTS = {photoViewer = true}
local CHILDREN = {none = true, elements = true, text = true, template = true}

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

local function factory_parts(entry)
    local parts = {}
    for _, arg in ipairs(entry.args or {}) do
        table.insert(parts, arg)
    end
    for _, name in ipairs(entry.rowEvents or {}) do
        table.insert(parts, name)
    end
    return parts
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

local function check_keys(entry, allowed, where, fail)
    for key in pairs(entry) do
        if not table.contains(allowed, key) then
            fail(where .. " has the unknown key '" .. key .. "'")
        end
    end
end

local function parse_body(entry, where, fail, props)
    local args = entry.args or {}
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
        elseif rule.unless ~= nil and not props[rule.unless] then
            fail(where .. " event " .. tostring(name) .. " unless names a prop of its own element")
        end
        events[name] = rule
    end
    local order = entry.eventOrder or {}
    for _, name in ipairs(order) do
        if not events[name] and not is_event(props[name]) then
            fail(where .. " eventOrder names " .. tostring(name) .. " which is not an event prop")
        end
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
    for _, group in ipairs(entry.exactlyOne or {}) do
        if type(group) ~= "table" or type(group.props) ~= "table" then
            fail(where .. " exactlyOne is a list of {props, unless}")
        else
            for _, prop in ipairs(group.props) do
                if not props[prop] then
                    fail(where .. " exactlyOne names " .. tostring(prop) .. " which is not a prop")
                end
            end
            if group.unless ~= nil and not props[group.unless] then
                fail(where .. " exactlyOne unless names " .. tostring(group.unless) .. " which is not a prop")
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
    for prop, property in pairs(entry.properties or {}) do
        if not props[prop] or type(property) ~= "string" or not property:match("^[%a_][%w_]*$") then
            fail(where .. " properties maps " .. tostring(prop) .. " to a property name")
        end
    end
    local row_events = entry.rowEvents or {}
    for _, name in ipairs(row_events) do
        if not is_event(props[name]) then
            fail(where .. " rowEvents names " .. tostring(name) .. " which is not an event prop")
        elseif events[name] then
            fail(where .. " rowEvents names " .. tostring(name) .. " which is also in events")
        end
    end
    return {args = args, events = events, eventOrder = order, enums = enums, exactlyOne = entry.exactlyOne or {}, requires = entry.requires or {}, rowEvents = row_events, properties = entry.properties or {}, required = entry.required or {}}
end

local function is_keyed(ptype)
    return type(ptype) == "string" and ptype:sub(1, 6) == "keyed:"
end

local function is_identifier(name)
    return type(name) == "string" and name:match("^[%a_][%w_]*$") ~= nil
end

local function check_keyed(keyed, props, where, fail)
    local rules = {}
    for prop, rule in pairs(keyed or {}) do
        local ptype = props[prop]
        if not is_keyed(ptype) then
            fail(where .. " keyed " .. tostring(prop) .. " is not a keyed prop")
        elseif type(rule) ~= "table" or type(rule.values) ~= "table" or not is_identifier(rule.titles) or not is_identifier(rule.types) then
            fail(where .. " keyed " .. tostring(prop) .. " needs values, and the names of its titles and types properties")
        else
            local options = {}
            for option in ptype:sub(7):gmatch("[^|]+") do
                options[option] = true
            end
            for key, value in pairs(rule.values) do
                if not options[key] or type(value) ~= "string" then
                    fail(where .. " keyed " .. tostring(prop) .. " has no option '" .. tostring(key) .. "' or no value for it")
                end
            end
            for option in pairs(options) do
                if rule.values[option] == nil then
                    fail(where .. " keyed " .. tostring(prop) .. " option " .. option .. " has no value")
                end
            end
            rules[prop] = rule
        end
    end
    return rules
end

function check_plugins(plugins, catalog, file)
    local errors = {}
    local kinds = {}
    local function fail(message)
        table.insert(errors, file .. ": " .. message)
    end
    for index, entry in ipairs(plugins) do
        local where = "plugins[" .. index .. "]"
        if entry.extends ~= nil then
            check_keys(entry, EXTENSION_KEYS, where, fail)
            if type(entry.extends) ~= "string" or not catalog.kinds[entry.extends] then
                fail(where .. " extends a catalog kind")
            elseif entry.role ~= nil and (entry.role ~= "rowImage" or entry.extends ~= "Cell") then
                fail(where .. " role is rowImage, on a Cell")
            elseif entry.role == "rowImage" and #(entry.args or {}) ~= 1 then
                fail(where .. " rowImage takes one arg, the identity it is built from")
            elseif type(entry.when) ~= "string" then
                fail(where .. " extension names the prop that selects it in when")
            else
                local props = {}
                for name, ptype in pairs(entry.props or {}) do
                    props[name] = ptype
                end
                if not props[entry.when] then
                    fail(where .. " when " .. entry.when .. " is not a prop of the extension")
                end
                if catalog.kinds[entry.extends].props and catalog.kinds[entry.extends].props[entry.when] then
                    fail(where .. " when " .. entry.when .. " is already a prop of " .. entry.extends)
                end
                local key = entry.extends .. "." .. entry.when
                if type(entry.class) ~= "string" or not entry.class:match("^[%a_][%w_]*$") then
                    fail(where .. " class must be a class name")
                elseif factory_valid(entry.factory, factory_parts(entry)) == false then
                    fail(where .. " factory is a selector whose labels are the args, one label for each arg")
                elseif kinds[key] then
                    fail("extension " .. key .. " is registered twice")
                else
                    local body = parse_body(entry, where, fail, props)
                    kinds[key] = {kind = entry.extends, extends = entry.extends, when = entry.when, role = entry.role, class = entry.class, factory = entry.factory, args = body.args, props = props, events = body.events, eventOrder = body.eventOrder, enums = body.enums, exactlyOne = body.exactlyOne, requires = body.requires, rowEvents = body.rowEvents, properties = body.properties, required = {}, placement = "row", children = "none"}
                end
            end
        else
            check_keys(entry, KIND_KEYS, where, fail)
            for _, key in ipairs({"kind", "children", "factory", "props", "class"}) do
                if entry[key] == nil then
                    fail(where .. " has no '" .. key .. "'")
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
            if not CHILDREN[entry.children] then
                fail(where .. " children must be none, elements, text or template")
            end
            local placement = entry.placement or "row"
            if not PLACEMENTS[placement] then
                fail(where .. " placement is row, tableHeader or child")
            elseif placement == "child" then
                if not is_identifier(entry.into) then
                    fail(where .. " child needs into, the array property of its parent that holds it")
                elseif type(entry.element) ~= "string" or not catalog.kinds[entry.element] then
                    fail(where .. " child element is a catalog kind")
                elseif entry.children ~= "none" or entry.childKind ~= nil then
                    fail(where .. " child takes no children")
                end
            elseif entry.element ~= nil or entry.into ~= nil then
                fail(where .. " element and into are for a child placement")
            elseif placement ~= "row" and #(entry.rowEvents or {}) > 0 then
                fail(where .. " rowEvents need a row placement")
            end
            if entry.childKind ~= nil and (type(entry.childKind) ~= "string" or entry.children ~= "elements") then
                fail(where .. " childKind is the kind of its children, and children is elements")
            end
            local props = {}
            for name, ptype in pairs(entry.props or {}) do
                props[name] = ptype
            end
            if not factory_valid(entry.factory, factory_parts(entry)) then
                fail(where .. " factory is a selector whose labels are the args, one label for each arg")
            end
            local body = parse_body(entry, where, fail, props)
            if type(kind) == "string" then
                kinds[kind] = {kind = kind, class = entry.class, factory = entry.factory, args = body.args, props = props, children = entry.children, placement = placement, required = body.required, events = body.events, eventOrder = body.eventOrder, enums = body.enums, exactlyOne = body.exactlyOne, requires = body.requires, rowEvents = body.rowEvents, properties = body.properties, keyed = check_keyed(entry.keyed, props, where, fail), childKind = entry.childKind, element = entry.element, into = entry.into}
            end
        end
    end
    for _, kind in pairs(kinds) do
        if kind.childKind then
            local child = kinds[kind.childKind]
            if not child or child.placement ~= "child" then
                fail(kind.kind .. " childKind " .. tostring(kind.childKind) .. " is a child registration")
            end
        end
    end
    local report = checker.new_report(file)
    checker.check_catalog(merged_catalog(catalog, kinds), report)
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
        if kind.extends then
            local base = merged.kinds[kind.extends]
            local props = {}
            for prop, ptype in pairs(base.props or {}) do
                props[prop] = ptype
            end
            for prop, ptype in pairs(kind.props) do
                props[prop] = ptype
            end
            merged.kinds[kind.extends] = {props = props, children = base.children, required = base.required, placement = base.placement}
        elseif kind.placement ~= "child" then
            local child = kind.childKind and kinds[kind.childKind]
            merged.kinds[name] = {props = kind.props, children = kind.children, required = kind.required, placement = kind.placement, childElement = child and child.element}
        end
    end
    return merged
end
