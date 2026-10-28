local tree = import("tree", {rootdir = os.scriptdir()})

local HELPERS = {lint = true, tree = true, regex = true}

function checks()
    local names = {}
    for _, file in ipairs(os.files(path.join(os.scriptdir(), "*.lua"))) do
        local name = path.basename(file)
        if not HELPERS[name] then
            names[#names + 1] = (name:gsub("_", "-"))
        end
    end
    table.sort(names)
    return names
end

function load(name)
    return import((name:gsub("-", "_")), {rootdir = os.scriptdir()})
end

function self_test_all()
    local failed = tree.self_test()
    for _, name in ipairs(checks()) do
        local module = load(name)
        if module.self_test then
            failed = failed | module.self_test()
        end
    end
    return failed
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
        os.exit(self_test_all())
    end
    if not table.contains(checks(), first) then
        io.stderr:write("lint.lua: no check named " .. first .. "; checks: " .. table.concat(checks(), " ") .. "\n")
        os.exit(2)
    end
    os.exit(load(first).main({table.unpack(argv, 2)}))
end
