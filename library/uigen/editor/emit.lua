local json = import("core.base.json")
local checker = import("spec.checker", {rootdir = path.join(os.scriptdir(), "..")})
local dts = import("spec.dts", {rootdir = path.join(os.scriptdir(), "..")})
local validator = import("validate", {rootdir = os.scriptdir()})

local SCHEMA = path.join(os.scriptdir(), "..", "schema")
local CATALOG = path.join(SCHEMA, "catalog.json")
local DRAFT = "https://json-schema.org/draft/2020-12/schema"

local function read_schema(name)
    return json.decode(io.readfile(path.join(SCHEMA, name)))
end

local function option_named(options, name)
    for _, option in ipairs(options.options) do
        if option.name == name then
            return option
        end
    end
    raise("uigen: schema/options.json has no option '" .. name .. "'")
end

local function is_array(value)
    local total = 0
    for _ in pairs(value) do
        total = total + 1
    end
    return total > 0 and total == #value
end

local function sorted_names(map)
    local names = {}
    for name in pairs(map) do
        table.insert(names, name)
    end
    table.sort(names)
    return names
end

local ESCAPES = {['"'] = '\\"', ["\\"] = "\\\\", ["\n"] = "\\n", ["\t"] = "\\t"}

local function quote(text)
    local body = (text:gsub("[%c\"\\]", function (c)
        return ESCAPES[c] or string.format("\\u%04x", c:byte())
    end))
    return "\"" .. body .. "\""
end

function encode(value, depth)
    local pad = string.rep("  ", depth)
    local inner = string.rep("  ", depth + 1)
    if type(value) == "string" then
        return quote(value)
    end
    if type(value) ~= "table" then
        return tostring(value)
    end
    if is_array(value) then
        local items = {}
        for _, item in ipairs(value) do
            table.insert(items, inner .. encode(item, depth + 1))
        end
        return "[\n" .. table.concat(items, ",\n") .. "\n" .. pad .. "]"
    end
    local members = {}
    for _, name in ipairs(sorted_names(value)) do
        table.insert(members, inner .. quote(name) .. ": " .. encode(value[name], depth + 1))
    end
    if #members == 0 then
        return "{}"
    end
    return "{\n" .. table.concat(members, ",\n") .. "\n" .. pad .. "}"
end

local function options_schema()
    local options = read_schema("options.json")
    local properties = {}
    for _, option in ipairs(options.options) do
        local property = {description = option.description, default = option.default}
        if option.type == "object" then
            property.type = "object"
            property.additionalProperties = {type = "string"}
        else
            property.type = option.type
        end
        if option.values then
            property.enum = option.values
        end
        properties[option.name] = property
    end
    return {
        ["$schema"] = DRAFT,
        title = "uigen.json",
        description = "Options of the uigen generator, read from uigen.json at the app's root. A flag of generate.lua overrides a name here.",
        type = "object",
        additionalProperties = false,
        properties = properties,
    }
end

local function manifest_schema()
    local options = read_schema("options.json")
    local grammar = read_schema("manifest.json")
    local properties = {}
    for name, property in pairs(grammar.keys) do
        local copy = {}
        for key, value in pairs(property) do
            copy[key] = value
        end
        if copy.enum_option then
            copy.enum = option_named(options, copy.enum_option).values
            copy.enum_option = nil
        end
        properties[name] = copy
    end
    return {
        ["$schema"] = DRAFT,
        title = "uigen.app.json",
        description = "The uigen app manifest: the app's screens, their spec files, the classes they navigate to and the generator options.",
        type = "object",
        additionalProperties = false,
        required = grammar.required,
        properties = properties,
    }
end

function files()
    local catalog = checker.load_catalog(CATALOG)
    return {
        ["uigen.d.ts"] = dts.emit_uigen(catalog),
        ["uigen.schema.json"] = encode(options_schema(), 0) .. "\n",
        ["uigen.manifest.schema.json"] = encode(manifest_schema(), 0) .. "\n",
    }
end

function write(dir)
    os.mkdir(dir)
    for name, text in pairs(files()) do
        io.writefile(path.join(dir, name), text, {encoding = "binary"})
    end
end

function stale(dir)
    local problems = {}
    local expected = files()
    for _, name in ipairs(sorted_names(expected)) do
        local file = path.join(dir, name)
        if not os.isfile(file) then
            table.insert(problems, name .. " is missing")
        elseif io.readfile(file, {encoding = "binary"}) ~= expected[name] then
            table.insert(problems, name .. " is out of date")
        end
    end
    return problems
end

local SCHEMA_OF = {["uigen.app.json"] = "uigen.manifest.schema.json", ["uigen.json"] = "uigen.schema.json"}

function validate_file(file, dir)
    local name = path.filename(file)
    local schema_name = SCHEMA_OF[name]
    if not schema_name then
        raise("uigen: " .. name .. " has no editor schema; only uigen.app.json and uigen.json are validated")
    end
    local schema = json.decode(io.readfile(path.join(dir, schema_name)))
    local value = json.decode(io.readfile(file))
    return validator.validate(schema, value, name)
end

function main(...)
    local args = {...}
    local dir = os.scriptdir()
    local checking = false
    local validating = nil
    local index = 1
    while index <= #args do
        local arg = args[index]
        if arg == "--check" then
            checking = true
        elseif arg == "--validate" then
            index = index + 1
            if args[index] == nil then
                raise("uigen: --validate needs a file")
            end
            validating = path.absolute(args[index])
        elseif arg == "--out" then
            index = index + 1
            if args[index] == nil then
                raise("uigen: --out needs a directory")
            end
            dir = path.absolute(args[index])
        else
            raise("uigen: unknown argument '" .. tostring(arg) .. "'; the flags are --out and --check")
        end
        index = index + 1
    end
    if validating then
        local problems = validate_file(validating, dir)
        if #problems > 0 then
            raise("uigen: " .. path.filename(validating) .. " does not match its editor schema:\n  " .. table.concat(problems, "\n  "))
        end
        print(path.filename(validating) .. " matches its editor schema")
        return
    end
    if checking then
        local problems = stale(dir)
        if #problems > 0 then
            raise("uigen: the editor files in " .. dir .. " are not current: " .. table.concat(problems, ", ") .. "; run emit.lua to refresh them")
        end
        print("uigen editor files in " .. dir .. " are current")
        return
    end
    write(dir)
    print("uigen editor files written to " .. dir)
end
