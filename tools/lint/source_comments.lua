import("tree", {rootdir = os.scriptdir()})

local LUA = {".lua"}

function self_test()
    local kept = {
        'local a = "--not a comment"\n',
        "local b = 'a \\' -- still a string'\n",
        "local c = [[ -- inside a long string ]]\n",
        "local d = [==[ ]] -- ]==]\n",
    }
    for _, text in ipairs(kept) do
        tree.ensure(tree.strip_lua_comments(text) == text, "a comment marker inside a string is not a comment: " .. text)
    end
    tree.ensure(tree.strip_lua_comments("local e = 1 -- note\n") == "local e = 1 \n", "a line comment is removed up to its newline")
    tree.ensure(tree.strip_lua_comments("--[==[ one\ntwo ]==]local f = 2\n") == "local f = 2\n", "a long comment is removed whole")
end

function main(args)
    local check = table.contains(args, "--check")
    local paths = {}
    for _, arg in ipairs(args) do
        if arg:sub(1, 1) ~= "-" then paths[#paths + 1] = arg end
    end
    if #paths == 0 then paths = {"src"} end
    local extensions = table.join(tree.all_sources(), LUA)
    local files = {}
    for _, p in ipairs(paths) do
        if os.isdir(p) then
            table.join2(files, tree.walk(p, extensions, {}))
        else
            files[#files + 1] = p
        end
    end
    table.sort(files)
    local offenders = {}
    for _, file in ipairs(files) do
        local source = tree.read(file)
        local stripped
        if path.extension(file) == ".lua" then
            stripped = tree.strip_lua_comments(source)
        else
            stripped = tree.strip_comments(source)
        end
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
        for _, file in ipairs(offenders) do print("comment in " .. file) end
        return 1
    end
    if not check then print("stripped " .. #offenders .. " files") end
    return 0
end
