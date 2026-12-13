-- The generated sources the app, demo, mock and host targets share. xmake loads each target's on_load in the
-- same process, so every generator runs once per build, whichever target asks first. A target only adds the
-- files and include directories these functions return. The one input a second target reads differently
-- (uigen: the app manifest or the host's uigen.json) keeps its own key.

local done = {}

local function generated(name)
    return path.join(os.projectdir(), "build", "generated", name)
end

-- Runs `run` the first time `key` is asked for in this process, then returns `dirs` every time.
local function run_once(key, dirs, run)
    if not done[key] then
        run()
        done[key] = true
    end
    return dirs
end

-- The TDLib classes, their senders and the host's fixtures, from tdlib/td_api.tl, in one run.
function tdlib()
    local dirs = {headers = generated("tdlib"), senders = generated("tdlib-senders"), fixtures = generated("tdlib-fixtures")}
    return run_once("tdlib", dirs, function ()
        import("tools.tdlib.generate", {rootdir = os.projectdir()}).generate(path.join(os.projectdir(), "tdlib", "td_api.tl"), dirs.headers, {xmake_lua = path.join(os.projectdir(), "xmake.lua"), senders_dir = dirs.senders, encode_all = true, fixtures_dir = dirs.fixtures})
    end)
end

function strings()
    local dir = generated("strings")
    return run_once("strings", dir, function ()
        import("tools.strings.generate", {rootdir = os.projectdir()}).generate(os.projectdir(), dir)
    end)
end

function localization()
    local dir = generated("localization")
    return run_once("localization", dir, function ()
        import("tools.localization.generate", {rootdir = os.projectdir()}).generate(os.projectdir(), dir)
    end)
end

function chat_events()
    local dir = generated("chat_events")
    return run_once("chat_events", dir, function ()
        import("tools.chat_events.generate", {rootdir = os.projectdir()}).generate(os.projectdir(), dir)
    end)
end

function services()
    local dir = generated("services")
    return run_once("services", dir, function ()
        import("tools.services.generate", {rootdir = os.projectdir()}).generate(os.projectdir(), dir)
    end)
end

function notifications()
    local dir = generated("notifications")
    return run_once("notifications", dir, function ()
        import("tools.notifications.generate", {rootdir = os.projectdir()}).generate(os.projectdir(), dir)
    end)
end

function preferences()
    local dir = generated("preferences")
    return run_once("preferences", dir, function ()
        import("tools.preferences.generate", {rootdir = os.projectdir()}).generate(os.projectdir(), dir)
    end)
end

function demo()
    local dir = generated("demo")
    return run_once("demo", dir, function ()
        import("tools.demo.generate", {rootdir = os.projectdir()}).generate(os.projectdir(), dir)
    end)
end

function gallery()
    local dir = generated("gallery")
    return run_once("gallery", dir, function ()
        import("tools.screens.gallery", {rootdir = os.projectdir()}).generate(os.projectdir(), dir)
    end)
end

function variants()
    return run_once("variants", generated("coverage"), function ()
        import("tools.tdlib.variants", {rootdir = os.projectdir()}).generate(os.projectdir())
    end)
end

-- The uigen runtime is copied the same way for every target.
function uigen_runtime()
    local dir = generated("uigen")
    return run_once("uigen_runtime", dir, function ()
        import("library.uigen.generator.copy", {rootdir = os.projectdir()}).copy(path.join(os.projectdir(), "library", "uigen", "runtime"), dir, "TG")
    end)
end

-- The screens of the app, from uigen.app.json.
function uigen_app()
    local dir = generated("uigen_screens")
    return run_once("uigen_app", dir, function ()
        import("library.uigen.generator.generate", {rootdir = os.projectdir()}).generate_manifest(path.join(os.projectdir(), "uigen.app.json"))
    end)
end

-- The screens the host tests compile, from uigen.json.
function uigen_host()
    local dir = generated("uigen_screens")
    return run_once("uigen_host", dir, function ()
        local uigen_generate = import("library.uigen.generator.generate", {rootdir = os.projectdir()})
        uigen_generate.generate(uigen_generate.settings_for(os.projectdir(), path.join(os.projectdir(), "uigen.json")))
    end)
end
