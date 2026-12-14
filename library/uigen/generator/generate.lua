local json = import("core.base.json")
local screen = import("screen", {rootdir = os.scriptdir()})
local templates = import("template_render", {rootdir = os.scriptdir()})
local manifest = import("manifest", {rootdir = os.scriptdir()})

local HERE = os.scriptdir()
local SCHEMA = path.join(HERE, "..", "schema", "options.json")
local TEMPLATE_SETS = path.join(HERE, "..", "templates")

local function fail(message)
    raise("uigen: " .. message)
end

local function default_text(value)
    if type(value) == "string" then
        return "\"" .. value .. "\""
    end
    return json.encode(value)
end

local function schema()
    return json.decode(io.readfile(SCHEMA))
end

local function option_named(name)
    for _, option in ipairs(schema().options) do
        if option.name == name then
            return option
        end
    end
    return nil
end

local function option_for_flag(flag)
    for _, option in ipairs(schema().options) do
        if option.flag ~= "" and option.flag == flag then
            return option
        end
    end
    return nil
end

local function check(option, value, origin)
    if option.type == "string" then
        if type(value) ~= "string" then
            fail(origin .. " '" .. option.name .. "' is a string")
        end
        if option.values then
            local allowed = false
            for _, item in ipairs(option.values) do
                allowed = allowed or item == value
            end
            if not allowed then
                fail(origin .. " '" .. option.name .. "' is one of " .. table.concat(option.values, ", "))
            end
        end
    elseif option.type == "object" then
        if type(value) ~= "table" then
            fail(origin .. " '" .. option.name .. "' is an object")
        end
        for key, item in pairs(value) do
            if type(key) ~= "string" or type(item) ~= "string" then
                fail(origin .. " '" .. option.name .. "' maps strings to strings")
            end
        end
    end
end

local function finish(values)
    local root = values.root
    local set = path.join(TEMPLATE_SETS, values.generator, "screen")
    if not os.isdir(set) then
        fail("no template set for generator " .. values.generator)
    end
    values.template_set = set
    values.template_override = values.templateDir ~= "" and path.join(root, values.templateDir) or nil
    values.output_dir = path.is_absolute(values.output) and values.output or path.join(root, values.output)
    values.screens_dir = path.join(root, values.screens)
    values.plugins_file = values.plugins ~= "" and path.join(root, values.plugins) or nil
    if values.fidelity == nil and values.fidelityModule ~= "" then
        values.fidelity = import(values.fidelityModule, {rootdir = root}).tokens()
    end
    return values
end

function settings_for(root, config, overrides)
    local values = {}
    for _, option in ipairs(schema().options) do
        values[option.name] = option.default
    end
    if config then
        if not os.isfile(config) then
            fail("config file " .. config .. " does not exist")
        end
        for key, value in pairs(json.decode(io.readfile(config))) do
            local option = option_named(key)
            if not option then
                fail(config .. " has no option '" .. tostring(key) .. "'; run config-help")
            end
            check(option, value, config)
            values[key] = value
        end
    end
    for key, value in pairs(overrides or {}) do
        if key == "fidelity" and type(value) == "table" then
            values.fidelity = value
        else
            local option = option_named(key)
            if not option then
                fail("no option '" .. tostring(key) .. "'; run config-help")
            end
            check(option, value, "option")
            values[key] = value
        end
    end
    values.root = root
    return finish(values)
end

function generate(settings)
    templates.configure(settings.template_set, settings.template_override)
    screen.generate_specs(settings)
    return settings.output_dir
end

function manifest_settings(file)
    local m = manifest.load(file)
    local settings = settings_for(m.root, m.config, m.overrides)
    settings.specs = m.specs
    local edges = manifest.check(m, settings)
    return settings, m, edges
end

function generate_manifest(file)
    return generate((manifest_settings(file)))
end

function manifest_main(args)
    local mode = "generate"
    for index = 2, #args do
        if args[index] == "--check" then
            mode = "check"
        elseif args[index] == "--graph" then
            mode = "graph"
        else
            fail("unknown argument '" .. tostring(args[index]) .. "' for a manifest; --check and --graph are the flags")
        end
    end
    local settings, m, edges = manifest_settings(args[1])
    if mode == "graph" then
        print(manifest.graph_text(edges))
        return
    end
    if mode == "check" then
        print("uigen manifest " .. m.label .. ": " .. #m.screens .. " screen(s), " .. #edges .. " navigation edge(s), no problems")
        return
    end
    return generate(settings)
end

function config_help()
    local lines = {
        "uigen options. A config file (uigen.json at the root unless --config names another) sets them by name; a flag overrides the file.",
    }
    for _, option in ipairs(schema().options) do
        local flag = option.flag ~= "" and option.flag or "config file only"
        local kind = option.type
        if option.values then
            kind = kind .. ", one of " .. table.concat(option.values, "|")
        end
        lines[#lines + 1] = option.name .. "  " .. flag .. "  " .. kind .. ", default " .. default_text(option.default)
        lines[#lines + 1] = "    " .. option.description
    end
    return table.concat(lines, "\n")
end

function main(...)
    local args = {...}
    if args[1] ~= nil and args[1]:sub(-5) == ".json" then
        return manifest_main(args)
    end
    local root = os.projectdir()
    local config = nil
    local explicit = false
    local overrides = {}
    local index = 1
    while index <= #args do
        local arg = args[index]
        if arg == "--config-help" then
            print(config_help())
            return
        elseif arg == "--root" or arg == "--config" then
            index = index + 1
            if args[index] == nil then
                fail(arg .. " needs a value")
            end
            if arg == "--root" then
                root = args[index]
            else
                config = args[index]
                explicit = true
            end
        else
            local option = option_for_flag(arg)
            if not option then
                fail("unknown argument '" .. tostring(arg) .. "'; run config-help")
            end
            index = index + 1
            if args[index] == nil then
                fail(arg .. " needs a value")
            end
            overrides[option.name] = args[index]
        end
        index = index + 1
    end
    if not explicit then
        config = path.join(root, "uigen.json")
        if not os.isfile(config) then
            config = nil
        end
    end
    return generate(settings_for(root, config, overrides))
end
