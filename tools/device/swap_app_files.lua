local USAGE = "usage: xmakew l -P . tools/device/swap_app_files.lua --backup-dir=<folder on Mac> [--intermediate] [--drop-backup] <remote>=<local> [<remote2>=<local2> ...] (exactly one '=' separates the paths)"
local MARKER = ".swap-app-intermediate"
local root_space = import("root_space", {rootdir = os.scriptdir()})

function check_remote(remote)
    local name, rest = remote:match("^/Applications/([^/]+%.app)/(.+)$")
    if not name or not rest or rest:endswith("/") or remote:find("[\r\n]") then
        raise("%s is not a file inside /Applications/<Name>.app/; %s", tostring(remote), USAGE)
    end
    if name == ".app" or name:find("%c") then
        raise("%s is not an app bundle path under /Applications", remote)
    end
    if remote:find("=", 1, true) then
        raise("%s must not contain '='; use exactly one '=' between <remote> and <local>", remote)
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
            local remote, localfile = arg:match("^(.+)=([^=]+)$")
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
        raise("--drop-backup needs --intermediate; the script cannot tell an owner backup from an intermediate one")
    end
    return {backup_dir = backup, items = items, intermediate = intermediate, drop_backup = drop}
end

local function step_name(index, remote)
    local hash = 5381
    for i = 1, #remote do
        hash = (hash * 33 + remote:byte(i)) % 1000000007
    end
    return string.format("%02d-%09d", index, hash)
end

