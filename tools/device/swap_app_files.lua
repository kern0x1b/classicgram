local USAGE = "usage: xmakew l -P . tools/device/swap_app_files.lua --backup-dir=<folder on Mac> [--intermediate] [--drop-backup] <remote>=<local> [<remote2>=<local2> ...]"
local MARKER = ".swap-app-intermediate"

function check_remote(remote)
    local name, rest = remote:match("^/Applications/([^/]+%.app)/(.+)$")
    if not name or not rest or rest:endswith("/") or remote:find("[\r\n]") then
        raise("%s is not a file inside /Applications/<Name>.app/; %s", tostring(remote), USAGE)
    end
    if name == ".app" or name:find("%c") then
        raise("%s is not an app bundle path under /Applications", remote)
    end
    for part in rest:gmatch("[^/]+") do
        if part == "." or part == ".." then
            raise("%s contains a relative path component", remote)
        end
    end
    return name
end

function parse_args(args)
    local backup, items, intermediate, drop = nil, {}, false, false
    for _, arg in ipairs(args) do
        if arg:startswith("--backup-dir=") then
            if backup then
                raise("only one --backup-dir is allowed")
            end
            backup = arg:sub(#"--backup-dir=" + 1)
            if backup == "" then
                raise("--backup-dir needs a folder on the Mac")
            end
        elseif arg == "--intermediate" then
            if intermediate then
                raise("--intermediate was given twice")
            end
            intermediate = true
        elseif arg == "--drop-backup" then
            if drop then
                raise("--drop-backup was given twice")
            end
            drop = true
        else
            local remote, localfile = arg:match("^([^=]+)=(.+)$")
            if not remote or remote == "" or localfile == "" then
                raise("%s is not <remote>=<local>; %s", tostring(arg), USAGE)
            end
            check_remote(remote)
            for _, item in ipairs(items) do
                if item.remote == remote then
                    raise("%s is listed twice", remote)
                end
            end
            items[#items + 1] = {remote = remote, localfile = localfile}
        end
    end
    if not backup or #items == 0 then
        raise("--backup-dir and at least one <remote>=<local> pair are required; %s", USAGE)
    end
    if drop and not intermediate then
        raise("--drop-backup needs --intermediate; the backup of the owner's installed binary is never dropped")
    end
    return {backup_dir = backup, items = items, intermediate = intermediate, drop_backup = drop}
end

function build_plan(spec, scratch)
    local backup, stage, replace, verify = {}, {}, {}, {}
    for _, item in ipairs(spec.items) do
        local file = path.filename(item.remote)
        local saved = path.join(spec.backup_dir, file)
        local staged = path.join(scratch, file)
        backup[#backup + 1] = {remote = item.remote, localfile = item.localfile, backup = saved, verify = saved .. ".verify"}
        stage[#stage + 1] = {remote = item.remote, localfile = item.localfile, staged = staged}
        replace[#replace + 1] = {remote = item.remote, staged = staged, backup = saved}
        verify[#verify + 1] = {remote = item.remote, localfile = item.localfile}
    end
    return {backup = backup, stage = stage, replace = replace, verify = verify}
end

function can_remove(state, remote)
    local saved = state.backups[remote]
    local staged = state.staged[remote]
    return saved ~= nil and saved.verified == true and staged ~= nil and staged.size_ok == true
end

local function shell_quote(value)
    if value:match("^[%w%._%-%+/]+$") then
        return value
    end
    return "'" .. value:gsub("'", "'\\''") .. "'"
end

local function bytes_of(file)
    local stream = io.open(file, "rb")
    if not stream then
        return nil
    end
    local content = stream:read("*a")
    stream:close()
    return content
end

local function local_size(file)
    if not os.isfile(file) then
        raise("%s is not a local file", file)
    end
    local size = os.filesize(file)
    if not size or size <= 0 then
        raise("%s is empty or has no size", file)
    end
    return size
end

local function remote_size(settings, device, remote)
    local listing = device.run(settings, "ls -l " .. shell_quote(remote), {capture = true})
    local size
    if listing then
        for field in listing:gmatch("[^\r\n]+") do
            size = field:match("^%S+%s+%d+%s+%S+%s+%S+%s+(%d+)%s")
            if size then break end
        end
    end
    if not size then
        raise("cannot read the size of %s on the phone from: %s", remote, tostring(listing))
    end
    return tonumber(size)
end

local function backup_file(settings, device, step, state)
    if not device.fetch(settings, step.remote, step.backup) or not os.isfile(step.backup) then
        raise("cannot fetch %s from the phone; nothing has been changed", step.remote)
    end
    local size = local_size(step.backup)
    if not device.fetch(settings, step.remote, step.verify) or not os.isfile(step.verify) then
        raise("cannot fetch %s a second time; nothing has been changed", step.remote)
    end
    if local_size(step.verify) ~= size or bytes_of(step.backup) ~= bytes_of(step.verify) then
        os.rm(step.verify)
        raise("the two downloads of %s differ; nothing has been changed", step.remote)
    end
    os.rm(step.verify)
    state.backups[step.remote] = {backup = step.backup, size = size, verified = true}
    print("backup: " .. step.backup .. " (" .. size .. " bytes)")
end

local function stage_file(settings, device, step, state)
    local size = local_size(step.localfile)
    device.run(settings, "mkdir -p " .. shell_quote(path.directory(step.staged)))
    device.copy(settings, step.localfile, step.staged)
    local staged_size = remote_size(settings, device, step.staged)
    if staged_size ~= size then
        raise("%s is %d bytes on the phone, but %s is %d bytes; nothing has been removed", step.staged, staged_size, step.localfile, size)
    end
    state.staged[step.remote] = {staged = step.staged, size = size, size_ok = true}
end

local function restore(settings, device, remote, backup, expected)
    device.copy(settings, backup, remote)
    local size = remote_size(settings, device, remote)
    if size ~= expected then
        raise("restore of %s from %s has %d bytes, expected %d", remote, backup, size, expected)
    end
    print("restored: " .. remote .. " from " .. backup)
end

local function replace_file(settings, device, step, state)
    if not can_remove(state, step.remote) then
        raise("refusing to remove %s without a verified backup and a staged replacement", step.remote)
    end
    local command = "rm -f " .. shell_quote(step.remote) .. " && mv " .. shell_quote(step.staged) .. " " .. shell_quote(step.remote) ..
                    " && chown root:admin " .. shell_quote(step.remote) .. " && chmod 755 " .. shell_quote(step.remote)
    local failure
    local changed = try {
        function () device.run(settings, command); return true end,
        catch { function (errors) failure = errors end }
    }
    if not changed then
        local saved = state.backups[step.remote]
        restore(settings, device, step.remote, saved.backup, saved.size)
        raise("replacing %s failed and it was restored: %s", step.remote, tostring(failure))
    end
end

local function verify_file(settings, device, step, state)
    local expected = local_size(step.localfile)
    local size = remote_size(settings, device, step.remote)
    if size ~= expected then
        local saved = state.backups[step.remote]
        restore(settings, device, step.remote, saved.backup, saved.size)
        raise("%s has %d bytes after the swap, expected %d; it was restored", step.remote, size, expected)
    end
    print("swapped: " .. step.remote .. " (" .. size .. " bytes)")
end

local function mark_intermediate(spec)
    if not spec.intermediate then
        return
    end
    local names = {}
    for _, item in ipairs(spec.items) do
        names[#names + 1] = item.remote
    end
    local marker = io.open(path.join(spec.backup_dir, MARKER), "wb")
    marker:write(os.date("!%Y-%m-%dT%H:%M:%SZ", os.time()) .. "\n" .. table.concat(names, "\n") .. "\n")
    marker:close()
end

function swap(spec, settings, device, scratch)
    if spec.drop_backup and not spec.intermediate and not os.isfile(path.join(spec.backup_dir, MARKER)) then
        raise("--drop-backup needs an intermediate backup marker; the owner's installed binary is never dropped")
    end
    local plan = build_plan(spec, scratch)
    local state = {backups = {}, staged = {}}
    for _, step in ipairs(plan.backup) do
        backup_file(settings, device, step, state)
    end
    mark_intermediate(spec)
    for _, step in ipairs(plan.stage) do
        stage_file(settings, device, step, state)
    end
    for _, step in ipairs(plan.replace) do
        replace_file(settings, device, step, state)
    end
    for _, step in ipairs(plan.verify) do
        verify_file(settings, device, step, state)
    end
    if spec.drop_backup then
        local marker = path.join(spec.backup_dir, MARKER)
        if not os.isfile(marker) then
            raise("%s has no %s marker; only intermediate backups are dropped", spec.backup_dir, MARKER)
        end
        os.rm(spec.backup_dir)
        print("intermediate backup removed after a verified swap: " .. spec.backup_dir)
        return
    end
    print("backup kept at " .. spec.backup_dir .. "; delete it only after a separate verification of the installed files")
end

function main(...)
    local args = {...}
    if args[1] == "--self-test" then
        self_test()
        return
    end
    local revenant = os.getenv("REVENANT_PATH")
    if not revenant or revenant == "" then
        raise("REVENANT_PATH must name the revenant checkout")
    end
    local device = import("device", {rootdir = path.join(revenant, "toolchain", "modules")})
    local root = path.absolute(path.join(os.scriptdir(), "..", ".."))
    local settings = device.bind(root)
    if not device.held(settings) then
        raise("claim the phone as holder %s before swapping app files", device.holder_name() or "")
    end
    local spec = parse_args(args)
    local settings_with_scratch = settings
    swap(spec, settings_with_scratch, device, device.scratch())
end

local function fixture_dir()
    return path.join(os.projectdir(), "build", ".swap-app-self-test")
end

local function write_file(file, content)
    os.mkdir(path.directory(file))
    local stream = io.open(file, "wb")
    stream:write(content)
    stream:close()
end

local function fake_device(state)
    return {
        run = function (_, command, opt)
            state.commands[#state.commands + 1] = command
            if command:find("mkdir -p", 1, true) then
                return ""
            end
            if command:find("ls -l ", 1, true) then
                local target = command:match("ls%s+-l%s+([^%s;]+)")
                local size = state.remote[target] or state.staged[target]
                if not size then
                    error("no such file on the phone: " .. tostring(target))
                end
                return "-rwxr-xr-x 1 root admin " .. size .. " Jan  1 00:00 " .. target .. "\n"
            end
            if command:find("rm -f ", 1, true) then
                local remote, staged = command:match("rm%s+-f%s+(%S+)%s+&&%s+mv%s+(%S+)%s+(%S+)")
                if state.fail_replace then
                    error("mv failed")
                end
                state.remote[remote] = state.staged[staged]
                state.staged[staged] = nil
                return ""
            end
            return ""
        end,
        copy = function (_, source, target)
            state.copies[#state.copies + 1] = {source = source, target = target}
            if state.fail_copy and target == state.fail_copy then
                error("copy failed")
            end
            local size = os.filesize(source)
            if target:find("/Applications/", 1, true) then
                state.remote[target] = size
            else
                state.staged[target] = size
            end
        end,
        fetch = function (_, remote, target)
            state.fetches[#state.fetches + 1] = {remote = remote, target = target}
            local content = table.remove(state.fetch_queue, 1) or state.files[remote]
            if not content then
                return false
            end
            write_file(target, content)
            return true
        end
    }
end

local function new_state(files)
    return {
        files = files, fetch_queue = {}, commands = {}, copies = {}, fetches = {},
        remote = {}, staged = {}, fail_replace = false
    }
end

local function spec_of(remote, localfile, backup)
    return parse_args({"--backup-dir=" .. backup, remote .. "=" .. localfile})
end

local function refused(body)
    local caught = false
    try {
        function () body(); return true end,
        catch { function () caught = true end }
    }
    return caught
end

function self_test()
    local folder = fixture_dir()
    os.mkdir(folder)
    local localfile = path.join(folder, "Telegram.new")
    local other = path.join(folder, "libtdjson.dylib.new")
    write_file(localfile, "0123456789")
    write_file(other, "abcdefghij")
    local remote = "/Applications/Telegram.app/Telegram"
    local remote_two = "/Applications/Telegram.app/Frameworks/libtdjson.dylib"
    local backup = path.join(folder, "backup")

    local parsed = parse_args({"--backup-dir=" .. backup, remote .. "=" .. localfile, remote_two .. "=" .. other})
    assert(#parsed.items == 2 and parsed.items[1].remote == remote and parsed.items[2].localfile == other,
        "several pairs must be parsed in order")
    local spaced = parse_args({"--backup-dir=" .. backup, "/Applications/My App.app/My Binary=build dir/My Binary"})
    assert(spaced.items[1].remote == "/Applications/My App.app/My Binary" and spaced.items[1].localfile == "build dir/My Binary",
        "spaces in paths must survive parsing")
    assert(refused(function () parse_args({}) end), "an empty argument list must be refused")
    assert(refused(function () parse_args({remote .. "=" .. localfile}) end), "a missing backup dir must be refused")
    assert(refused(function () check_remote("/usr/lib/libTelegram.dylib") end), "a path outside an app bundle must be refused")
    assert(refused(function () check_remote("/Applications/Telegram.app/../Other.app/Telegram") end), "a relative component must be refused")

    local state = new_state({[remote] = "0123456789", [remote_two] = "abcdefghij"})
    state.fetch_queue = {"0123456789", "DIFFERENT!"}
    assert(refused(function () swap(spec_of(remote, localfile, backup), {}, fake_device(state), "/var/root/revenant-scratch/t") end),
        "differing downloads must be refused")
    for _, command in ipairs(state.commands) do
        assert(not command:find("rm -f ", 1, true) and not command:find("mv ", 1, true),
            "no rm or mv may run before the backup is verified")
    end
    assert(#state.copies == 0, "no file may be staged before the backup is verified")

    state = new_state({})
    assert(refused(function () swap(spec_of(remote, localfile, backup), {}, fake_device(state), "/var/root/revenant-scratch/t") end),
        "a missing installed file must be refused")
    assert(#state.commands == 0 and #state.copies == 0, "a missing installed file must change nothing")

    state = new_state({[remote] = "0123456789"})
    swap(spec_of(remote, localfile, backup), {}, fake_device(state), "/var/root/revenant-scratch/t")
    local replacements = 0
    for _, command in ipairs(state.commands) do
        if command:find("rm -f ", 1, true) then
            replacements = replacements + 1
            assert(command:find("chown root:admin ", 1, true) and command:find("chmod 755 ", 1, true),
                "a replacement must set the owner and mode")
        end
    end
    assert(replacements == 1 and #state.fetches == 2, "a successful swap fetches twice and replaces once")

    state = new_state({[remote] = "0123456789"})
    state.fail_replace = true
    local failure = refused(function () swap(spec_of(remote, localfile, backup), {}, fake_device(state), "/var/root/revenant-scratch/t") end)
    assert(failure, "a failed mv must raise")
    local restored = false
    for _, copy in ipairs(state.copies) do
        if copy.target == remote and copy.source == path.join(backup, path.filename(remote)) then
            restored = true
        end
    end
    assert(restored, "a failed mv must restore the installed file from the backup")

    local plain_backup = path.join(folder, "plain-backup")
    write_file(path.join(plain_backup, "keep"), "owner binary")
    assert(refused(function ()
        parse_args({"--backup-dir=" .. plain_backup, "--drop-backup", remote .. "=" .. localfile})
    end), "--drop-backup without --intermediate must be refused")
    local plain_spec = {backup_dir = plain_backup, items = {{remote = remote, localfile = localfile}}, intermediate = false, drop_backup = true}
    state = new_state({[remote] = "0123456789"})
    assert(refused(function () swap(plain_spec, {}, fake_device(state), "/var/root/revenant-scratch/t") end),
        "--drop-backup without a marker must be refused before any device work")
    assert(os.isfile(path.join(plain_backup, "keep")) and #state.fetches == 0 and #state.commands == 0,
        "a refused drop must leave the owner's backup and the phone untouched")

    local marked_backup = path.join(folder, "marked-backup")
    local marked_spec = parse_args({"--backup-dir=" .. marked_backup, "--intermediate", remote .. "=" .. localfile})
    state = new_state({[remote] = "0123456789"})
    swap(marked_spec, {}, fake_device(state), "/var/root/revenant-scratch/t")
    local marker = path.join(marked_backup, ".swap-app-intermediate")
    assert(os.isfile(marker) and os.isfile(path.join(marked_backup, path.filename(remote))),
        "--intermediate marks the backup and still keeps it")
    local marker_file = io.open(marker, "rb")
    local marker_text = marker_file:read("*a")
    marker_file:close()
    assert(marker_text:find(remote, 1, true), "the marker names the backed-up file")

    local dropped_backup = path.join(folder, "dropped-backup")
    local dropped_spec = parse_args({"--backup-dir=" .. dropped_backup, "--intermediate", "--drop-backup", remote .. "=" .. localfile})
    state = new_state({[remote] = "0123456789"})
    swap(dropped_spec, {}, fake_device(state), "/var/root/revenant-scratch/t")
    assert(not os.isdir(dropped_backup), "an intermediate backup is removed only after a verified swap")

    local failed_backup = path.join(folder, "failed-backup")
    local failed_spec = parse_args({"--backup-dir=" .. failed_backup, "--intermediate", "--drop-backup", remote .. "=" .. localfile})
    state = new_state({[remote] = "0123456789"})
    state.fail_replace = true
    assert(refused(function () swap(failed_spec, {}, fake_device(state), "/var/root/revenant-scratch/t") end),
        "a failed replacement must still raise with --drop-backup")
    assert(os.isdir(failed_backup) and os.isfile(path.join(failed_backup, path.filename(remote))),
        "a failed replacement must keep the intermediate backup")

    local source = io.open(path.join(os.scriptdir(), "swap_app_files.lua"), "rb")
    local text = source:read("*a")
    source:close()
    assert(not text:find('os%.execv%(%"sh%"', 1) and not text:find("sh%s+%-c", 1),
        "the script must not run a shell string built from words")

    os.rm(folder)
    print("swap-app-files: self-test passed")
end
