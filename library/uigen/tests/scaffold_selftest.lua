local ROOT = path.absolute(path.join(os.scriptdir(), "..", ".."))
local scaffold = import("scaffold.scaffold", {rootdir = path.join(ROOT, "uigen")})
local generate = import("generator.generate", {rootdir = path.join(ROOT, "uigen")})
local validator = import("editor.validate", {rootdir = path.join(ROOT, "uigen")})
local json = import("core.base.json")

local EDITOR = path.join(ROOT, "uigen", "editor")

local checks, failures = 0, 0

local function expect(condition, label, detail)
    checks = checks + 1
    if not condition then
        failures = failures + 1
        io.write("FAIL " .. label .. (detail and (": " .. detail) or "") .. "\n")
    end
end

local function has(text, piece)
    return text:find(piece, 1, true) ~= nil
end

local function failure_of(action)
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

local function refused(label, fragment, action)
    local failure = failure_of(action)
    expect(failure ~= nil and has(failure, fragment), label, failure or "accepted")
end

local function read_manifest(file)
    return json.decode(io.readfile(file))
end

local work = path.join(os.tmpdir(), "uigen-scaffold-selftest")
os.tryrm(work)
os.mkdir(work)

local app = path.join(work, "acme")
scaffold.new_app(app, "Acme", "AC")

local manifest_file = path.join(app, "uigen.app.json")
local config_file = path.join(app, "uigen.json")
for _, rel in ipairs({"uigen.app.json", "uigen.json", "screens/sample/sample.tsx", "styles/app.ts", "tokens/fidelity.lua", "app/objc/ACStrings.h", "app/objc/ACStrings.m", "app/objc/ACSampleDelegate.h", "app/objc/ACSampleDelegate.m"}) do
    expect(os.isfile(path.join(app, rel)), "new-app writes " .. rel)
end

local manifest_schema = json.decode(io.readfile(path.join(EDITOR, "uigen.manifest.schema.json")))
local options_schema = json.decode(io.readfile(path.join(EDITOR, "uigen.schema.json")))
expect(#validator.validate(manifest_schema, read_manifest(manifest_file)) == 0, "the scaffolded manifest matches its schema")
expect(#validator.validate(options_schema, read_manifest(config_file)) == 0, "the scaffolded uigen.json matches its schema")
expect(read_manifest(manifest_file).app == "Acme", "the app name is written into the manifest")

generate.generate_manifest(manifest_file)
local output = path.join(app, "build", "generated", "uigen_screens")
for _, rel in ipairs({"ACSampleController.m", "ACSampleController.h", "ACSampleBridge.h", "ACSampleContent.h"}) do
    expect(os.isfile(path.join(output, rel)), "the scaffolded app generates " .. rel)
end

local stub = path.join(app, "app", "objc", "ACSampleDelegate.m")
local objc = path.join(app, "app", "objc")
expect(os.execv("xcrun", {"clang", "-fsyntax-only", "-fobjc-arc", "-Wall", "-Werror", "-I", output, "-I", objc, stub}, {try = true}) == 0,
    "the hand-written delegate stub compiles against the generated bridge and content")
expect(os.execv("xcrun", {"clang", "-fsyntax-only", "-fobjc-arc", "-Wall", "-Werror", "-I", objc, path.join(objc, "ACStrings.m")}, {try = true}) == 0,
    "the scaffolded strings compile")

generate.manifest_settings(manifest_file)
scaffold.new_screen(manifest_file, "detail")
expect(os.isfile(path.join(app, "screens", "detail", "detail.tsx")), "new-screen writes the screen file from the template")
expect(read_manifest(manifest_file).screens.detail ~= nil, "new-screen lists the screen in the manifest")
expect(read_manifest(manifest_file).screens.detail["$ref"] == "screens/detail/detail.tsx", "the listed screen points at its file")
generate.generate_manifest(manifest_file)
expect(os.isfile(path.join(output, "ACDetailController.m")), "the new screen generates its controller")

refused("a screen that is already listed is refused", "is already a screen", function ()
    scaffold.new_screen(manifest_file, "sample")
end)
refused("a screen id that is not lower_snake_case is refused", "is lower_snake_case", function ()
    scaffold.new_screen(manifest_file, "Bad")
end)

io.writefile(path.join(app, "screens", "extra", "extra.tsx"), "not a spec")
local before = io.readfile(manifest_file, {encoding = "binary"})
refused("a screen file that exists is refused without touching the manifest", "already exists", function ()
    scaffold.new_screen(manifest_file, "extra")
end)
expect(io.readfile(manifest_file, {encoding = "binary"}) == before, "a refused new-screen leaves the manifest byte for byte as it was")

refused("new-app refuses a directory that has files", "is not empty", function ()
    scaffold.new_app(app, "Acme", "AC")
end)
refused("new-app refuses an app name that is not an identifier", "app name", function ()
    scaffold.new_app(path.join(work, "bad_app"), "1acme", "AC")
end)
refused("new-app refuses a prefix that is not uppercase", "prefix", function ()
    scaffold.new_app(path.join(work, "bad_prefix"), "Acme", "ac")
end)
expect(not os.isdir(path.join(work, "bad_app")), "a refused new-app writes nothing")

local cli = path.join(work, "beta")
scaffold.main("new-app", cli, "--app", "Beta", "--prefix", "BT")
expect(read_manifest(path.join(cli, "uigen.app.json")).app == "Beta", "the command line takes --app")
expect(os.isfile(path.join(cli, "app", "objc", "BTSampleDelegate.h")), "the command line takes --prefix")
refused("an unknown scaffold command is refused", "scaffold takes", function ()
    scaffold.main("bogus")
end)

os.tryrm(work)

io.write(string.format("uigen scaffold self-test: %d check(s), %d failure(s)\n", checks, failures))
if failures > 0 then
    raise("%s", "uigen scaffold self-test failed")
end
