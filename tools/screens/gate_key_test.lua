local function git(dir, args)
    local text, errors = os.iorunv("git", table.join({"-C", dir}, args))
    if not text then
        raise("git %s: %s", table.concat(args, " "), errors or "no output")
    end
    return text
end

local function commit(dir)
    git(dir, {"init", "-q"})
    git(dir, {"add", "-A"})
    git(dir, {"-c", "user.email=key@test", "-c", "user.name=key", "commit", "-qm", "init"})
end

local function write(dir, name, text)
    io.writefile(path.join(dir, name), text)
end

function main()
    local scratch = path.join(os.projectdir(), "build", "scratch", "gate-key-test")
    os.rm(scratch)
    os.mkdir(scratch)
    local rev, app = path.join(scratch, "rev"), path.join(scratch, "app")
    os.mkdir(rev)
    os.mkdir(app)
    os.mkdir(path.join(rev, "docs"))
    os.mkdir(path.join(rev, "docs", "guide"))
    os.mkdir(path.join(app, "src"))
    os.mkdir(path.join(app, "tools"))
    os.mkdir(path.join(app, "tools", "lint"))
    write(rev, "xmake.lua", "toolchain\n")
    write(rev, "docs/guide/a.md", "guide\n")
    write(app, "xmake.lua", "app\n")
    write(app, "src/a.m", "source\n")
    write(app, "src/SOURCES.md", "source list\n")
    write(app, "tools/lint/a.lua", "lint\n")
    commit(rev)
    commit(app)

    local xmakew = path.join(os.getenv("REVENANT_PATH") or "", "xmakew")
    local function keys()
        local text = os.iorunv(xmakew, {"l", "-P", os.projectdir(), "tools/screens/gate_key.lua", rev, app})
        local result = text:split("\n")
        assert(#result >= 2, "gate_key printed " .. tostring(text))
        return result[1]:trim(), result[2]:trim()
    end

    local all, scoped = keys()
    assert(#all == 40 and all:match("^[0-9a-f]+$"), "KEY_ALL is not a digest: " .. all)
    assert(#scoped == 40 and scoped:match("^[0-9a-f]+$"), "KEY_APP is not a digest: " .. scoped)

    write(rev, "docs/guide/a.md", "a different guide\n")
    git(rev, {"add", "-A"})
    git(rev, {"-c", "user.email=key@test", "-c", "user.name=key", "commit", "-qm", "docs"})
    local all_docs, scoped_docs = keys()
    assert(all_docs == all and scoped_docs == scoped, "a docs-only commit in revenant invalidated the gate")

    write(rev, "xmake.lua", "toolchain changed\n")
    git(rev, {"add", "-A"})
    git(rev, {"-c", "user.email=key@test", "-c", "user.name=key", "commit", "-qm", "toolchain"})
    local all_tool, scoped_tool = keys()
    assert(all_tool ~= all and scoped_tool ~= scoped, "a toolchain commit in revenant did not invalidate the gate")

    write(app, "src/SOURCES.md", "source list changed\n")
    git(app, {"add", "-A"})
    git(app, {"-c", "user.email=key@test", "-c", "user.name=key", "commit", "-qm", "sources"})
    local all_sources, scoped_sources = keys()
    assert(all_sources ~= all_tool and scoped_sources ~= scoped_tool, "an input markdown file did not invalidate the gate")

    write(app, "src/a.m", "source changed\n")
    git(app, {"add", "-A"})
    git(app, {"-c", "user.email=key@test", "-c", "user.name=key", "commit", "-qm", "source"})
    local all_src, scoped_src = keys()
    assert(all_src ~= all_sources, "an app source commit did not invalidate KEY_ALL")
    assert(scoped_src ~= scoped_sources, "an app source commit did not invalidate KEY_APP")

    write(app, "tools/lint/a.lua", "lint changed\n")
    git(app, {"add", "-A"})
    git(app, {"-c", "user.email=key@test", "-c", "user.name=key", "commit", "-qm", "lint"})
    local all_lint, scoped_lint = keys()
    assert(all_lint ~= all_src, "a lint commit did not invalidate KEY_ALL")
    assert(scoped_lint == scoped_src, "a lint commit invalidated KEY_APP")

    local gate = io.readfile(path.join(os.projectdir(), "tools", "screens", "gate.zsh"))
    assert(gate:find("run_step check $KEY_ALL raw check -P .", 1, true), "check must bypass the budget wrapper")
    assert(gate:find('if [ -n "$raw" ]', 1, true), "run_step lost its raw branch")

    local function seeded_class(extra)
        local envs = {GATE_SEED = "1"}
        if extra then
            envs.GATE_BUDGET_CLASS = extra
        end
        os.iorunv("/bin/zsh", {"tools/screens/gate.zsh"}, {envs = envs})
        return io.readfile(path.join(os.projectdir(), "build", ".gate", "budget-class")):trim()
    end
    assert(seeded_class() == "normal", "the gate claims critical priority by default")
    assert(seeded_class("critical") == "critical", "GATE_BUDGET_CLASS does not select critical")

    os.rm(scratch)
    print("gate-key test: passed")
end
