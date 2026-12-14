local json = import("core.base.json")
local reader = import("spec.reader", {rootdir = path.join(os.scriptdir(), "..")})
local checker = import("spec.checker", {rootdir = path.join(os.scriptdir(), "..")})
local registry = import("spec.registry", {rootdir = path.join(os.scriptdir(), "..")})
local screen = import("screen", {rootdir = os.scriptdir()})

local CATALOG = path.join(os.scriptdir(), "..", "schema", "catalog.json")
local GRAMMAR = json.decode(io.readfile(path.join(os.scriptdir(), "..", "schema", "manifest.json")))
local TOP_KEYS = {}
for key in pairs(GRAMMAR.keys) do
    TOP_KEYS[key] = true
end
local SCREEN_ID = GRAMMAR.keys.screens.propertyNames.pattern
local CLASS_NAME = GRAMMAR.keys.legacy.items.pattern

local function count(map)
    local total = 0
    for _ in pairs(map) do
        total = total + 1
    end
    return total
end

local function sorted_keys(map)
    local keys = {}
    for key in pairs(map) do
        keys[#keys + 1] = key
    end
    table.sort(keys, function (a, b)
        return tostring(a) < tostring(b)
    end)
    return keys
end

local function string_list(value, label, what, problems)
    local list = {}
    if value == nil then
        return list
    end
    if type(value) ~= "table" or count(value) ~= #value then
        table.insert(problems, label .. ": " .. what .. " is a list of strings")
        return list
    end
    for _, item in ipairs(value) do
        if type(item) ~= "string" or item == "" then
            table.insert(problems, label .. ": " .. what .. " holds only non-empty strings")
        else
            table.insert(list, item)
        end
    end
    return list
end

local function shape(data, label, problems)
    local function add(message)
        table.insert(problems, label .. ": " .. message)
    end
    for _, key in ipairs(sorted_keys(data)) do
        if not TOP_KEYS[key] then
            add("unknown key '" .. tostring(key) .. "'; the keys are uigen, app, config, generator, options, styles, legacy and screens")
        end
    end
    if data.uigen ~= 1 then
        add("uigen is the format version, 1")
    end
    if type(data.app) ~= "string" or data.app == "" then
        add("app names the app")
    end
    if data.config ~= nil and (type(data.config) ~= "string" or data.config == "") then
        add("config is the path of the uigen.json options file")
    end
    if data.generator ~= nil and type(data.generator) ~= "string" then
        add("generator is the name of a generator, objc or swift")
    end
    if data.options ~= nil and type(data.options) ~= "table" then
        add("options is an object of uigen options")
    end
    if type(data.options) == "table" and data.options.generator ~= nil and data.generator ~= nil then
        add("generator is set twice, at the top level and in options")
    end
    if type(data.screens) ~= "table" or count(data.screens) == 0 then
        add("screens lists at least one screen, as id to {\"$ref\": spec file}")
    end
end

local function screens_of(data, root, label, problems)
    local found = {}
    if type(data.screens) ~= "table" then
        return found
    end
    for _, id in ipairs(sorted_keys(data.screens)) do
        local entry = data.screens[id]
        local shown = "screen '" .. tostring(id) .. "'"
        if type(id) ~= "string" or not id:match(SCREEN_ID) then
            table.insert(problems, label .. ": " .. shown .. " is not a lower_snake_case id")
        elseif type(entry) ~= "table" or type(entry["$ref"]) ~= "string" or count(entry) ~= 1 then
            table.insert(problems, label .. ": " .. shown .. " is an object holding only $ref, the spec file")
        else
            local ref = entry["$ref"]
            local file = path.absolute(path.join(root, ref))
            local stem = (path.basename(file):gsub("%.tsx$", ""))
            if not ref:match("%.tsx$") then
                table.insert(problems, label .. ": " .. shown .. " names " .. ref .. ", which is not a .tsx spec")
            elseif not os.isfile(file) then
                table.insert(problems, label .. ": " .. shown .. " names " .. ref .. ", which does not exist")
            elseif stem ~= id then
                table.insert(problems, label .. ": " .. shown .. " names " .. ref .. "; the id must be its file stem '" .. stem .. "'")
            else
                table.insert(found, {id = id, stem = stem, file = file, ref = ref})
            end
        end
    end
    return found
end

local function attempt(action)
    local failure = nil
    try {
        function ()
            action()
        end,
        catch {
            function (errors)
                failure = tostring(errors)
            end
        }
    }
    return failure
end

local function styles_check(refs, root, label, problems)
    for _, ref in ipairs(refs) do
        local file = path.absolute(path.join(root, ref))
        if not os.isfile(file) then
            table.insert(problems, label .. ": style file " .. ref .. " does not exist")
        else
            local failure = attempt(function ()
                reader.parse_styles(io.readfile(file), file)
            end)
            if failure ~= nil then
                table.insert(problems, failure)
            end
        end
    end
end

function load(file)
    local absolute = path.absolute(file)
    local root = path.directory(absolute)
    local label = path.filename(absolute)
    if not os.isfile(absolute) then
        raise("uigen: manifest " .. absolute .. " does not exist")
    end
    local data = nil
    local failure = attempt(function ()
        data = json.decode(io.readfile(absolute))
    end)
    if failure ~= nil or type(data) ~= "table" then
        raise("uigen: " .. label .. " is not a JSON object")
    end
    local problems = {}
    shape(data, label, problems)
    local screens = screens_of(data, root, label, problems)
    local legacy = {}
    for _, class in ipairs(string_list(data.legacy, label, "legacy", problems)) do
        if not class:match(CLASS_NAME) then
            table.insert(problems, label .. ": legacy class '" .. class .. "' is not an Objective-C class name")
        end
        legacy[class] = true
    end
    local styles = string_list(data.styles, label, "styles", problems)
    styles_check(styles, root, label, problems)
    if #problems > 0 then
        raise("uigen: " .. label .. " has " .. #problems .. " problem(s):\n  " .. table.concat(problems, "\n  "))
    end
    local specs = {}
    for _, item in ipairs(screens) do
        specs[#specs + 1] = item.file
    end
    local overrides = {}
    for key, value in pairs(type(data.options) == "table" and data.options or {}) do
        overrides[key] = value
    end
    if data.generator ~= nil then
        overrides.generator = data.generator
    end
    local config = nil
    if data.config ~= nil then
        config = path.is_absolute(data.config) and data.config or path.join(root, data.config)
    end
    return {
        file = absolute,
        label = label,
        root = root,
        screens = screens,
        legacy = legacy,
        specs = specs,
        config = config,
        overrides = overrides,
    }
end

function check(m, settings)
    local problems = {}
    local function add(message)
        table.insert(problems, m.label .. ": " .. message)
    end
    local catalog = registry.catalog_with(checker.load_catalog(CATALOG), settings.plugins_file)
    local by_class = {}
    for _, item in ipairs(m.screens) do
        item.name = screen.screen_name(item.stem, settings.nameMappings)
        item.class = settings.prefix .. item.name .. "Controller"
        if by_class[item.class] then
            add("screens '" .. by_class[item.class] .. "' and '" .. item.id .. "' both generate " .. item.class)
        end
        by_class[item.class] = by_class[item.class] or item.id
        local rel = path.relative(item.file, m.root)
        local module = nil
        local failure = attempt(function ()
            module = reader.parse_module(io.readfile(item.file), rel)
        end)
        if failure ~= nil then
            table.insert(problems, failure)
        else
            local report = nil
            failure = attempt(function ()
                report = checker.check_module(module, catalog, rel)
            end)
            if failure ~= nil then
                table.insert(problems, rel .. ": " .. failure)
            else
                item.report = report
                for _, message in ipairs(report.errors) do
                    table.insert(problems, message)
                end
            end
        end
    end
    local used = {}
    for _, item in ipairs(m.screens) do
        if item.report then
            for _, name in ipairs(sorted_keys(item.report.targets)) do
                local class = item.report.targets[name].class
                if class ~= nil then
                    used[class] = true
                end
                if by_class[class] == nil and not m.legacy[class] then
                    add("screen '" .. item.id .. "' target " .. name .. " is class " .. tostring(class) .. "; no screen generates it and it is not declared in legacy")
                end
            end
        end
    end
    for _, class in ipairs(sorted_keys(m.legacy)) do
        if not used[class] then
            add("legacy class " .. class .. " is no screen's target; remove it from legacy")
        end
    end
    local listed = {}
    for _, item in ipairs(m.screens) do
        listed[item.file] = true
    end
    local files = os.files(path.join(settings.screens_dir, "*", "*.tsx"))
    table.sort(files)
    for _, file in ipairs(files) do
        local absolute = path.absolute(file)
        if not listed[absolute] then
            add(path.relative(absolute, m.root) .. " is a screen file the manifest does not list; add it under screens or delete it")
        end
    end
    if #problems > 0 then
        raise("uigen: " .. m.label .. " has " .. #problems .. " problem(s):\n  " .. table.concat(problems, "\n  "))
    end
    local edges, seen = {}, {}
    for _, item in ipairs(m.screens) do
        for _, navigate in ipairs(item.report.navigates) do
            local class = navigate.target.class
            local result = navigate.target.result or {}
            local edge = {
                from = item.id,
                to = navigate.to,
                class = class,
                screen = by_class[class],
                legacy = m.legacy[class] == true,
                params = navigate.params,
                delegate = navigate.delegate,
                selector = result.selector,
                args = result.args or {},
            }
            local key = table.concat({edge.from, edge.to, class, tostring(edge.delegate), table.concat(edge.params, ",")}, "|")
            if not seen[key] then
                seen[key] = true
                table.insert(edges, edge)
            end
        end
    end
    return edges
end

function graph_text(edges)
    local lines = {}
    for _, edge in ipairs(edges) do
        local destination = edge.screen and ("screen " .. edge.screen) or (edge.class .. " (legacy)")
        local params = #edge.params > 0 and table.concat(edge.params, ", ") or "none"
        local result = "none"
        if edge.delegate then
            result = edge.delegate .. " <- " .. tostring(edge.selector) .. "(" .. table.concat(edge.args, ", ") .. ")"
        end
        table.insert(lines, edge.from .. " -> " .. edge.to .. " = " .. destination .. "; params: " .. params .. "; result: " .. result)
    end
    return table.concat(lines, "\n")
end
