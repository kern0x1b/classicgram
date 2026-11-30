local FOREIGN_EXTENSIONS = {py = true, sh = true, bash = true, rb = true, pl = true, js = true}

local function foreign_shebang(first)
    if not first:match("^#!") then
        return false
    end
    return first:match("^#!%s*/bin/sh") or first:match("^#!%s*/bin/bash")
        or first:match("^#!%s*/usr/bin/env%s+sh") or first:match("^#!%s*/usr/bin/env%s+bash") or first:match("python")
end

local MACHINE = {"(~|\\$HOME|\\$\\{HOME\\})/(Git|Downloads|Desktop)/", "(^|[^A-Za-z])/Volumes/[A-Za-z]"}

local function machine_paths()
    local grep = {"-c", "core.quotepath=false", "grep", "-n", "-I", "-E"}
    local patterns = table.join(MACHINE, os.getenv("USER") and {"/Users/" .. os.getenv("USER") .. "([^A-Za-z0-9]|$)"} or {})
    for _, pattern in ipairs(patterns) do
        table.join2(grep, {"-e", pattern})
    end
    local found = try { function () return os.iorunv("git", grep) end } or ""
    local failures = 0
    for line in found:gmatch("[^\n]+") do
        local place = line:match("^([^:]+:%d+):")
        failures = failures + 1
        print(string.format("machine-paths: %s names a path of this machine; name the upstream and its version", place))
    end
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
