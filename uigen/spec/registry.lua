local reader = import("reader", {rootdir = os.scriptdir()})
local checker = import("checker", {rootdir = os.scriptdir()})
local copy = import("generator.copy", {rootdir = path.join(os.scriptdir(), "..")})

local ENTRY_KEYS = {"kind", "class", "props", "events", "slots", "children"}
local CHILDREN = {none = true, elements = true, text = true, template = true}
local SELECTORS = {
    "+ (instancetype)newWithProps:(UGProps *)props",
    "- (void)applyStyles:(UGStyleSet *)styles",
    "- (CGSize)sizeThatFits:(CGSize)size",
    "- (void)setEvent:(NSString *)name handler:(void (^)(id payload))handler",
}

local function squeeze(text)
    return (text:gsub("%s+", ""))
end

function load_plugins(file)
    local value = reader.plain(reader.read_literal_file(file))
    if not value.plugins then
        raise(file .. " has no plugins list")
    end
    return value.plugins
end

function check_plugins(plugins, catalog, file)
    local errors = {}
    local kinds = {}
    local function fail(message)
        table.insert(errors, file .. ": " .. message)
    end
    for index, entry in ipairs(plugins) do
        local where = "plugins[" .. index .. "]"
        for _, key in ipairs(ENTRY_KEYS) do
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
        if not CHILDREN[entry.children] then
            fail(where .. " children must be none, elements, text or template")
        end
        local props = {}
        for name, ptype in pairs(entry.props or {}) do
            props[name] = ptype
        end
        for _, event in ipairs(entry.events or {}) do
            if type(event) ~= "string" or not event:match("^on%u%w*$") then
                fail(where .. " event names are on and an upper-case letter, then letters")
            elseif props[event] then
                fail(where .. " event " .. event .. " is also a prop")
            else
                props[event] = "event:none"
            end
        end
        for _, slot in ipairs(entry.slots or {}) do
            if type(slot) ~= "string" or not slot:match("^[%a_][%w_]*$") then
                fail(where .. " slot names are identifiers")
            elseif props[slot .. "Style"] ~= "style" then
                fail(where .. " slot " .. slot .. " needs prop " .. slot .. "Style of type style")
            end
        end
        if type(kind) == "string" then
            kinds[kind] = {class = entry.class, props = props, children = entry.children, slots = entry.slots}
        end
    end
    local report = checker.new_report(file)
    checker.check_catalog({kinds = kinds}, report)
    for _, message in ipairs(report.errors) do
        table.insert(errors, message)
    end
    return kinds, errors
end

function missing_selectors(source, prefix)
    local squeezed = squeeze(source)
    local missing = {}
    for _, selector in ipairs(SELECTORS) do
        local name = copy.rewrite_text(selector, prefix)
        if not squeezed:find(squeeze(name) .. "{", 1, true) then
            table.insert(missing, name)
        end
    end
    return missing
end

function emit_registry_header()
    return table.concat({
        "#import <Foundation/Foundation.h>",
        "",
        "Class UGPluginClassForKind(NSString *kind);",
        "",
    }, "\n")
end

function emit_registry_source(plugins)
    local sorted = {}
    for _, entry in ipairs(plugins) do
        table.insert(sorted, entry)
    end
    table.sort(sorted, function (a, b)
        return a.kind < b.kind
    end)
    local out = {'#import "UGPlugins.h"'}
    for _, entry in ipairs(sorted) do
        table.insert(out, '#import "' .. entry.class .. '.h"')
    end
    table.insert(out, "")
    table.insert(out, "Class UGPluginClassForKind(NSString *kind) {")
    for _, entry in ipairs(sorted) do
        table.insert(out, '    if ([kind isEqualToString:@"' .. entry.kind .. '"]) {')
        table.insert(out, "        return [" .. entry.class .. " class];")
        table.insert(out, "    }")
    end
    table.insert(out, "    return nil;")
    table.insert(out, "}")
    return table.concat(out, "\n") .. "\n"
end
