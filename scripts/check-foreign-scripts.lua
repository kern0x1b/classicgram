local FOREIGN_EXTENSIONS = {py = true, sh = true, bash = true, rb = true, pl = true, js = true}

local function foreign_shebang(first)
    if not first:match("^#!") then
        return false
    end
    return first:match("^#!%s*/bin/sh") or first:match("^#!%s*/bin/bash")
        or first:match("^#!%s*/usr/bin/env%s+sh") or first:match("^#!%s*/usr/bin/env%s+bash") or first:match("python")
end

function main()
    local failures = 0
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
        print(string.format("foreign-scripts: %d file(s) outside the DEBIAN maintainer scripts", failures))
        os.exit(1)
    end
    print(string.format("foreign-scripts: %d tracked file(s), no foreign scripts outside DEBIAN", files))
    os.exit(0)
end
