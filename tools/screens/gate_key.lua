local APP_EXCLUDES = {":!coordination", ":!tools/screens/gate.zsh"}
local APP_SCOPE = {":!tests", ":!tools/screens/*selftest*", ":!tools/lint"}

local function indexed(dir, excludes)
    local args = {"-C", dir, "ls-files", "-s", "--", "."}
    table.join2(args, excludes)
    local text, errors = os.iorunv("git", args)
    if not text then
        raise("git ls-files in %s: %s", dir, errors or "no output")
    end
    return text
end

local function digest(text)
    local scratch = path.join(os.projectdir(), "build", "scratch")
    os.mkdir(scratch)
    local file = path.join(scratch, "gate-key-" .. hash.uuid():sub(1, 8))
    io.writefile(file, text)
    local value = hash.sha256(file)
    os.rm(file)
    return value:sub(1, 40)
end

function main(project)
    local app = indexed(project or os.projectdir(), APP_EXCLUDES)
    local app_scope = indexed(project or os.projectdir(), table.join(table.copy(APP_EXCLUDES), APP_SCOPE))
    print(digest("app\n" .. app))
    print(digest("app\n" .. app_scope))
end
