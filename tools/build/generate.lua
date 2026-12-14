local done = {}

local function generated(name)
    return path.join(os.projectdir(), "build", "generated", name)
end

local function run_once(key, dirs, run)
    if not done[key] then
        run()
        done[key] = true
    end
    return dirs
end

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

function uigen_runtime()
    local dir = generated("uigen")
    return run_once("uigen_runtime", dir, function ()
        import("library.uigen.generator.copy", {rootdir = os.projectdir()}).copy(path.join(os.projectdir(), "library", "uigen", "runtime"), dir, "TG")
    end)
end

function uigen_app()
    local dir = generated("uigen_screens/app")
    return run_once("uigen_app", dir, function ()
        local uigen_generate = import("library.uigen.generator.generate", {rootdir = os.projectdir()})
        local settings = uigen_generate.manifest_settings(path.join(os.projectdir(), "uigen.app.json"))
        settings.output_dir = dir
        uigen_generate.generate(settings)
    end)
end

function uigen_host()
    local dir = generated("uigen_screens/host")
    return run_once("uigen_host", dir, function ()
        local uigen_generate = import("library.uigen.generator.generate", {rootdir = os.projectdir()})
        local settings = uigen_generate.settings_for(os.projectdir(), path.join(os.projectdir(), "uigen.json"))
        settings.output_dir = dir
        uigen_generate.generate(settings)
    end)
end

function update_replay()
    local dir = generated("update_replay")
    return run_once("update_replay", dir, function ()
        local tests = path.join(os.projectdir(), "tests")
        import("update_replay.globals", {rootdir = tests}).generate(os.projectdir(), dir)
        import("update_replay.fixtures", {rootdir = tests}).generate(os.projectdir(), dir)
    end)
end

function chat_rows()
    local dir = generated("chat_rows")
    return run_once("chat_rows", dir, function ()
        import("chat_rows.fixtures", {rootdir = path.join(os.projectdir(), "tests")}).generate(os.projectdir(), dir)
    end)
end

function notification_catalog()
    local dir = generated("notification_catalog")
    return run_once("notification_catalog", dir, function ()
        import("notification_catalog.roundtrip", {rootdir = path.join(os.projectdir(), "tests")}).generate(os.projectdir(), dir)
    end)
end
