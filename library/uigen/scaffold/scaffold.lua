local json = import("core.base.json")
local templates = import("generator.template_render", {rootdir = path.join(os.scriptdir(), "..")})
local generate = import("generator.generate", {rootdir = path.join(os.scriptdir(), "..")})
local manifest = import("generator.manifest", {rootdir = path.join(os.scriptdir(), "..")})
local emit = import("editor.emit", {rootdir = path.join(os.scriptdir(), "..")})

local TEMPLATE_SET = path.join(os.scriptdir(), "..", "templates", "scaffold")
local GRAMMAR = json.decode(io.readfile(path.join(os.scriptdir(), "..", "schema", "manifest.json")))
local SCREEN_ID = GRAMMAR.keys.screens.propertyNames.pattern
local APP_NAME = "^[A-Za-z][A-Za-z0-9_]*$"
local PREFIX = "^[A-Z][A-Za-z0-9]*$"

local function fail(message)
    raise("uigen: " .. message)
end

local function title_of(id)
    local words = {}
    for word in id:gmatch("[^_]+") do
        table.insert(words, word)
    end
    local text = table.concat(words, " ")
    return text:sub(1, 1):upper() .. text:sub(2)
end

local function camel_of(id)
    local out = {}
    for word in id:gmatch("[^_]+") do
        out[#out + 1] = word:sub(1, 1):upper() .. word:sub(2)
    end
    return table.concat(out)
end

local function screen_values(id)
    local name = camel_of(id)
    return {
        id = id,
        name = name,
        title = title_of(id),
        screen_title = "title={{key: \"" .. name .. ".Title\"}}",
    }
end

local function render(name, values)
    templates.configure(TEMPLATE_SET, nil)
    return templates.file(name, values)
end

local function write_all(root, files)
    local written = {}
    for rel, text in pairs(files) do
        local file = path.join(root, rel)
        os.mkdir(path.directory(file))
        io.writefile(file, text, {encoding = "binary"})
        table.insert(written, file)
    end
    return written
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

local function verify_app(root)
    local problems = {}
    for _, name in ipairs({"uigen.app.json", "uigen.json"}) do
        for _, problem in ipairs(emit.validate_file(path.join(root, name), path.join(os.scriptdir(), "..", "editor"))) do
            table.insert(problems, problem)
        end
    end
    if #problems > 0 then
        fail("the scaffolded app does not match its editor schemas: " .. table.concat(problems, "; "))
    end
    generate.manifest_settings(path.join(root, "uigen.app.json"))
end

function new_app(dir, app, prefix)
    if not app:match(APP_NAME) then
        fail("the app name " .. app .. " is a letter, then letters, digits or underscores")
    end
    if not prefix:match(PREFIX) then
        fail("the prefix " .. prefix .. " is an uppercase letter, then letters or digits")
    end
    local root = path.absolute(dir)
    local created = not os.isdir(root)
    if not created and #os.files(path.join(root, "**")) > 0 then
        fail(root .. " is not empty; new-app needs an empty directory")
    end
    local values = screen_values("sample")
    values.app = app
    values.prefix = prefix
    local files = {
        ["uigen.app.json"] = render("app_manifest.json", values),
        ["uigen.json"] = render("uigen.json", values),
        [path.join("screens", "sample", "sample.tsx")] = render("screen.tsx", values),
        [path.join("styles", "app.ts")] = render("styles.ts", values),
        [path.join("tokens", "fidelity.lua")] = render("fidelity.lua", values),
        [path.join("app", "objc", prefix .. "Strings.h")] = render("strings.h", values),
        [path.join("app", "objc", prefix .. "Strings.m")] = render("strings.m", values),
        [path.join("app", "objc", prefix .. "SampleDelegate.h")] = render("delegate.h", values),
        [path.join("app", "objc", prefix .. "SampleDelegate.m")] = render("delegate.m", values),
    }
    local written = write_all(root, files)
    local failure = attempt(function ()
        verify_app(root)
    end)
    if failure ~= nil then
        for _, file in ipairs(written) do
            os.tryrm(file)
        end
        if created then
            os.tryrm(root)
        end
        fail("new-app did not produce a valid app: " .. failure)
    end
    return root
end

function new_screen(manifest_file, id)
    if not id:match(SCREEN_ID) then
        fail("the screen id " .. id .. " is lower_snake_case: a letter, then letters, digits or underscores")
    end
    local m = manifest.load(manifest_file)
    for _, item in ipairs(m.screens) do
        if item.id == id then
            fail(id .. " is already a screen in " .. m.label)
        end
    end
    local screens = m.overrides.screens or "screens"
    local ref = screens .. "/" .. id .. "/" .. id .. ".tsx"
    local file = path.join(m.root, ref)
    if os.isfile(file) then
        fail(ref .. " already exists; the screen is not added")
    end
    local original = io.readfile(m.file, {encoding = "binary"})
    local data = json.decode(original)
    data.screens[id] = {["$ref"] = ref}
    local text = render("screen.tsx", screen_values(id))
    os.mkdir(path.directory(file))
    io.writefile(file, text, {encoding = "binary"})
    io.writefile(m.file, emit.encode(data, 0) .. "\n", {encoding = "binary"})
    local failure = attempt(function ()
        generate.manifest_settings(m.file)
    end)
    if failure ~= nil then
        io.writefile(m.file, original, {encoding = "binary"})
        os.tryrm(file)
        fail("new-screen " .. id .. " did not produce a valid manifest: " .. failure)
    end
    return ref
end

function main(...)
    local args = {...}
    local command = args[1]
    if command == "new-app" then
        local dir = args[2]
        if dir == nil then
            fail("new-app needs a directory")
        end
        local app = path.filename(path.absolute(dir))
        local prefix = "UG"
        local index = 3
        while index <= #args do
            if args[index] == "--app" then
                app = args[index + 1]
            elseif args[index] == "--prefix" then
                prefix = args[index + 1]
            else
                fail("unknown argument '" .. tostring(args[index]) .. "'; new-app takes --app and --prefix")
            end
            if args[index + 1] == nil then
                fail(args[index] .. " needs a value")
            end
            index = index + 2
        end
        local root = new_app(dir, app, prefix)
        print("uigen app scaffolded in " .. root .. "; its manifest and config pass the checks")
    elseif command == "new-screen" then
        if args[2] == nil or args[3] == nil then
            fail("new-screen takes a manifest and a screen id")
        end
        local ref = new_screen(args[2], args[3])
        print("uigen screen " .. args[3] .. " added as " .. ref .. " and listed in the manifest; implement its bridge methods (load, setLabel, content) and its title string (" .. camel_of(args[3]) .. ".Title) by hand")
    else
        fail("scaffold takes new-app <dir> [--app NAME] [--prefix P] or new-screen <manifest> <id>")
    end
end
