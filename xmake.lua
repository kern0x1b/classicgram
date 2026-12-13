set_project("itglegacy")
set_version("1.1.0")
set_policy("package.requires_lock", true)
set_policy("package.librarydeps.strict_compatibility", true)

local revenant = os.getenv("REVENANT_PATH") or ""
if revenant == "" or not os.isfile(path.join(revenant, "toolchain", "addon.lua")) then
    printf("REVENANT_PATH must name a revenant checkout, the directory that holds toolchain/addon.lua and xmakew; it is %s\n", revenant == "" and "unset" or revenant)
end
-- The pin of revenant is the commit xmake-requires.lock records for this repository; REVENANT_PATH is a checkout of it.
add_repositories("revenant https://github.com/kern0x1b/revenant.git main")
add_addons("revenant", {sourcedir = path.join(revenant, "toolchain")})
set_config("apple_minimum", "6.0")
includes("@addon/revenant/apple-ios")
on_config(function () import("@addon.revenant.binding", {anonymous = true}).check() end)

set_allowedplats("iphoneos")
set_allowedarchs("iphoneos|armv7", "iphoneos|arm64")
set_defaultplat("iphoneos")
set_defaultarchs("iphoneos|armv7")

includes("xmake/packages.lua")

local dependencies = {
    {"ogg", "1.3.6+7.g06a5e02"},
    {"opus", "1.6.1+68.g503d81b"},
    {"opusfile", "0.12+59.g6dfd29e"},
    {"libopusenc", "0.3+14.g3c65f44"},
    {"webp", "1.6.0+258.g6ff2f43"},
    {"libvpx", "1.17.0+60.gfcc9ba8"},
    {"libwebm", "1.0.0.32+7.g6184f44"},
    {"libyuv", "1971+2dd4257"},
    {"tdlib", "1.8.71"},
    {"qrcodegen", "1.8.0+31.g3c6d0b3"},
    -- revenant's version is the one its pinned recipes list (xmake-requires.lock); "" leaves it out of the require string.
    -- No configs here: a configs table in add_requires is part of the lock key (revenant@libcxx#5a7b3a05), which the
    -- lock does not hold. libcxx's packaged=true comes from add_requireconfs below, which also reaches the top level.
    {"openssl", "", "revenant@"},
    {"libcxx", "", "revenant@"},
}

add_requires("tgcalls 2026.6.15+e306932", {alias = "tgcalls"})
-- The Backports come from the package, which carries every architecture of a universal app; the libraries named are
-- the ones the app links, and the package brings what they use. The configs sit in add_requires, as revenant's
-- out-of-tree guide has them: an add_requireconfs("backports") would replace the one the apple-ios include sets the SDK with.
add_requires("revenant@backports", {alias = "backports", configs = {libraries = "AVFoundationBackports,GraphicsBackports,FoundationBackports"}})

local packages = {}
for _, dependency in ipairs(dependencies) do
    local name = (dependency[3] or "") .. dependency[1]
    local requirement = dependency[2] == "" and name or (name .. " " .. dependency[2])
    add_requires(requirement, {alias = dependency[1], configs = dependency[4]})
    table.insert(packages, dependency[1])
end
add_requireconfs("**.libcxx", {configs = {packaged = true}})
add_requireconfs("libcxx", {configs = {packaged = true}})

local function source_include_dirs()
    local skipped = {"src/Resources/images", "src/Resources/AppIcon", "src/Resources/Localization", "src/CallsEngine"}
    local dirs = {}
    for _, dir in ipairs(os.dirs(path.join(os.scriptdir(), "src", "**"))) do
        local relative = path.relative(dir, os.scriptdir())
        local keep = relative ~= "src/Resources"
        for _, prefix in ipairs(skipped) do
            if relative == prefix or relative:startswith(prefix .. "/") then
                keep = false
            end
        end
        if keep then
            table.insert(dirs, relative)
        end
    end
    table.sort(dirs)
    return dirs
end

target("TGCallsEngine")
    add_rules("@addon/revenant/library")
    set_license("GPL-3.0")
    set_policy("check.target_package_licenses", false)
    add_files("src/CallsEngine/*.mm")
    add_includedirs("src/CallsEngine", "src/Calls")
    add_packages("tgcalls", "opus", "libvpx", "openssl", "libcxx")
    set_languages("cxx20")
    add_mxxflags("-Os", "-fPIC", "-fobjc-arc", "-fvisibility=hidden", "-fvisibility-inlines-hidden", "-Wall", "-Wno-deprecated-declarations")
    add_frameworks("Foundation", "UIKit", "AVFoundation", "AudioToolbox", "CoreAudio", "CoreVideo", "CoreMedia", "Security", "SystemConfiguration", "CFNetwork")
    add_syslinks("z")
    add_shflags("-Wl,-dead_strip", "-nostdlib++", "-Wl,-exported_symbol,_OBJC_CLASS_$_TGCallsEngineSession", "-Wl,-exported_symbol,_OBJC_METACLASS_$_TGCallsEngineSession", {force = true})
target_end()

target("tdjson-mock")
    add_rules("@addon/revenant/library")
    set_default(false)
    set_basename("tdjson")
    add_files("demo/mock/tdjson.m", "demo/mock/tg_demo_session.m", "demo/mock/tg_demo_index.m", "tools/tdlib/fake/runtime/tg_demo_query.m")
    add_includedirs("demo/mock", "tools/tdlib/fake/runtime")
    add_frameworks("Foundation")
    add_mflags("-fobjc-arc", "-fvisibility=hidden", "-Wall", "-Wno-unused-parameter")
    on_load(function (target)
        local generated = import("tools.build.generate", {rootdir = os.projectdir()}).demo()
        target:add("files", path.join(generated, "TGDemoScenario.m"))
        target:add("files", path.join(generated, "tg_demo_responder.m"))
        target:add("files", path.join(generated, "tg_demo_typed.m"))
        target:add("files", path.join(generated, "tg_demo_catalog.m"))
        target:add("includedirs", generated)
    end)
target_end()

local function telegram_application(harness, demo)
    add_rules("@addon/revenant/app")
    set_basename(demo and "TelegramDemo" or "Telegram")
    if harness or demo then
        set_default(false)
        set_targetdir(demo and "$(builddir)/demo" or "$(builddir)/harness")
        add_defines("TG_INTERNAL_BUILD")
        add_files("src/**.m|Resources/**|CallsEngine/**", "src/**.c|Resources/**|CallsEngine/**", "src/**.mm|Resources/**|CallsEngine/**")
        add_values("app.resources", "src/Resources/CustomKeys.txt")
    else
        add_values("apple.architectures", "armv7", "arm64")
        add_files("src/**.m|Resources/**|CallsEngine/**|App/AppDelegate+DebugHarness.m|App/AppDelegate+I18nDump.m|App/TGDebugHarnessRoute.m", "src/**.c|Resources/**|CallsEngine/**", "src/**.mm|Resources/**|CallsEngine/**")
        set_values("revenant.control", "packaging/control")
        add_values("revenant.licenses", "LICENSE", "NOTICE")
    end
    if demo then
        add_defines("TG_DEMO")
        add_includedirs(path.join(os.scriptdir(), "demo", "config"))
        add_files("demo/app/*.m")
        add_includedirs(path.join(os.scriptdir(), "demo", "app"))
        add_values("app.plist", "CFBundleIdentifier=com.kern0x1b.telegram.demo", "CFBundleDisplayName=Telegram DEMO")
        add_values("app.resources", "build/generated/demo/media")
        add_deps("tdjson-mock", {inherit = false})
    end
    add_includedirs(source_include_dirs())
    local common = {"-O2", "-fPIC", "-fno-modules", "-Wall", "-Wconditional-uninitialized", "-Wunreachable-code", "-Wno-macro-redefined", "-Wno-deprecated-declarations", "-Wno-error", "-Werror=switch", "-Werror=return-type"}
    add_cxflags(table.unpack(common))
    add_mxflags(table.unpack(table.join(common, {"-Wobjc-missing-super-calls", "-fobjc-arc"})))
    add_mxxflags("-fno-cxx-modules", "-std=c++14")
    add_ldflags("-Wl,-dead_strip", "-nostdlib++", "-ObjC")
    add_frameworks("UIKit", "Foundation", "CoreGraphics", "QuartzCore", "AudioToolbox", "CoreMedia", "CoreVideo", "AVFoundation", "AddressBook", "AddressBookUI", "MobileCoreServices", "ImageIO", "CoreText", "CFNetwork", "SystemConfiguration", "Security", "MapKit", "CoreLocation")
    add_packages("backports")
    add_syslinks("z", "pthread")
    local shipped = {}
    for _, name in ipairs(packages) do
        if not (demo and name == "tdlib") then
            table.insert(shipped, name)
        end
    end
    add_packages(table.unpack(shipped))
    set_values("app.plist-file", demo and "build/generated/demo/Info.plist" or "src/Resources/Info.plist")
    add_values("app.resources", "src/Resources/images", "build/generated/localization", "src/Resources/AppIcon")
    add_deps("TGCallsEngine", {inherit = false})
    add_values("app.frameworks", "libcxx", demo and "tdjson-mock" or "tdlib", "TGCallsEngine")
    set_values("revenant.entitlements", demo and "build/generated/demo/entitlements.plist" or "src/Resources/entitlements.plist")
    set_values("revenant.strip", "-S -x")
    set_values("revenant.rebind", "Frameworks/libTGCallsEngine.dylib")
    on_load(function (target)
        local gen = import("tools.build.generate", {rootdir = os.projectdir()})
        if demo then
            gen.demo()
        end
        local tdlib = gen.tdlib()
        target:add("files", path.join(tdlib.headers, "*.m"))
        target:add("files", path.join(tdlib.senders, "*.m"))
        target:add("includedirs", tdlib.headers)
        target:add("includedirs", gen.strings())
        gen.localization()
        target:add("files", path.join(gen.chat_events(), "*.m"))
        local services = gen.services()
        target:add("files", path.join(services, "*.m"))
        target:add("includedirs", services)
        local notifications = gen.notifications()
        target:add("files", path.join(notifications, "*.m"))
        target:add("includedirs", notifications)
        local preferences = gen.preferences()
        target:add("files", path.join(preferences, "*.m"))
        target:add("includedirs", preferences)
        local uigen = gen.uigen_runtime()
        target:add("files", path.join(uigen, "*.m"))
        target:add("includedirs", uigen)
        local uigen_screens = gen.uigen_app()
        target:add("files", path.join(uigen_screens, "*.m"))
        target:add("includedirs", uigen_screens)
    end)
    on_config(function (target)
        if not demo and not os.isfile(path.join(os.projectdir(), "src", "Resources", "Config", "tg_config.h")) then
            raise("src/Resources/Config/tg_config.h is missing: copy src/Resources/Config/tg_config.h.example to it and fill in the API credentials, or run xmake lua scripts/worktree-prepare.lua in a worktree")
        end
    end)
end

target("Telegram")
    telegram_application(false)
target_end()

target("Telegram-harness")
    telegram_application(true)
target_end()

target("Telegram-demo")
    telegram_application(true, true)
target_end()

target("TelegramSystemCall")
    add_rules("@addon/revenant/tweak")
    add_files("tweaks/system-call/src/TSCTweak.m")
    add_frameworks("Foundation")
    add_mflags("-O2", "-Wall", "-Wextra", "-Wno-unused-parameter", "-Wno-deprecated-declarations", "-fobjc-exceptions")
    set_values("tweak.filter", "tweaks/system-call/packaging/TelegramSystemCall.plist")
    set_values("revenant.control", "tweaks/system-call/packaging/control")
    set_values("revenant.version", "1.0")
    set_values("revenant.maintainer-scripts", "tweaks/system-call/packaging/DEBIAN")
    after_link(function (target)
        local linked = os.iorunv("xcrun", {"otool", "-L", target:targetfile()})
        if linked:find("UIKit") or linked:find("substrate") then
            raise("TelegramSystemCall links UIKit or substrate, and SpringBoard loads it before either is safe to bind")
        end
    end)
target_end()

target("telegramd")
    add_rules("@addon/revenant/daemon")
    add_files("daemon/relaunch/src/telegramd.c")
    add_frameworks("CoreFoundation")
    add_cflags("-Os", "-Wall", "-Wextra")
    set_values("revenant.entitlements", "daemon/relaunch/entitlements.plist")
    add_installfiles("daemon/relaunch/com.kern0x1b.telegramd.plist", {prefixdir = "Library/LaunchDaemons"})
    add_installfiles("daemon/relaunch/telegramd.conf", {prefixdir = "etc"})
    set_values("revenant.control", "daemon/relaunch/packaging/control")
    set_values("revenant.version", "1.0")
    set_values("revenant.maintainer-scripts", "daemon/relaunch/packaging/DEBIAN")
target_end()

target("sbdriver")
    add_rules("@addon/revenant/tweak")
    set_default(false)
    set_values("revenant.install", "/tmp")
    add_files("tools/device/sbdriver.m")
    add_frameworks("Foundation", "UIKit", "CoreGraphics")
    add_mflags("-O2", "-fno-objc-arc", "-fobjc-exceptions")
target_end()

target("screenshot")
    add_rules("@addon/revenant/daemon")
    set_default(false)
    set_values("revenant.install", "/tmp")
    add_files("tools/device/screenshot.m")
    add_frameworks("Foundation", "UIKit", "CoreGraphics")
    add_mflags("-fobjc-arc")
target_end()

local sources = {"src/**.m", "src/**.mm", "src/**.h", "src/**.c"}
local implementation = {"src/**.m", "src/**.mm"}
local headers_and_implementation = {"src/**.m", "src/**.mm", "src/**.h"}
local wire = {"src/TDLibClient/**.m", "src/TDLibClient/**.mm", "src/Wire/**.m", "src/Wire/**.mm"}
local english = "src/Resources/Localization/en.lproj/Localizable.strings"
local strings = "src/Resources/Localization/**.strings"

local function check(name, script, files, opt)
    opt = opt or {}
    target("check-" .. name)
        add_rules("@addon/revenant/check")
        set_values("check.command", os.programfile(), table.unpack(script, 2))
        if #files > 0 then
            add_values("check.files", table.unpack(files))
        end
        if opt.pass_files then
            set_values("check.pass-files", true)
        end
        if opt.needs_files then
            set_values("check.needs-files", true)
        end
    target_end()
end

check("sdk-ceiling", {"xmake", "lua", "tools/lint/lint.lua","sdk-ceiling"}, sources)
check("recursive-setters", {"xmake", "lua", "tools/lint/lint.lua","recursive-setters"}, sources)
check("layer-imports", {"xmake", "lua", "tools/lint/lint.lua","layer-imports", "--baseline-rank", "scripts/baselines/layer-rank.txt", "--baseline-screen-wall", "scripts/baselines/layer-screen-wall.txt", "--baseline-tdlib-schema", "scripts/baselines/tdlib-schema.txt"}, sources)
check("bare-ui-strings", {"xmake", "lua", "tools/lint/lint.lua","bare-ui-strings"}, table.join(implementation, {english}))
check("dead-client-api", {"xmake", "lua", "tools/lint/lint.lua","dead-client-api"}, {"src/TDLibClient/**.h", "src/TDLibClient/**.m"})
check("dead-declarations", {"xmake", "lua", "tools/lint/lint.lua","dead-declarations", "src"}, headers_and_implementation)
check("tdlib-type-names", {"xmake", "lua", "tools/lint/lint.lua","tdlib-type-names", "src"}, implementation)
check("tdlib-request-fields", {"xmake", "lua", "tools/lint/lint.lua","tdlib-request-fields"}, wire)
check("tdlib-int64-reads", {"xmake", "lua", "tools/lint/lint.lua","tdlib-int64-reads"}, wire)
check("topic-threading", {"xmake", "lua", "tools/lint/lint.lua","topic-threading", "src"}, wire)
check("text-truncation", {"xmake", "lua", "tools/lint/lint.lua","text-truncation", "src"}, implementation)
check("navbar-buttons", {"xmake", "lua", "tools/lint/lint.lua","navbar-buttons", "src"}, implementation)
check("raw-alerts", {"xmake", "lua", "tools/lint/lint.lua","raw-alerts", "src"}, implementation)
check("raw-image-contexts", {"xmake", "lua", "tools/lint/lint.lua","raw-image-contexts", "src"}, implementation)
check("grouped-background", {"xmake", "lua", "tools/lint/lint.lua","grouped-background", "src"}, implementation)
check("row-colours", {"xmake", "lua", "tools/lint/lint.lua","row-colours", "src"}, implementation)
check("lint-self-tests", {"xmake", "lua", "-P", ".", "tools/lint/lint.lua", "--self-test"}, {"tools/lint/**.lua"})
check("grouped-row-font", {"xmake", "lua", "tools/lint/lint.lua","grouped-row-font", "src"}, implementation)
check("text-field-style", {"xmake", "lua", "tools/lint/lint.lua","text-field-style", "src"}, implementation)
check("screen-backgrounds", {"xmake", "lua", "tools/lint/lint.lua","screen-backgrounds", "src", "scripts/baselines/screen-backgrounds.txt"}, implementation)
check("unset-dictionary-keys", {"xmake", "lua", "tools/lint/lint.lua","unset-dictionary-keys", "src", "", "scripts/baselines/unset-dictionary-keys.txt", "scripts/lint-legacy-keys.txt"}, headers_and_implementation)
check("centred-action-rows", {"xmake", "lua", "tools/lint/lint.lua","centred-action-rows", "src"}, implementation)
check("destructive-rows", {"xmake", "lua", "tools/lint/lint.lua","destructive-rows", "src"}, implementation)
check("grouped-captions", {"xmake", "lua", "tools/lint/lint.lua","grouped-captions", "src"}, implementation)
check("caption-reads", {"xmake", "lua", "tools/lint/lint.lua","caption-reads", "src"}, implementation)
check("preview-tables", {"xmake", "lua", "tools/lint/lint.lua","preview-tables", "src"}, implementation)
check("date-formatting", {"xmake", "lua", "tools/lint/lint.lua","date-formatting", "src"}, implementation)
check("duplicate-selectors", {"xmake", "lua", "tools/lint/lint.lua","duplicate-selectors"}, {"src/**.m"})
check("duplicate-declarations", {"xmake", "lua", "tools/lint/lint.lua","duplicate-declarations"}, {"src/**.h"})
check("compile-commands", {"xmake", "compile-commands", "-P", ".", "-o", "build/compile-commands.json", "Telegram"}, {"src/**.h"}, {needs_files = true})
check("header-standalone", {"xmake", "lua", "scripts/lint-header-standalone.lua", "--compile-commands", "build/compile-commands.json"}, {"src/**.h"}, {pass_files = true, needs_files = true})
check("bubble-geometry", {"xmake", "lua", "scripts/check-bubble-geometry.lua", "--commit-gate"},{"src/Screens/Chat/Cells/**.m", "src/Screens/Chat/Cells/**.h"}, {pass_files = true, needs_files = true})
check("image-scales", {"xmake", "lua", "tools/lint/lint.lua","image-scales"}, {"src/Resources/images/**.png"})
check("tracked-files", {"xmake", "lua", "scripts/check-tracked-files.lua"}, {"**"})
check("revenant-pin-self-test", {"xmake", "lua", "scripts/check-revenant-pin.lua", "--self-test"}, {"scripts/check-revenant-pin.lua"})
check("revenant-pin", {"xmake", "lua", "scripts/check-revenant-pin.lua"}, {"xmake.lua", "xmake-requires.lock"})
check("strings-self-test", {"xmake", "lua", "tools/strings/selftest.lua"}, {})
check("nofallback", {"xmake", "lua", "tools/strings/nofallback.lua", "--check"}, {})
check("nofallback-self-test", {"xmake", "lua", "tools/strings/nofallback.lua", "--self-test"}, {})
check("table-controller-properties", {"xmake", "lua", "tools/screens/hierarchy_check.lua"}, {})
check("screens-self-test", {"xmake", "lua", "tools/screens/selftest.lua"}, {})
check("screens-row-parity", {"xmake", "lua", "-P", ".", "tools/screens/row_parity.lua", "--check"}, {"tools/screens/row_parity.lua", "tools/screens/row_parity_screens.txt", "tests/uigen_golden/expected/*Controller.m"})
check("service-facade", {"xmake", "lua", "tools/lint/lint.lua", "service-facade"}, {"src/Services/**.h", "src/Services/**.m", "src/TDLibClient/TGClient*.h", "services/**.lua", "tools/services/**.lua", "tools/lint/service_facade.lua"})
check("feature-coverage", {"xmake", "lua", "-P", ".", "tools/coverage/coverage.lua", "--check"}, {"src/**.m", "src/**.mm", "src/**.h", "services/**.lua", "tdlib/td_api.tl", "tools/coverage/allowlist.txt"})
check("feature-repository",{"xmake", "lua", "-P", ".", "tools/tdlib/repository.lua", "--check"}, {"tdlib/td_api.tl", "tools/tdlib/route_spec.lua", "tools/tdlib/routing.lua", "tools/tdlib/repository.lua", "tools/tdlib/repository_spec.lua", "tools/lib/**.lua"})
check("feature-repository-self-test", {"xmake", "lua", "tools/tdlib/repository_selftest.lua"}, {"tools/tdlib/repository.lua", "tools/tdlib/repository_selftest.lua", "tools/tdlib/repository_spec.lua", "tools/lib/**.lua"})
check("update-routes", {"xmake", "lua", "-P", ".", "tools/lint/lint.lua", "update-routes"}, {"tdlib/td_api.tl", "tools/tdlib/route_spec.lua", "tools/tdlib/routing.lua", "tools/lint/update_routes.lua"})
check("tdlib-fixtures", {"xmake", "lua", "tools/tdlib/fixtures.lua", "--check"}, {"tdlib/td_api.tl", "tools/tdlib/fixtures.lua", "tests/chat_rows/fixtures/*.json", "tests/update_replay/fixtures/*.jsonl"})
check("chat-events",{"xmake", "lua", "-P", ".", "tools/chat_events/generate.lua", "--check"},{"tdlib/td_api.tl", "tools/chat_events/**.lua", "tools/lib/**.lua", "src/Resources/Localization/en.lproj/Localizable.strings"})
check("demo-media", {"xmake", "lua", "tools/demo/check.lua", "media"}, {"demo/media/**", "demo/scenario/*.jsonl", "tools/demo/**.lua", "tools/demo/world/*.json", "tools/demo/templates/*"})
check("demo-overlay", {"xmake", "lua", "tools/tdlib/fake/overlay.lua"}, {"tdlib/td_api.tl", "tdlib/fake.json", "tools/tdlib/fake/**.lua", "tools/tdlib/schema.lua"})
check("demo-typed", {"xmake", "lua", "tools/demo/check.lua", "typed"}, {"demo/mock/*.m", "demo/mock/*.h", "tools/demo/**.lua"})
check("demo-world", {"xmake", "lua", "tools/demo/check.lua", "world"}, {"demo/scenario/*.jsonl", "tools/demo/**.lua", "tools/demo/world/*.json", "tools/demo/words/*.txt", "tools/demo/names/*"})
check("chat-events-self-test", {"xmake", "lua", "tools/chat_events/selftest.lua"}, {"tools/chat_events/**.lua", "tools/lib/**.lua"})
check("notification-catalog", {"xmake", "lua", "tools/lint/lint.lua", "notification-catalog"}, {"src/**.m", "src/**.mm", "src/**.h", "tools/notifications/**.lua", "tools/lint/notification_catalog.lua", "scripts/baselines/notification-catalog.txt"})
check("notification-catalog-self-test", {"xmake", "lua", "tools/notifications/selftest.lua"}, {"tools/notifications/**.lua", "tools/lib/**.lua"})
check("preferences-spec", {"xmake", "lua", "-P", ".", "tools/preferences/generate.lua", "--check"}, {"tools/preferences/**.lua", "tools/lib/**.lua"})
check("preferences", {"xmake", "lua", "tools/lint/lint.lua", "preferences"}, {"src/**.m", "src/**.mm", "src/**.h", "tools/preferences/**.lua", "tools/lint/preferences.lua"})
check("guard-device-self-test", {"xmake", "lua", ".claude/hooks/guard-device.lua", "--self-test"}, {".claude/hooks/**.lua"})
check("swap-app-files-self-test", {"xmake", "lua", "-P", ".", "tools/device/swap_app_files.lua", "--self-test"}, {"tools/device/swap_app_files.lua"})
check("library-neutral", {"xmake", "lua", "tools/lint/lint.lua", "library-neutral"}, {"library/uigen/**.h", "library/uigen/**.m", "library/uigen/**.lua", "src/**.h", "src/**.m", "tools/lint/library_neutral.lua"})
check("uigen-self-test", {"xmake", "lua", "library/uigen/tests/selftest.lua"}, {"library/uigen/**.h", "library/uigen/**.m", "library/uigen/**.lua"})
check("uigen-spec-self-test", {"xmake", "lua", "library/uigen/tests/spec_selftest.lua"}, {"library/uigen/spec/**.lua", "library/uigen/tests/**.lua", "library/uigen/tests/fixtures/**", "library/uigen/schema/**"})
check("uigen-spec-checker-self-test", {"xmake", "lua", "library/uigen/tests/spec_checker_selftest.lua"}, {"library/uigen/spec/**.lua", "library/uigen/tests/**.lua", "library/uigen/tests/fixtures/**", "library/uigen/schema/**"})
check("uigen-styles-self-test", {"xmake", "lua", "library/uigen/tests/styles_selftest.lua"}, {"library/uigen/spec/**.lua", "library/uigen/tests/**.lua", "library/uigen/tests/fixtures/**"})
check("uigen-registry-self-test", {"xmake", "lua", "library/uigen/tests/registry_selftest.lua"}, {"library/uigen/spec/**.lua", "library/uigen/generator/**.lua", "library/uigen/tests/**.lua", "library/uigen/tests/fixtures/**", "library/uigen/schema/**"})
check("uigen-screen-self-test", {"xmake", "lua", "library/uigen/tests/screen_selftest.lua"}, {"library/uigen/spec/**.lua", "library/uigen/generator/**.lua", "library/uigen/tests/**.lua", "library/uigen/tests/fixtures/**", "library/uigen/schema/**", "library/uigen/templates/**"})
check("uigen-template-self-test", {"xmake", "lua", "library/uigen/tests/template_selftest.lua"}, {"library/uigen/template/**.lua", "library/uigen/generator/**.lua", "library/uigen/templates/**", "library/uigen/tests/**.lua"})
check("uigen-generate-self-test", {"xmake", "lua", "library/uigen/tests/generate_selftest.lua"}, {"library/uigen/generator/**.lua", "library/uigen/schema/**", "library/uigen/templates/**", "library/uigen/tests/**.lua", "library/uigen/tests/fixtures/**", "library/uigen/spec/**.lua", "library/uigen/template/**.lua"})
check("uigen-golden-self-test", {"xmake", "lua", "tests/uigen_golden/golden_selftest.lua"}, {"library/uigen/**.lua", "library/uigen/schema/**", "library/uigen/templates/**", "tests/uigen_golden/**", "screens/**.tsx", "tokens/fidelity.lua", "uigen.json"})
check("uigen-app-screens-self-test", {"xmake", "lua", "tests/uigen_golden/app_screens_selftest.lua"}, {"library/uigen/**.lua", "library/uigen/schema/**", "library/uigen/templates/**", "tests/uigen_golden/**", "screens/**.tsx"})
check("uigen-app-manifest-self-test", {"xmake", "lua", "tests/uigen_golden/app_manifest_selftest.lua"}, {"library/uigen/**.lua", "library/uigen/schema/**", "library/uigen/templates/**", "tests/uigen_golden/**", "screens/**.tsx", "uigen.json", "uigen.app.json"})
check("uigen-manifest", {"xmake", "lua", "library/uigen/generator/generate.lua", "uigen.app.json", "--check"}, {"library/uigen/**.lua", "library/uigen/schema/**", "screens/**.tsx", "uigen.app.json"})
check("uigen-manifest-self-test", {"xmake", "lua", "library/uigen/tests/manifest_selftest.lua"}, {"library/uigen/**.lua", "library/uigen/schema/**", "library/uigen/templates/**", "library/uigen/tests/fixtures/**"})
check("uigen-editor-self-test", {"xmake", "lua", "library/uigen/tests/editor_selftest.lua"}, {"library/uigen/**.lua", "library/uigen/schema/**", "library/uigen/editor/**"})
check("uigen-editor-current", {"xmake", "lua", "library/uigen/editor/emit.lua", "--check"}, {"library/uigen/**.lua", "library/uigen/schema/**", "library/uigen/editor/**"})
check("uigen-editor-validate-app", {"xmake", "lua", "library/uigen/editor/emit.lua", "--validate", "uigen.app.json"}, {"library/uigen/schema/**", "library/uigen/editor/**", "uigen.app.json"})
check("uigen-editor-validate-config", {"xmake", "lua", "library/uigen/editor/emit.lua", "--validate", "uigen.json"}, {"library/uigen/schema/**", "library/uigen/editor/**", "uigen.json"})
check("uigen-scaffold-self-test", {"xmake", "lua", "library/uigen/tests/scaffold_selftest.lua"}, {"library/uigen/**.lua", "library/uigen/schema/**", "library/uigen/templates/**", "library/uigen/editor/**"})
check("uigen-toy-golden", {"xmake", "lua", "library/uigen/examples/toy/tests/golden.lua"}, {"library/uigen/**.lua", "library/uigen/schema/**", "library/uigen/templates/**", "library/uigen/examples/toy/**"})
check("uigen-toy-swift-parse", {"xmake", "lua", "library/uigen/examples/toy/tests/swift.lua"}, {"library/uigen/**.lua", "library/uigen/schema/**", "library/uigen/templates/**", "library/uigen/examples/toy/**"})
check("uigen-toy-host", {"xmake", "lua", "library/uigen/examples/toy/tests/host.lua"}, {"library/uigen/**.lua", "library/uigen/**.h", "library/uigen/**.m", "library/uigen/schema/**", "library/uigen/templates/**", "library/uigen/examples/toy/**"})

includes("tests")
