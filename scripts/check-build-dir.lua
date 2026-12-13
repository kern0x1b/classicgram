-- Checks that a linked worktree has no build/ folder of its own: its build/ must be a symbolic link to the build/ of the
-- main checkout, so that the build results exist once per machine. The main checkout has no link to check.
--
-- usage: xmake lua scripts/check-build-dir.lua

function main()
    local git_dir = path.absolute(os.iorunv("git", {"rev-parse", "--git-dir"}):trim())
    local common = path.absolute(os.iorunv("git", {"rev-parse", "--git-common-dir"}):trim())
    if git_dir == common then
        print("check-build-dir: main checkout, its build/ is the shared one")
        return
    end

    -- The worktree's own root: os.projectdir() is the project xmake resolved, which may be the main checkout.
    local worktree = os.iorunv("git", {"rev-parse", "--show-toplevel"}):trim()
    local shared = path.join(path.directory(common), "build")
    local build = path.join(worktree, "build")
    if os.islink(build) then
        local target = os.iorunv("readlink", {build}):trim()
        if path.absolute(target, worktree) == path.absolute(shared) then
            print("check-build-dir: build/ links to the shared build/")
            return
        end
        raise("check-build-dir: build/ links to %s, not to the shared build/ %s; remove the link and run scripts/worktree-prepare.lua", target, shared)
    end
    if os.isdir(build) then
        raise("check-build-dir: this linked worktree has its own build/ folder; remove it and run scripts/worktree-prepare.lua, so the build results are shared")
    end
    raise("check-build-dir: build/ is missing in this linked worktree; run scripts/worktree-prepare.lua")
end
