local FOREIGN_EXTENSIONS = {py = true, sh = true, bash = true, rb = true, pl = true, js = true}

local function foreign_shebang(first)
    if not first:match("^#!") then
        return false
    end
    return first:match("^#!%s*/bin/sh") or first:match("^#!%s*/bin/bash")
        or first:match("^#!%s*/usr/bin/env%s+sh") or first:match("^#!%s*/usr/bin/env%s+bash") or first:match("python")
end

local function machine_paths()
    local listing = os.tmpfile()
    local status = os.execv("git", {"-c", "core.quotepath=false", "grep", "-n", "-I", "-E",
        "-e", "(~|\\$HOME|\\$\\{HOME\\})\"?/(Git|Downloads|Desktop)/", "-e", "(^|[^A-Za-z])/Volumes/[A-Za-z]",
        "-e", "/Users/[A-Za-z]", "-e", "/var/folders/", "--", ".", ":(exclude)scripts/check-tracked-files.lua"}, {try = true, stdout = listing})
    if status ~= 0 and status ~= 1 then
        raise("git grep for paths of this machine failed with %d", status)
    end
    local failures = 0
    for line in io.readfile(listing):gmatch("[^\n]+") do
        failures = failures + 1
        print(string.format("tracked-files: %s names a path of this machine; name the upstream and its version", line:match("^([^:]+:%d+):")))
    end
    os.rm(listing)
    return failures
end

local function account_identities()
    local identities = {}
    local candidates = {os.getenv("USER") or "", (os.iorunv("id", {"-F"}, {try = true}) or "")}
    for _, candidate in ipairs(candidates) do
        local folded = candidate:lower():gsub("[^%w]", "")
        if #folded >= 5 then
            table.insert(identities, folded)
        end
    end
    return identities
end

local function machine_identities(file, identities)
    local handle = assert(io.open(file, "rb"))
    local content = handle:read("a") or ""
    handle:close()
    if content:find("\0", 1, true) then
        return 0
    end
    local failures = 0
    local number = 0
    for line in (content .. "\n"):gmatch("([^\n]*)\n") do
        number = number + 1
        local folded = line:lower():gsub("[^%w]", "")
        for _, identity in ipairs(identities) do
            if folded:find(identity, 1, true) then
                failures = failures + 1
                print(string.format("tracked-files: %s:%d names the account of this machine; use an invented person", file, number))
                break
            end
        end
    end
    return failures
end

function main()
    local failures = machine_paths()
    local identities = account_identities()
    local files = 0
    for file in os.iorunv("git", {"ls-files"}):gmatch("[^\n]+") do
        if not file:find("/DEBIAN/", 1, true) then
            files = files + 1
            failures = failures + machine_identities(file, identities)
            local extension = path.extension(file):sub(2):lower()
            local handle = assert(io.open(file, "rb"))
            local first = (handle:read("l") or ""):match("^[^\r\n]*")
            handle:close()
            if FOREIGN_EXTENSIONS[extension] then
                failures = failures + 1
                print(string.format("foreign-scripts: %s is a .%s script; the repository is Lua only", file, extension))
            elseif foreign_shebang(first) then
                failures = failures + 1
                print(string.format("foreign-scripts: %s:1 starts with %s; use xmake lua", file, first))
            end
        end
    end
    if failures > 0 then
        print(string.format("tracked-files: %d problem(s)", failures))
        os.exit(1)
    end
    print(string.format("tracked-files: %d tracked file(s), no foreign scripts outside DEBIAN, no path or account name of this machine", files))
    os.exit(0)
end
