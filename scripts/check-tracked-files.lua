local FOREIGN_EXTENSIONS = {py = true, sh = true, bash = true, rb = true, pl = true, js = true}

local function foreign_shebang(first)
    if not first:match("^#!") then
        return false
    end
    return first:match("^#!%s*/bin/sh") or first:match("^#!%s*/bin/bash")
        or first:match("^#!%s*/usr/bin/env%s+sh") or first:match("^#!%s*/usr/bin/env%s+bash") or first:match("python")
end

-- Home folders, mounted volumes and temporary folders of a machine; this file holds the patterns.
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

function main()
    local failures = machine_paths()
    local files = 0
    for file in os.iorunv("git", {"ls-files"}):gmatch("[^\n]+") do
        if not file:find("/DEBIAN/", 1, true) then
            files = files + 1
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
    print(string.format("tracked-files: %d tracked file(s), no foreign scripts outside DEBIAN and no path of this machine", files))
    os.exit(0)
end
