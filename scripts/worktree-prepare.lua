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

    print("worktree-prepare: ready, run xmake -P . -y")
end
