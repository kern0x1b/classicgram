-- What classicgram's installs left behind on the phone. A dry run by default: it prints each path and its size and
-- deletes nothing. `--delete` removes the LEFTOVER bundles in /Applications only, and only with the phone claimed
-- (swap_app_files' rule). A LIVE path (a file an installed package owns) is never removed, and nothing inside the live
-- bundle is removed by this script at all.
--
-- The paths come from our packages and scripts, not from guesses:
--   com.kern0x1b.telegram      xmake.lua target Telegram installs /Applications/Telegram.app
--   telegramd                  daemon/relaunch: /usr/libexec/telegramd (revenant's daemon rule), the LaunchDaemons plist
--                              and /etc/telegramd.conf (add_installfiles in xmake.lua)
--   telegramsystemcall         tweaks/system-call/packaging/DEBIAN/postinst: the MobileSubstrate dylib and filter
--   swap_app_files.lua         the staging folder: device.lua's SCRATCH_ROOT, one folder per holder
--   daemon/relaunch            the telegramd logs: /var/log/telegramd.log (and .log.1), .out and .err
-- Sections printed:
--   1. live: kept, owned by the installed packages.
--   2. leftovers on `/`: other Telegram*.app bundles in /Applications. The only thing `--delete` removes.
--   3. unowned files in /Applications/Telegram.app, per `dpkg -S`: listed, never removed here.
--   4. our leftovers on /var, not on `/`: the staging folders and the telegramd logs. Listed, never removed here.
-- The swap's backups are not on the phone: swap_app_files keeps them in its --backup-dir on the Mac, so none is listed.
-- Not ours, never listed or removed: revenant's runtimes (/usr/lib/revenant, /usr/lib/rev-fw, space.kern0x1b.rev) and
-- anything else the owner installed.

local LIVE = {
    {path = "/Applications/Telegram.app", what = "the app bundle (com.kern0x1b.telegram)"},
    {path = "/usr/libexec/telegramd", what = "telegramd"},
    {path = "/Library/LaunchDaemons/com.kern0x1b.telegramd.plist", what = "telegramd LaunchDaemons plist"},
    {path = "/etc/telegramd.conf", what = "telegramd config"},
    {path = "/Library/MobileSubstrate/DynamicLibraries/TelegramSystemCall.dylib", what = "system-call tweak"},
    {path = "/Library/MobileSubstrate/DynamicLibraries/TelegramSystemCall.plist", what = "system-call tweak filter"},
}

-- The swap's staging root, as revenant's device.lua names it: one folder per holder beneath it.
local SCRATCH_ROOT = "/var/root/revenant-scratch"
local BUNDLE = "/Applications/Telegram.app"

local LIVE_SET = {}
for _, item in ipairs(LIVE) do
    LIVE_SET[item.path] = true
end

-- A leftover is another Telegram*.app in /Applications: a demo or harness copy our installs put there. Its name is the
-- only test; the live bundle is excluded by path.
local function leftover_name(name)
    return name:match("^Telegram.*%.app$") ~= nil and name ~= "Telegram.app"
end

-- The leftover paths among the names in /Applications.
function leftovers(names)
    local found = {}
    for _, name in ipairs(names) do
        if leftover_name(name) then
            found[#found + 1] = "/Applications/" .. name
        end
    end
    table.sort(found)
    return found
end

-- True when a path may be deleted: a leftover in /Applications, never a live path, never outside /Applications.
function deletable(file)
    if LIVE_SET[file] then return false end
    local name = file:match("^/Applications/([^/]+)$")
    return name ~= nil and leftover_name(name)
end

-- True for a telegramd log in /var/log: telegramd.log, its rotation telegramd.log.N, and the launchd telegramd.out and .err.
function telegramd_log(name)
    return name:match("^telegramd%.[%a]+$") ~= nil or name:match("^telegramd%.log%.%d+$") ~= nil
end

-- The files `dpkg -S` reports as owned by no package: dpkg-query prints "no path found matching pattern <file>" for each.
function unowned(output)
    local found = {}
    for line in tostring(output):gmatch("[^\r\n]+") do
        local file = line:match("^dpkg%-query: no path found matching pattern (.+)$")
        if file then
            found[#found + 1] = file
        end
    end
    table.sort(found)
    return found
end

local function self_test()
    local failures = 0
    local function expect(ok, text)
        if not ok then
            failures = failures + 1
            print("root-cleanup self-test: " .. text)
        end
    end
    local found = leftovers({"Telegram.app", "TelegramDemo.app", "Other.app", "Telegram DEMO.app", "Telegram.app.old"})
    expect(#found == 2 and found[1] == "/Applications/Telegram DEMO.app" and found[2] == "/Applications/TelegramDemo.app",
        "leftovers are the other Telegram*.app bundles, sorted, and not the live bundle, others, or a non-bundle name")
    expect(not deletable("/Applications/Telegram.app"), "the live app bundle must never be deletable")
    expect(not deletable("/usr/libexec/telegramd"), "a live daemon binary must never be deletable")
    expect(not deletable("/usr/lib/revenant/org.revenant.libcxx-66598f7b"), "revenant's runtimes must never be deletable")
    expect(not deletable("/usr/lib/rev-fw/space.kern0x1b.rev"), "revenant's WebKit must never be deletable")
    expect(not deletable("/Applications/Other.app"), "an owner's app must never be deletable")
    expect(not deletable("/Applications/Telegram.app/Frameworks"), "a path inside the live bundle must never be deletable")
    expect(deletable("/Applications/TelegramDemo.app"), "a leftover copy in /Applications is deletable")
    expect(not deletable("/Applications/Telegram.app.old/Info.plist"), "only a whole leftover bundle is deletable")

    local listing = table.concat({
        "com.kern0x1b.telegram: /Applications/Telegram.app/Info.plist",
        "dpkg-query: no path found matching pattern /Applications/Telegram.app/Stray.txt",
        "dpkg-query: no path found matching pattern /Applications/Telegram.app/Frameworks/old.dylib",
    }, "\n")
    local stray = unowned(listing)
    expect(#stray == 2 and stray[1] == "/Applications/Telegram.app/Frameworks/old.dylib"
        and stray[2] == "/Applications/Telegram.app/Stray.txt",
        "only the files dpkg reports as owned by no package are unowned, sorted; an owned file is not")
    expect(#unowned("com.kern0x1b.telegram: /Applications/Telegram.app/Info.plist\n") == 0,
        "a listing with every file owned has no unowned files")
    expect(telegramd_log("telegramd.log") and telegramd_log("telegramd.log.1") and telegramd_log("telegramd.out")
        and telegramd_log("telegramd.err"), "the telegramd logs are recognised")
    expect(not telegramd_log("syslog") and not telegramd_log("telegramd.conf.bak.x") and not telegramd_log("mobile.log"),
        "other logs in /var/log are not ours")
    if failures > 0 then
        print(string.format("root-cleanup self-test: %d failure(s)", failures))
        os.exit(1)
    end
    print("root-cleanup self-test passed")
end

local function shell_quote(value)
    return "'" .. tostring(value):gsub("'", "'\\''") .. "'"
end

-- The lines of a listing command, or none when the folder is absent: a missing staging folder is not an error here.
local function lines_of(device, settings, command)
    local lines = {}
    local ok, listing = pcall(function () return device.run(settings, command, {capture = true}) end)
    if ok then
        for line in tostring(listing):gmatch("[^\r\n]+") do
            lines[#lines + 1] = line
        end
    end
    return lines
end

-- The size in KB of a path on the phone, or a note when `du` cannot say.
local function size_of(device, settings, file)
    local ok, size = pcall(function () return device.run(settings, "du -sk " .. shell_quote(file), {capture = true}) end)
    local kilobytes = ok and tostring(size):match("^(%d+)")
    return kilobytes and (kilobytes .. " KB") or "size unknown"
end

function main(...)
    local args = {...}
    if args[1] == "--self-test" then
        self_test()
        os.exit(0)
    end
    local delete = false
    for _, arg in ipairs(args) do
        if arg == "--delete" then
            delete = true
        else
            raise("unknown argument %s; usage: root_cleanup.lua [--delete]", tostring(arg))
        end
    end
    print("1. live (kept, owned by the installed packages):")
    for _, item in ipairs(LIVE) do
        print(string.format("  %s  (%s)", item.path, item.what))
    end
    local revenant = os.getenv("REVENANT_PATH")
    local device, settings, unbound
    if revenant and revenant ~= "" then
        device = import("device", {rootdir = path.join(revenant, "toolchain", "modules")})
        try {
            function () settings = device.bind(path.absolute(revenant)) end,
            catch { function (errors) unbound = errors end }
        }
    else
        unbound = "REVENANT_PATH is unset"
    end
    if not settings or not device.held(settings) then
        print("2 to 4: not listed (" .. tostring(unbound or "the phone is not claimed as holder") .. "). Claim the phone and run again to see them.")
        if delete then
            raise("--delete needs the phone claimed as holder; nothing was removed")
        end
        return
    end

    local names = lines_of(device, settings, "ls -1 /Applications")
    local found = leftovers(names)
    print("2. leftovers on / in /Applications " .. (delete and "(removing):" or "(dry run, nothing removed):"))
    if #found == 0 then
        print("  none")
    end
    for _, file in ipairs(found) do
        print(string.format("  %s  %s", file, size_of(device, settings, file)))
        if delete then
            if not deletable(file) then
                raise("refusing to remove %s: it is not a leftover in /Applications", file)
            end
            device.run(settings, "rm -rf " .. shell_quote(file))
        end
    end

    local bundle_there = false
    for _, name in ipairs(names) do
        if name == "Telegram.app" then bundle_there = true end
    end
    print("3. unowned files in " .. BUNDLE .. " (dpkg -S; listed, never removed here):")
    if not bundle_there then
        print("  the bundle is not installed")
    else
        local files = lines_of(device, settings, "find " .. shell_quote(BUNDLE) .. " -type f")
        local stray = {}
        if #files > 0 then
            local quoted = {}
            for _, file in ipairs(files) do
                quoted[#quoted + 1] = shell_quote(file)
            end
            stray = unowned(device.run(settings, "dpkg -S " .. table.concat(quoted, " ") .. " 2>&1; true", {capture = true}))
        end
        if #stray == 0 then
            print("  none")
        end
        for _, file in ipairs(stray) do
            print("  " .. file)
        end
    end

    print("4. our leftovers on /var (not on /; listed, never removed here):")
    local any = false
    for _, folder in ipairs(lines_of(device, settings, "ls -1 " .. SCRATCH_ROOT)) do
        any = true
        print(string.format("  %s/%s  %s", SCRATCH_ROOT, folder, size_of(device, settings, SCRATCH_ROOT .. "/" .. folder)))
    end
    for _, name in ipairs(lines_of(device, settings, "ls -1 /var/log")) do
        if telegramd_log(name) then
            any = true
            print(string.format("  /var/log/%s  %s", name, size_of(device, settings, "/var/log/" .. name)))
        end
    end
    if not any then
        print("  none")
    end
end
