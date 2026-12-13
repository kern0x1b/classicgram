-- Prepares a linked worktree: copies the git-ignored tg_config.h of the main checkout and links the worktree's build/ to
-- the main checkout's build/, so every checkout builds into one copy of the build results.
-- A worktree that already has a real build/ folder is not changed: it is reported, and its owner removes it.

function main()
    local worktree = os.iorunv("git", {"rev-parse", "--show-toplevel"}):trim()
    local common = path.absolute(os.iorunv("git", {"rev-parse", "--git-common-dir"}):trim())
    local main_checkout = path.directory(common)

    if worktree == main_checkout then
        print("worktree-prepare: this is the main checkout, nothing to copy")
        return
    end

    local config_dir = path.join(worktree, "src", "Resources", "Config")
    local main_config = path.join(main_checkout, "src", "Resources", "Config", "tg_config.h")
    if os.isfile(main_config) and not os.isfile(path.join(config_dir, "tg_config.h")) then
        os.cp(main_config, path.join(config_dir, "tg_config.h"))
        print("worktree-prepare: copied src/Resources/Config/tg_config.h")
    end

    local shared_build = path.join(main_checkout, "build")
    local build = path.join(worktree, "build")
    if os.islink(build) then
        print("worktree-prepare: build/ is already linked")
    elseif os.isdir(build) then
        print("worktree-prepare: build/ is a real folder in this worktree; remove it, then run this again to link the shared build/")
    else
        os.mkdir(shared_build)
        os.ln(shared_build, build)
        print("worktree-prepare: linked build/ to the shared build/ of the main checkout")
    end

    print("worktree-prepare: ready, run xmake -P . -y")
end
