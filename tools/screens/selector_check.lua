import("describe", {rootdir = os.scriptdir()})
import("library", {rootdir = os.scriptdir()})

local ROOT = path.absolute(path.join(os.scriptdir(), "..", ".."))
local ENGLISH = path.join("src", "Resources", "Localization", "en.lproj", "Localizable.strings")

local function load_sources()
    local list = {}
    for _, pattern in ipairs({path.join(ROOT, "src", "**.m"), path.join(ROOT, "src", "**.h")}) do
        for _, file in ipairs(os.files(pattern) or {}) do
            table.insert(list, {path = file, base = path.filename(file), text = io.readfile(file)})
        end
    end
    return list
end

local function owner_of(base)
    return string.match(base, "^([%w_]+)%.[mh]$") or string.match(base, "^([%w_]+)%+.+%.[mh]$")
end

local function class_files(sources, class)
    local found = {}
    for _, source in ipairs(sources) do
        if owner_of(source.base) == class or (string.match(source.base, "%.m$") and
            string.find(source.text, "@implementation%s+" .. class .. "[%s%(]")) then
            table.insert(found, source)
        end
    end
    return found
end

local function builder_classes(text, model)
    local classes = {}
    for argument in string.gmatch(text, model.class .. "Build%(([%w_]+)%)") do
        if argument == "self" then
            table.insert(classes, string.match(text, "@implementation%s+([%w_]+)"))
        else
            for declared in string.gmatch(text, "([%w_]+)%s*%*%s*" .. argument .. "%s*=") do
                table.insert(classes, declared)
            end
        end
    end
    return classes
end

local function serving_classes(sources, model)
    local classes, seen = {}, {}
    local function add(class)
        if class and not seen[class] then
            seen[class] = true
            table.insert(classes, class)
        end
    end
    for _, source in ipairs(sources) do
        if string.match(source.base, "%.m$") then
            for _, class in ipairs(builder_classes(source.text, model)) do
                add(class)
            end
        end
        for class in string.gmatch(source.text, "@interface%s+([%w_]+)%s*:%s*" .. model.class .. "Controller") do
            add(class)
        end
    end
    add(model.data_source)
    return classes
end

local function imported(sources, family)
    local wanted, found = {}, {}
    for _, source in ipairs(family) do
        for header in string.gmatch(source.text, '#import%s+"([^"]+)"') do
            wanted[header] = true
        end
    end
    for _, source in ipairs(sources) do
        if wanted[source.base] then
            table.insert(found, source)
        end
    end
    return found
end

local function family_of(sources, model)
    local family = {}
    for _, class in ipairs(serving_classes(sources, model)) do
        for _, source in ipairs(class_files(sources, class)) do
            table.insert(family, source)
        end
    end
    for _, source in ipairs(imported(sources, family)) do
        table.insert(family, source)
    end
    return family
end

local function method_defined(text, name)
    local keyword = string.match(name, "^([%w_]+:)") or name
    local ends_with_colon = string.sub(name, -1) == ":"
    local init = 1
    while true do
        local _, stop = string.find(text, "\n[ \t]*%-[ \t]*%([^%)\n]*%)[ \t]*" .. keyword, init)
        if not stop then
            return false
        end
        if ends_with_colon or not string.match(string.sub(text, stop + 1, stop + 1), "[%w_]") then
            return true
        end
        init = stop + 1
    end
end

local function property_of_setter(name)
    local first, rest = string.match(name, "^set(%u)([%w_]*):$")
    return first and string.lower(first) .. rest
end

local function property_declared(text, property, writable)
    for declaration in string.gmatch(text, "@property([^;]*);") do
        if string.match(declaration, "[%s%*]" .. property .. "%s*$") and (not writable or not string.find(declaration, "readonly", 1, true)) then
            return true
        end
        if not writable and string.find(declaration, "getter=" .. property .. "%f[^%w_]") then
            return true
        end
    end
    return false
end

local function implemented(family, name)
    local property = property_of_setter(name)
    for _, source in ipairs(family) do
        if string.match(source.base, "%.m$") and method_defined(source.text, name) then
            return true
        end
        if property and property_declared(source.text, property, true) then
            return true
        end
        if not property and not string.find(name, ":", 1, true) and property_declared(source.text, name, false) then
            return true
        end
    end
    return false
end

local function file_names(family)
    local names, seen = {}, {}
    for _, source in ipairs(family) do
        if not seen[source.base] then
            seen[source.base] = true
            table.insert(names, source.base)
        end
    end
    table.sort(names)
    return #names > 0 and table.concat(names, ", ") or "no serving class"
end

function main()
    local english = describe.english_table(io.readfile(path.join(ROOT, ENGLISH)))
    local lib = library.load_library(ROOT)
    local presets = describe.fidelity_presets(lib.tokens.fidelity)
    local types = describe.type_index(io.readfile(path.join(ROOT, "tdlib", "td_api.tl")))
    local sources = load_sources()
    local screens, selectors, hits = 0, 0, {}
    for _, entry in ipairs(library.screens(ROOT)) do
        local context = "screens/" .. entry.area .. ".lua"
        local source = library.expand(entry.description, lib, context)
        local model = describe.screen(entry.name, source, english, presets, types)
        local family = family_of(sources, model)
        screens = screens + 1
        for _, selector in ipairs(model.selectors) do
            selectors = selectors + 1
            if not implemented(family, selector.name) then
                table.insert(hits, string.format("  %s: %s (%s) is not implemented by %s", model.class, selector.name, tostring(selector.signature), file_names(family)))
            end
        end
    end
    if #hits > 0 then
        print(string.format("screen selectors check: %d selector(s) a spec names are not implemented by the class that serves the screen; each one is an unrecognised-selector crash the first time it runs", #hits))
        print(table.concat(hits, "\n"))
        raise("screen selectors check failed")
    end
    print(string.format("screen selectors check passed: %d selector(s) across %d screen(s)", selectors, screens))
end
