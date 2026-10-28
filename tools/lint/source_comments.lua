import("tree", {rootdir = os.scriptdir()})

function main(args)
    local check = tree.has_flag(args, "--check")
    local paths = {}
    for _, arg in ipairs(args) do
        if arg:sub(1, 1) ~= "-" then
            paths[#paths + 1] = arg
        end
    end
    if #paths == 0 then
        paths = {"src"}
    end
    local files = {}
    for _, p in ipairs(paths) do
        if os.isdir(p) then
            table.join2(files, tree.walk(p, tree.all_sources(), {}))
        else
            files[#files + 1] = p
        end
    end
    table.sort(files)
    local offenders = {}
    for _, file in ipairs(files) do
        local source = tree.read(file)
        local stripped = tree.strip_comments(source)
        if stripped ~= source then
            offenders[#offenders + 1] = file
            if not check then
                local handle = io.open(file, "wb")
                handle:write(stripped)
                handle:close()
            end
        end
    end
    if check and #offenders > 0 then
        for _, file in ipairs(offenders) do
            print("comment in " .. file)
        end
        return 1
    end
    if not check then
        print("stripped " .. #offenders .. " files")
    end
    return 0
end
