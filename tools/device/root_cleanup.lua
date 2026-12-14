-- What classicgram's installs left behind on the phone. A dry run by default: it prints each path and its size and
-- deletes nothing. `--delete` removes the LEFTOVER bundles in /Applications only, and only with the phone claimed
-- (swap_app_files' rule). A LIVE path (a file an installed package owns) is never removed, and nothing inside the live
-- bundle is removed by this script at all.
--
-- The paths come from our packages and scripts, not from guesses:
--   com.kern0x1b.telegram      xmake.lua target Telegram installs /Applications/Telegram.app
--   telegramd                  daemon/relaunch: /private/var/revenant/libexec/telegramd (xmake.lua DAEMON_DIR), the LaunchDaemons plist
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
    {path = "/private/var/revenant/libexec/telegramd", what = "telegramd (on /var; its folder is revenant's libexec)"},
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


local function shell_quote(value)
    return "'" .. tostring(value):gsub("'", "'\\''") .. "'"
end

-- The lines a listing prints. Any failure of the command raises: nothing here hides an error.
local function lines_of(device, settings, command)
    local lines = {}
    local listing = device.run(settings, command, {capture = true})
    for line in tostring(listing):gmatch("[^\r\n]+") do
        lines[#lines + 1] = line
    end
    return lines
end

-- The size in KB of the regular files under a path on the phone, summed from `ls -lR` (the phone has no `du`). Each
-- regular file's line starts with "-" and carries its size in the fifth column.
local function size_of(device, settings, file)
    local bytes = 0
    -- the trailing slash makes ls follow a symlink such as Telegram13.app, which points into /var
    for line in tostring(device.run(settings, "ls -lR " .. shell_quote(file .. "/"), {capture = true})):gmatch("[^\r\n]+") do
        local fields = {}
        for field in line:gmatch("%S+") do
            fields[#fields + 1] = field
        end
        if line:sub(1, 1) == "-" and tonumber(fields[5]) then
            bytes = bytes + tonumber(fields[5])
        end
    end
    return string.format("%d KB", math.ceil(bytes / 1024))
end

function main(...)
    local args = {...}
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
        -- -H: BUNDLE is a symlink into /private/var, and find without it stops at the link
        local files = lines_of(device, settings, "find -H " .. shell_quote(BUNDLE) .. " -type f")
        local stray = {}
        if #files > 0 then
            local quoted = {}
            for _, file in ipairs(files) do
                quoted[#quoted + 1] = shell_quote(file)
            end
            stray = unowned(device.run(settings, "dpkg -S " .. table.concat(quoted, " ") .. " 2>&1; true", {capture = true}))
        end
        print(string.format("  checked %d file(s) with dpkg -S", #files))
        if #stray == 0 then
            print("  none")
        end
        for _, file in ipairs(stray) do
            print("  " .. file)
        end
    end

    print("4. our leftovers on /var (not on /; listed, never removed here):")
    local any = false
    for _, folder in ipairs(lines_of(device, settings, "if [ -d " .. shell_quote(SCRATCH_ROOT) .. " ]; then ls -1 " .. shell_quote(SCRATCH_ROOT) .. "; fi")) do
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
