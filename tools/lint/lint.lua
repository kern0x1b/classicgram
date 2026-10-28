local tree = import("tree", {rootdir = os.scriptdir()})

local HELPERS = {lint = true, tree = true, regex = true}

function checks()
    local names = {}
    for _, file in ipairs(os.files(path.join(os.scriptdir(), "*.lua"))) do
        local name = path.basename(file)
        if not HELPERS[name] then names[#names + 1] = (name:gsub("_", "-")) end
    end
    table.sort(names)
    return names
end

function load(name)
    return import((name:gsub("-", "_")), {rootdir = os.scriptdir()})
end

local function self_test(name)
    load(name).self_test()
    print("lint-" .. name .. ": self-test passed")
end

function main(...)
    local argv = {...}
    local first = argv[1]
    if not first or first == "-h" or first == "--help" or first == "--list" then
        print("usage: lint.lua CHECK [ARGS...] | lint.lua --self-test")
        print("checks: " .. table.concat(checks(), " "))
        os.exit(first and 0 or 2)
    end
    if first == "--self-test" then
        tree.self_test()
        for _, name in ipairs(checks()) do
            if load(name).self_test then self_test(name) end
        end
        os.exit(0)
    end
    if not table.contains(checks(), first) then
        io.stderr:write("lint.lua: no check named " .. first .. "; checks: " .. table.concat(checks(), " ") .. "\n")
        os.exit(2)
    end
    local args, module = {table.unpack(argv, 2)}, load(first)
    if module.self_test and table.contains(args, "--self-test") then
        self_test(first)
        os.exit(0)
    end
    os.exit(module.main(args))
end