function build_plan(spec, scratch)
    local backup, stage, replace, verify = {}, {}, {}, {}
    for index, item in ipairs(spec.items) do
        local name = step_name(index, item.remote)
        local saved = path.join(spec.backup_dir, name)
        local staged = path.join(scratch, name)
        backup[#backup + 1] = {remote = item.remote, backup = saved, part1 = saved .. ".part1", part2 = saved .. ".part2"}
        stage[#stage + 1] = {remote = item.remote, localfile = item.localfile, staged = staged}
        replace[#replace + 1] = {remote = item.remote, staged = staged, backup = saved}
        verify[#verify + 1] = {remote = item.remote, localfile = item.localfile}
    end
    return {backup = backup, stage = stage, replace = replace, verify = verify}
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

local MACHO_MAGICS = {
    ["\254\237\250\206"] = true, ["\206\250\237\254"] = true,
    ["\254\237\250\207"] = true, ["\207\250\237\254"] = true,
    ["\202\254\186\190"] = true, ["\202\254\186\191"] = true
}

local function require_signature(localfile)
    local stream = io.open(localfile, "rb")
    if not stream then
        return
    end
    local magic = stream:read(4)
    stream:close()
    if not MACHO_MAGICS[magic or ""] then
        return
    end
    local signed = try {
        function () os.runv("codesign", {"-dv", localfile}, {stdout = os.nuldev(), stderr = os.nuldev()}); return true end,
        catch { function () end }
    }
    if not signed then
        raise("%s is a Mach-O with no code signature; nothing has been changed (install the binary from the built .app, not the linker output)", localfile)
    end
end

local function remove_if_present(file)
    if os.isfile(file) then
        os.rm(file)
    end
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
    local failure
    local ok = try {
        function ()
            if not device.fetch(settings, step.remote, step.part1) or not os.isfile(step.part1) then
                raise("cannot fetch %s from the phone; nothing has been changed", step.remote)
            end
            local size = local_size(step.part1)
            if not device.fetch(settings, step.remote, step.part2) or not os.isfile(step.part2) then
                raise("cannot fetch %s a second time; nothing has been changed", step.remote)
            end
            if local_size(step.part2) ~= size or bytes_of(step.part1) ~= bytes_of(step.part2) then
                raise("the two downloads of %s differ; nothing has been changed", step.remote)
            end
            if os.isfile(step.backup) then
                if bytes_of(step.backup) ~= bytes_of(step.part1) then
                    raise("a different backup of %s already exists at %s; it may be the owner's backup, refusing to overwrite it", step.remote, step.backup)
                end
            else
                os.mv(step.part1, step.backup)
            end
            state.backups[step.remote] = {backup = step.backup, size = size, verified = true}
            print("backup: " .. step.backup .. " (" .. size .. " bytes)")
            return true
        end,
        catch { function (errors) failure = errors end }
    }
    remove_if_present(step.part1)
    remove_if_present(step.part2)
    if not ok then
        raise(failure)
    end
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

local function restore_all(settings, device, steps, state)
    local failed = {}
    for index = #steps, 1, -1 do
        local step = steps[index]
        local saved = state.backups[step.remote]
        local failure
        local ok = try {
            function () restore(settings, device, step.remote, saved.backup, saved.size); return true end,
            catch { function (errors) failure = errors end }
        }
        if not ok then
            failed[#failed + 1] = {remote = step.remote, backup = saved.backup, error = tostring(failure)}
        end
    end
    return failed
end

local function rollback_and_raise(spec, settings, device, steps, state, cause)
    local failed = restore_all(settings, device, steps, state)
    if #failed == 0 then
        raise("%s; all %d replaced file(s) were restored from the backups in %s", tostring(cause), #steps, spec.backup_dir)
    end
    local details = {}
    for _, item in ipairs(failed) do
        details[#details + 1] = item.remote .. " (backup " .. item.backup .. "): " .. item.error
    end
    raise("%s; automatic rollback failed for %s; restore these files from the backups in %s",
        tostring(cause), table.concat(details, "; "), spec.backup_dir)
end

local function replace_command(step)
    return "rm -f " .. shell_quote(step.remote) .. " && mv " .. shell_quote(step.staged) .. " " .. shell_quote(step.remote) ..
           " && chown root:admin " .. shell_quote(step.remote) .. " && chmod 755 " .. shell_quote(step.remote)
end

local function mark_intermediate(spec, plan)
    if not spec.intermediate or spec.drop_backup then
        return
    end
    local names = {}
    for _, step in ipairs(plan.backup) do
        names[#names + 1] = path.filename(step.backup) .. "=" .. step.remote
    end
    local marker = io.open(path.join(spec.backup_dir, MARKER), "wb")
    marker:write(os.date("!%Y-%m-%dT%H:%M:%SZ", os.time()) .. "\n" .. table.concat(names, "\n") .. "\n")
    marker:close()
end

local function drop_backups(spec, plan)
    remove_if_present(path.join(spec.backup_dir, MARKER))
    for _, step in ipairs(plan.backup) do
        remove_if_present(step.backup)
    end
    if #os.files(path.join(spec.backup_dir, "*")) == 0 and #os.dirs(path.join(spec.backup_dir, "*")) == 0 then
        os.rm(spec.backup_dir)
        print("intermediate backup removed after a verified swap: " .. spec.backup_dir)
        return
    end
    print("intermediate backups of this run removed; other files remain in " .. spec.backup_dir)
end

function swap(spec, settings, device, scratch)
    if spec.drop_backup and not spec.intermediate and not os.isfile(path.join(spec.backup_dir, MARKER)) then
        raise("--drop-backup needs an intermediate backup marker; the owner's installed binary is never dropped")
    end
    for _, item in ipairs(spec.items) do
        require_signature(item.localfile)
    end
    local plan = build_plan(spec, scratch)
    os.mkdir(spec.backup_dir)
    local state = {backups = {}, staged = {}}
    for _, step in ipairs(plan.backup) do
        backup_file(settings, device, step, state)
    end
    for _, step in ipairs(plan.stage) do
        stage_file(settings, device, step, state)
    end
    -- the last read before anything on the installed app changes: the replacements below are the swap's only writes
    -- to /Applications, so the loss on / is measured against this reading
    local free_before = root_space.measure(settings, device)
    print("free on /: " .. free_before .. " KB before the swap")
    local replaced = {}
    for _, step in ipairs(plan.replace) do
        replaced[#replaced + 1] = step
        local failure
        local ok = try {
            function () device.run(settings, replace_command(step)); return true end,
            catch { function (errors) failure = errors end }
        }
        if not ok then
            rollback_and_raise(spec, settings, device, replaced, state,
                "replacing " .. step.remote .. " failed: " .. tostring(failure))
        end
    end
    for _, step in ipairs(plan.verify) do
        local expected = local_size(step.localfile)
        local size = remote_size(settings, device, step.remote)
        if size ~= expected then
            rollback_and_raise(spec, settings, device, replaced, state,
                string.format("%s has %d bytes after the swap, expected %d", step.remote, size, expected))
        end
        print("swapped: " .. step.remote .. " (" .. size .. " bytes)")
    end
    local free_after, failure
    local measured = try {
        function () free_after = root_space.measure(settings, device); return true end,
        catch { function (errors) failure = errors end }
    }
    if not measured then
        rollback_and_raise(spec, settings, device, replaced, state,
            "cannot read free space on / after the swap: " .. tostring(failure))
    end
    print(root_space.describe(free_before, free_after))
    local problem = root_space.check(free_before, free_after)
    if problem then
        rollback_and_raise(spec, settings, device, replaced, state, problem)
    end
    mark_intermediate(spec, plan)
    if spec.drop_backup then
        drop_backups(spec, plan)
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
    local settings = device.bind(path.absolute(revenant))
    if not device.held(settings) then
        raise("claim the phone as holder %s before swapping app files", device.holder_name() or "")
    end
    local spec = parse_args(args)
    swap(spec, settings, device, device.scratch())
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

-- The free kilobytes the fake phone reports on `/` when a test does not queue another value: unchanged across a swap.
local DF_FREE_KB = 297152

local function fake_device(state)
    return {
        run = function (_, command, opt)
            state.commands[#state.commands + 1] = command
            if command:find("mkdir -p", 1, true) then
                return ""
            end
            if command == "df -k /" then
                local free = table.remove(state.df_queue, 1) or DF_FREE_KB
                return string.format("Filesystem 1024-blocks Used Available Capacity Mounted on\n/dev/disk0s1s1 2097152 1800000 %d 86%% /\n", free)
            end
            if command:find("ls -l ", 1, true) then
                local target = command:match("ls%s+-l%s+([^%s;]+)")
                local size = state.remote[target] or state.staged[target]
                if not size then
                    error("no such file on the phone: " .. tostring(target))
                end
                if state.wrong_size == target then
                    size = size + 1
                end
                return "-rwxr-xr-x 1 root admin " .. size .. " Jan  1 00:00 " .. target .. "\n"
            end
            if command:find("rm -f ", 1, true) then
                local remote, staged = command:match("rm%s+-f%s+(%S+)%s+&&%s+mv%s+(%S+)%s+(%S+)")
                if state.fail_replace == true or state.fail_replace == remote then
                    error("mv failed for " .. tostring(remote))
                end
                state.remote[remote] = state.staged[staged]
                state.staged[staged] = nil
                return ""
            end
            return ""
        end,
        copy = function (_, source, target)
            state.copies[#state.copies + 1] = {source = source, target = target}
            if state.fail_copy == true or state.fail_copy == target then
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
            if state.fail_fetch_at == #state.fetches then
                return false
            end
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
        remote = {}, staged = {}, fail_replace = false, df_queue = {}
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

local function raised_message(body)
    local message
    try {
        function () body() end,
        catch { function (errors) message = tostring(errors) end }
    }
    return message
end

local function backup_file_of(dir)
    for _, file in ipairs(os.files(path.join(dir, "*"))) do
        local name = path.filename(file)
        if name ~= MARKER and not name:find("%.part%d$") then
            return file
        end
    end
end

local function part_files(dir)
    local result = {}
    for _, file in ipairs(os.files(path.join(dir, "*"))) do
        if path.filename(file):find("%.part%d$") then
            result[#result + 1] = file
        end
    end
    return result
end

function self_test()
    local folder = fixture_dir()
    if os.isdir(folder) then
        os.rm(folder)
    end
    os.mkdir(folder)
    local localfile = path.join(folder, "Telegram.new")
    local other = path.join(folder, "libtdjson.dylib.new")
    write_file(localfile, "0123456789")
    write_file(other, "abcdefghij")
    local remote = "/Applications/Telegram.app/Telegram"
    local remote_two = "/Applications/Telegram.app/Frameworks/libtdjson.dylib"
    local backup = path.join(folder, "backup")
    local scratch = "/var/root/revenant-scratch/t"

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
    local eq_message = raised_message(function () check_remote("/Applications/Telegram.app/A=B") end)
    assert(eq_message and eq_message:find("must not contain '='", 1, true),
        "a remote path with '=' must be refused with a clear message")
    local eq_pair = raised_message(function ()
        parse_args({"--backup-dir=" .. backup, "/Applications/Telegram.app/A=B=" .. localfile})
    end)
    assert(eq_pair and eq_pair:find("must not contain '='", 1, true),
        "a pair whose remote contains '=' must be refused at the last separator")
    assert(refused(function () parse_args({"--backup-dir=" .. backup, remote .. "=" .. path.join(folder, "a=b")}) end),
        "a local path with '=' must be refused by the single-separator syntax")

    local state = new_state({[remote] = "0123456789", [remote_two] = "abcdefghij"})
    state.fetch_queue = {"0123456789", "DIFFERENT!"}
    assert(refused(function () swap(spec_of(remote, localfile, backup), {}, fake_device(state), scratch) end),
        "differing downloads must be refused")
    for _, command in ipairs(state.commands) do
        assert(not command:find("rm -f ", 1, true) and not command:find("mv ", 1, true),
            "no rm or mv may run before the backup is verified")
    end
    assert(#state.copies == 0, "no file may be staged before the backup is verified")
    assert(#part_files(backup) == 0, "temporary downloads must be removed when they differ")

    state = new_state({})
    assert(refused(function () swap(spec_of(remote, localfile, backup), {}, fake_device(state), scratch) end),
        "a missing installed file must be refused")
    assert(#state.commands == 0 and #state.copies == 0, "a missing installed file must change nothing")

    state = new_state({[remote] = "0123456789"})
    swap(spec_of(remote, localfile, backup), {}, fake_device(state), scratch)
    local replacements = 0
    for _, command in ipairs(state.commands) do
        if command:find("rm -f ", 1, true) then
            replacements = replacements + 1
            assert(command:find("chown root:admin ", 1, true) and command:find("chmod 755 ", 1, true),
                "a replacement must set the owner and mode")
        end
    end
    assert(replacements == 1 and #state.fetches == 2, "a successful swap fetches twice and replaces once")
    assert(backup_file_of(backup) ~= nil and #part_files(backup) == 0,
        "a successful swap leaves one final backup and no temporary downloads")

    local reused = backup_file_of(backup)
    local reused_content = bytes_of(reused)
    state = new_state({[remote] = "0123456789"})
    swap(spec_of(remote, localfile, backup), {}, fake_device(state), scratch)
    assert(bytes_of(reused) == reused_content, "a byte-identical existing backup must be reused")

    local existing_backup = path.join(folder, "existing-backup")
    state = new_state({[remote] = "0123456789"})
    swap(spec_of(remote, localfile, existing_backup), {}, fake_device(state), scratch)
    local kept_backup = backup_file_of(existing_backup)
    write_file(kept_backup, "OWNER-BACKUP")
    state = new_state({[remote] = "0123456789"})
    state.fail_fetch_at = 2
    assert(refused(function () swap(spec_of(remote, localfile, existing_backup), {}, fake_device(state), scratch) end),
        "a failed second fetch must be refused")
    assert(bytes_of(kept_backup) == "OWNER-BACKUP", "a failed second fetch must not touch the existing backup")
    assert(#part_files(existing_backup) == 0, "a failed second fetch must remove its temporary downloads")

    state = new_state({[remote] = "0123456789", [remote_two] = "abcdefghij"})
    state.fail_replace = remote_two
    local rollback_spec = parse_args({"--backup-dir=" .. path.join(folder, "rollback-backup"),
        remote .. "=" .. localfile, remote_two .. "=" .. other})
    assert(refused(function () swap(rollback_spec, {}, fake_device(state), scratch) end),
        "a failed replacement of the second file must raise")
    local restores = {}
    for _, copy in ipairs(state.copies) do
        if copy.target:find("/Applications/", 1, true) then
            restores[#restores + 1] = copy
        end
    end
    assert(#restores == 2, "a failed replacement must restore both the failed file and the earlier one")
    assert(restores[1].target == remote_two and restores[2].target == remote,
        "the failed file and the earlier file must be restored in reverse order")
    assert(bytes_of(restores[1].source) == "abcdefghij" and bytes_of(restores[2].source) == "0123456789",
        "each restored file must come from its own backup")
    assert(restores[1].source ~= restores[2].source, "two remotes must have two distinct backups")

    state = new_state({[remote] = "0123456789", [remote_two] = "abcdefghij"})
    state.fail_replace = remote_two
    state.fail_copy = remote
    local failed_rollback = path.join(folder, "failed-rollback-backup")
    local failed_spec = parse_args({"--backup-dir=" .. failed_rollback,
        remote .. "=" .. localfile, remote_two .. "=" .. other})
    local message = raised_message(function () swap(failed_spec, {}, fake_device(state), scratch) end)
    assert(message and message:find("automatic rollback failed", 1, true), "a failed rollback must be reported")
    assert(message:find(remote, 1, true) and message:find(failed_rollback, 1, true),
        "a failed rollback must name the unrecovered file and the backup folder")

    local same_name_a = "/Applications/Telegram.app/Frameworks/X.dylib"
    local same_name_b = "/Applications/Telegram.app/PlugIns/X.dylib"
    local twin_backup = path.join(folder, "twin-backup")
    state = new_state({[same_name_a] = "framework-bytes", [same_name_b] = "plugin-bytes"})
    swap(parse_args({"--backup-dir=" .. twin_backup, same_name_a .. "=" .. localfile, same_name_b .. "=" .. other}),
        {}, fake_device(state), scratch)
    local twin_files = {}
    for _, file in ipairs(os.files(path.join(twin_backup, "*"))) do
        twin_files[#twin_files + 1] = file
    end
    assert(#twin_files == 2, "two remotes with the same file name must have two distinct backups")
    local staged_targets = {}
    for _, copy in ipairs(state.copies) do
        if not copy.target:find("/Applications/", 1, true) then
            staged_targets[#staged_targets + 1] = copy.target
        end
    end
    assert(#staged_targets == 2 and staged_targets[1] ~= staged_targets[2],
        "two remotes with the same file name must have two distinct staged files")
    for _, command in ipairs(state.commands) do
        if command:find("rm -f ", 1, true) then
            local target, staged = command:match("rm%s+-f%s+(%S+)%s+&&%s+mv%s+(%S+)")
            assert((target == same_name_a or target == same_name_b) and table.contains(staged_targets, staged),
                "rm and mv must use the staged file of the same remote")
        end
    end
    local fw_backup, plug_backup
    for _, file in ipairs(twin_files) do
        local content = bytes_of(file)
        if content == "framework-bytes" then fw_backup = file end
        if content == "plugin-bytes" then plug_backup = file end
    end
    assert(fw_backup and plug_backup, "each same-named remote must keep its own backup bytes")

    state = new_state({[remote] = "0123456789"})
    state.fail_replace = true
    local failure = refused(function () swap(spec_of(remote, localfile, backup), {}, fake_device(state), scratch) end)
    assert(failure, "a failed mv must raise")
    local restored = false
    for _, copy in ipairs(state.copies) do
        if copy.target == remote and bytes_of(copy.source) == "0123456789" then
            restored = true
        end
    end
    assert(restored, "a failed mv must restore the installed file from the backup")

    local plain_backup = path.join(folder, "plain-backup")
    write_file(path.join(plain_backup, "keep"), "owner binary")
    assert(refused(function () parse_args({"--backup-dir=" .. plain_backup, "--drop-backup", remote .. "=" .. localfile}) end),
        "--drop-backup without --intermediate must be refused")
    local plain_spec = {backup_dir = plain_backup, items = {{remote = remote, localfile = localfile}}, intermediate = false, drop_backup = true}
    state = new_state({[remote] = "0123456789"})
    assert(refused(function () swap(plain_spec, {}, fake_device(state), scratch) end),
        "--drop-backup without a marker must be refused before any device work")
    assert(os.isfile(path.join(plain_backup, "keep")) and #state.fetches == 0 and #state.commands == 0,
        "a refused drop must leave the owner's backup and the phone untouched")

    local marked_backup = path.join(folder, "marked-backup")
    local marked_spec = parse_args({"--backup-dir=" .. marked_backup, "--intermediate", remote .. "=" .. localfile})
    state = new_state({[remote] = "0123456789"})
    swap(marked_spec, {}, fake_device(state), scratch)
    local marker = path.join(marked_backup, MARKER)
    local marked_file = backup_file_of(marked_backup)
    assert(os.isfile(marker) and marked_file ~= nil,
        "--intermediate marks the backup and still keeps it")
    local marker_file = io.open(marker, "rb")
    local marker_text = marker_file:read("*a")
    marker_file:close()
    assert(marker_text:find(path.filename(marked_file), 1, true) and marker_text:find(remote, 1, true),
        "the marker names exactly the backup of this run")

    local unmarked_backup = path.join(folder, "unmarked-backup")
    local unmarked_spec = parse_args({"--backup-dir=" .. unmarked_backup, "--intermediate", remote .. "=" .. localfile})
    state = new_state({[remote] = "0123456789"})
    state.fail_replace = true
    assert(refused(function () swap(unmarked_spec, {}, fake_device(state), scratch) end),
        "a failed intermediate swap must raise")
    assert(not os.isfile(path.join(unmarked_backup, MARKER)),
        "a failed intermediate swap must not write a marker")
    assert(backup_file_of(unmarked_backup) ~= nil, "a failed intermediate swap must keep its backup")

    local verify_backup = path.join(folder, "verify-backup")
    local verify_spec = parse_args({"--backup-dir=" .. verify_backup, "--intermediate", remote .. "=" .. localfile})
    state = new_state({[remote] = "0123456789"})
    state.wrong_size = remote
    assert(refused(function () swap(verify_spec, {}, fake_device(state), scratch) end),
        "a failed size check after the swap must raise")
    assert(not os.isfile(path.join(verify_backup, MARKER)),
        "a failed size check must not write a marker")

    local dropped_backup = path.join(folder, "dropped-backup")
    local dropped_spec = parse_args({"--backup-dir=" .. dropped_backup, "--intermediate", "--drop-backup", remote .. "=" .. localfile})
    state = new_state({[remote] = "0123456789"})
    swap(dropped_spec, {}, fake_device(state), scratch)
    assert(not os.isdir(dropped_backup), "an intermediate backup is removed only after a verified swap")

    local failed_backup = path.join(folder, "failed-backup")
    local failed_spec = parse_args({"--backup-dir=" .. failed_backup, "--intermediate", "--drop-backup", remote .. "=" .. localfile})
    state = new_state({[remote] = "0123456789"})
    state.fail_replace = true
    assert(refused(function () swap(failed_spec, {}, fake_device(state), scratch) end),
        "a failed replacement must still raise with --drop-backup")
    assert(os.isdir(failed_backup) and backup_file_of(failed_backup) ~= nil,
        "a failed replacement must keep the intermediate backup")
    assert(not os.isfile(path.join(failed_backup, MARKER)),
        "a failed replacement with --drop-backup must not write a marker")

    local partial_drop = path.join(folder, "partial-drop")
    write_file(path.join(partial_drop, "owner-backup"), "owner bytes")
    local partial_spec = parse_args({"--backup-dir=" .. partial_drop, "--intermediate", "--drop-backup", remote .. "=" .. localfile})
    state = new_state({[remote] = "0123456789"})
    swap(partial_spec, {}, fake_device(state), scratch)
    local run_part = state.fetches[1].target
    assert(os.isdir(partial_drop), "a drop must keep the folder when unrelated files remain")
    assert(bytes_of(path.join(partial_drop, "owner-backup")) == "owner bytes",
        "a drop must not remove backup files that are not from this run")
    assert(not os.isfile(path.join(partial_drop, MARKER)) and not os.isfile(run_part:sub(1, #run_part - 6)),
        "a drop must remove this run's marker and backups")

    local signed = path.join(folder, "signed-binary")
    local unsigned = path.join(folder, "unsigned-binary")
    local thin = path.join(folder, "unsigned-armv7-header")
    os.cp("/usr/bin/true", signed)
    os.cp("/usr/bin/true", unsigned)
    os.runv("codesign", {"--force", "-s", "-", signed})
    os.runv("codesign", {"--remove-signature", unsigned})
    write_file(thin, "\206\250\237\254" .. string.rep("\0", 60))
    for _, binary in ipairs({unsigned, thin}) do
        state = new_state({[remote] = "0123456789"})
        local refusal = raised_message(function ()
            swap(spec_of(remote, binary, path.join(folder, "unsigned-backup")), {}, fake_device(state), scratch)
        end)
        assert(refusal and refusal:find("no code signature", 1, true), "a Mach-O without a signature must be refused: " .. binary)
        assert(#state.fetches == 0 and #state.commands == 0 and #state.copies == 0,
            "an unsigned Mach-O must be refused before any device work")
    end
    state = new_state({[remote] = "0123456789"})
    swap(spec_of(remote, signed, path.join(folder, "signed-backup")), {}, fake_device(state), scratch)
    assert(state.remote[remote] == os.filesize(signed), "a signed Mach-O must be installed")

    -- Free space on / is read before and after: a loss over the threshold, or a reading that fails, restores the file.
    state = new_state({[remote] = "0123456789"})
    state.df_queue = {DF_FREE_KB, DF_FREE_KB - 2048}
    assert(refused(function () swap(spec_of(remote, localfile, path.join(folder, "space-backup")), {}, fake_device(state), scratch) end),
        "a swap that costs / more than the threshold must raise")
    assert(state.remote[remote] == 10, "a swap refused for free space on / must restore the file it replaced")
    state = new_state({[remote] = "0123456789"})
    state.df_queue = {DF_FREE_KB, "unreadable"}
    assert(refused(function () swap(spec_of(remote, localfile, path.join(folder, "unreadable-backup")), {}, fake_device(state), scratch) end),
        "a swap whose free space on / cannot be read afterwards must raise")
    assert(state.remote[remote] == 10, "a swap whose free space cannot be read must restore the file it replaced")

    local source = io.open(path.join(os.scriptdir(), "swap_app_files.lua"), "rb")
    local text = source:read("*a")
    source:close()
    assert(not text:find('os%.execv%(%"sh%"', 1) and not text:find("sh%s+%-c", 1),
        "the script must not run a shell string built from words")

    os.rm(folder)
    print("swap-app-files: self-test passed")
end
