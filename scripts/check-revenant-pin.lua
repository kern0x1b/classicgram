-- Checks that xmake-requires.lock holds every revenant@ requirement of xmake.lua on the pinned commit, under the exact key
-- xmake computes for it.
--
-- xmake looks a requirement up in the lock by its whole key: the require string, '#', and a hash of the requirement.
-- A requirement without configs has the hash NO_CONFIG_HASH; one with configs in add_requires has a hash of them
-- (revenant@libcxx#5a7b3a05 for packaged=true), which xmake's own requirekey module computes and this check calls.
-- A key the lock does not hold makes xmake read that package's recipe from the tip of the unlocked repository and
-- rewrite the lock, so the lock must hold the exact key of every requirement, and configs must be a literal table
-- the check can read. A failing check stops the build before that happens.
--
-- usage: xmake lua scripts/check-revenant-pin.lua [xmake.lua] [xmake-requires.lock]
--        xmake lua scripts/check-revenant-pin.lua --self-test

local REVENANT = "revenant@"
local NO_CONFIG_HASH = "f56260b5"
-- The revenant commit this repository is pinned to. Every revenant@ entry of the lock must name it.
local PIN = "d19bb199d2e4830ff0f38906176a7d4dc6a40216"

local function read(file)
    local handle = io.open(file, "rb")
    if not handle then
        print(string.format("revenant-pin: cannot read %s", file))
        os.exit(1)
    end
    local text = handle:read("a")
    handle:close()
    return text
end

-- Every revenant@ key of the lock, with the commit of its repository.
local function locked_keys(text)
    local keys, current = {}, nil
    for line in text:gmatch("[^\n]+") do
        local key = line:match('^%s*%["([^"]+)"%]%s*=%s*{')
        if key then
            current = key
        end
        local commit = line:match('commit%s*=%s*"([0-9a-f]+)"')
        if commit and current and current:sub(1, #REVENANT) == REVENANT then
            keys[#keys + 1] = {key = current, commit = commit}
        end
    end
    return keys
end

-- The revenant requirements of xmake.lua: the dependency table, add_requires and add_deps. Each carries whether it has
-- configs in add_requires, which change its key. A requirement that appears more than once keeps the configs of any
-- of its lines.
-- configs is the literal text of the configs table, false when there is none, or true when there is one the check
-- cannot read (a variable).
local function requirements(text)
    local found, index = {}, {}
    local function add(requirement, configs)
        local item = index[requirement]
        if item then
            if configs then
                item.configs = configs
            end
            return
        end
        item = {requirement = requirement, configs = configs}
        found[#found + 1] = item
        index[requirement] = item
    end
    for line in text:gmatch("[^\n]+") do
        local name, version, rest = line:match('{%s*"([^"]+)"%s*,%s*"([^"]*)"%s*,%s*"revenant@"(.*)$')
        if name then
            -- A fourth element of a revenant row is the configs add_requires receives (dependency[4]); the row ends at
            -- '}', so a comma right after the third element means there is one.
            local configs = false
            if rest:match("^%s*,") then
                configs = rest:match("^%s*,%s*(%b{})") or true
            end
            add(REVENANT .. name .. (version == "" and "" or (" " .. version)), configs)
        end
        local spec, after = line:match('add_requires%("(revenant@[^"]*)"(.*)$')
        if spec then
            local configs = false
            if after:find("configs", 1, true) then
                configs = after:match("configs%s*=%s*(%b{})") or true
            end
            add(spec, configs)
        end
    end
    for requirement in text:gmatch('add_deps%("(revenant@[^"]+)"') do
        add(requirement, false)
    end
    return found
end

-- The hash xmake puts after '#' in the lock key of a requirement with these configs.
local function key_hash(configs)
    import("private.action.require.impl.utils.requirekey")
    return requirekey({configs = configs}, {hash = true})
end

-- The configs table a literal holds, or nil when it is not a plain table literal.
local function read_configs(literal)
    local value = try { function () return string.deserialize(literal) end }
    return type(value) == "table" and value or nil
end

-- Problems of one xmake.lua and one lock, and what the lock holds. Pure: the self-test calls it on fixtures.
local function evaluate(xmake_text, lock_text)
    local problems = {}
    local keys = locked_keys(lock_text)
    local commits, distinct, off_pin = {}, 0, 0
    for _, entry in ipairs(keys) do
        if not commits[entry.commit] then
            commits[entry.commit] = true
            distinct = distinct + 1
        end
        if entry.commit ~= PIN then
            off_pin = off_pin + 1
        end
    end
    if distinct > 1 then
        problems[#problems + 1] = string.format("the lock has revenant entries on %d commits; all must name the pin", distinct)
    end
    if off_pin > 0 then
        problems[#problems + 1] = string.format("%d revenant lock %s not on the pin commit %s; every revenant entry must name it",
            off_pin, off_pin == 1 and "entry" or "entries", PIN)
    end

    local wanted = requirements(xmake_text)
    for _, item in ipairs(wanted) do
        local configs = type(item.configs) == "string" and read_configs(item.configs) or nil
        if item.configs and not configs then
            problems[#problems + 1] = string.format("'%s' has configs the check cannot read; write them as a literal table in add_requires, so its lock key can be computed", item.requirement)
        else
            local expected = item.requirement .. "#" .. (configs and key_hash(configs) or NO_CONFIG_HASH)
            local found = false
            for _, entry in ipairs(keys) do
                if entry.key == expected then
                    found = true
                    break
                end
            end
            if not found then
                problems[#problems + 1] = string.format("'%s' has no lock key '%s'; the build would read its recipe from the unlocked tip", item.requirement, expected)
            end
        end
    end
    return problems, {entries = #keys, commit = PIN, requirements = #wanted}
end

-- Fixtures for --self-test. expect lists a substring that one problem of the pair must contain, one per problem;
-- an empty list is a clean pair.
local SELF_TESTS = {
    {name = "clean pair", expect = {},
     xmake = [[
    {"openssl", "", "revenant@"},
    {"libcxx", "", "revenant@"},
]] .. '    add_deps("revenant@libcxx", {alias = "libcxx"})\n',
     lock = [[
        ["revenant@openssl#f56260b5"] = {
            repo = {
                commit = "d19bb199d2e4830ff0f38906176a7d4dc6a40216",
            },
        },
        ["revenant@libcxx#f56260b5"] = {
            repo = {
                commit = "d19bb199d2e4830ff0f38906176a7d4dc6a40216",
            },
        },
]]},
    {name = "a non-revenant row with a fourth element", expect = {},
     xmake = [[
    {"openssl", "", "revenant@"},
    {"opus", "1.6.1+68.g503d81b", "", {shared = true}},
]],
     lock = [[
        ["revenant@openssl#f56260b5"] = {
            repo = {
                commit = "d19bb199d2e4830ff0f38906176a7d4dc6a40216",
            },
        },
]]},
    {name = "the e6a62f48 pair: versions and packaged configs", expect = {"has no lock key 'revenant@openssl 4.0.2#f56260b5'", "has no lock key 'revenant@libcxx 23.1.1#5a7b3a05'"},
     xmake = [[
    {"openssl", "4.0.2", "revenant@"},
    {"libcxx", "23.1.1", "revenant@", {packaged = true}},
]],
     lock = [[
        ["revenant@openssl#f56260b5"] = {
            repo = {
                commit = "d19bb199d2e4830ff0f38906176a7d4dc6a40216",
            },
        },
        ["revenant@libcxx#f56260b5"] = {
            repo = {
                commit = "d19bb199d2e4830ff0f38906176a7d4dc6a40216",
            },
        },
]]},
    {name = "the 76082259 pair: packaged configs on libcxx", expect = {"has no lock key 'revenant@libcxx#5a7b3a05'"},
     xmake = [[
    {"openssl", "", "revenant@"},
    {"libcxx", "", "revenant@", {packaged = true}},
]],
     lock = [[
        ["revenant@openssl#f56260b5"] = {
            repo = {
                commit = "d19bb199d2e4830ff0f38906176a7d4dc6a40216",
            },
        },
        ["revenant@libcxx#f56260b5"] = {
            repo = {
                commit = "d19bb199d2e4830ff0f38906176a7d4dc6a40216",
            },
        },
]]},
    {name = "configs in a fourth element of a revenant row", expect = {"has configs the check cannot read"},
     xmake = [[
    {"libcxx", "", "revenant@", libcxx_configs},
]],
     lock = [[
        ["revenant@libcxx#f56260b5"] = {
            repo = {
                commit = "d19bb199d2e4830ff0f38906176a7d4dc6a40216",
            },
        },
]]},
    {name = "configs of a repeated requirement", expect = {"has no lock key 'revenant@libcxx#5a7b3a05'"},
     xmake = [[
    {"libcxx", "", "revenant@"},
    add_requires("revenant@libcxx", {configs = {packaged = true}})
]],
     lock = [[
        ["revenant@libcxx#f56260b5"] = {
            repo = {
                commit = "d19bb199d2e4830ff0f38906176a7d4dc6a40216",
            },
        },
]]},
    {name = "configs hashed into the key", expect = {},
     xmake = [[
    {"libcxx", "", "revenant@", {packaged = true}},
]],
     lock = [[
        ["revenant@libcxx#5a7b3a05"] = {
            repo = {
                commit = "d19bb199d2e4830ff0f38906176a7d4dc6a40216",
            },
        },
]]},
    {name = "configs in add_requires hashed into the key", expect = {},
     xmake = [[
add_requires("revenant@backports", {alias = "backports", configs = {libraries = "AVFoundationBackports,GraphicsBackports,FoundationBackports"}})
]],
     lock = [[
        ["revenant@backports#0208c818"] = {
            repo = {
                commit = "d19bb199d2e4830ff0f38906176a7d4dc6a40216",
            },
        },
]]},
    {name = "configs in add_requires whose key the lock lacks", expect = {"has no lock key 'revenant@backports#0208c818'"},
     xmake = [[
add_requires("revenant@backports", {alias = "backports", configs = {libraries = "AVFoundationBackports,GraphicsBackports,FoundationBackports"}})
]],
     lock = [[
        ["revenant@backports#f56260b5"] = {
            repo = {
                commit = "d19bb199d2e4830ff0f38906176a7d4dc6a40216",
            },
        },
]]},
    {name = "two commits in the lock", expect = {"on 2 commits", "1 revenant lock entry not on the pin commit"},
     xmake = [[
    {"openssl", "", "revenant@"},
]],
     lock = [[
        ["revenant@openssl#f56260b5"] = {
            repo = {
                commit = "d19bb199d2e4830ff0f38906176a7d4dc6a40216",
            },
        },
        ["revenant@apple-compat#f56260b5"] = {
            repo = {
                commit = "f704acd529fa38de17d201b6285141367d2eb6da",
            },
        },
]]},
    {name = "every entry on one commit that is not the pin", expect = {"2 revenant lock entries not on the pin commit"},
     xmake = [[
    {"openssl", "", "revenant@"},
    {"libcxx", "", "revenant@"},
]],
     lock = [[
        ["revenant@openssl#f56260b5"] = {
            repo = {
                commit = "f704acd529fa38de17d201b6285141367d2eb6da",
            },
        },
        ["revenant@libcxx#f56260b5"] = {
            repo = {
                commit = "f704acd529fa38de17d201b6285141367d2eb6da",
            },
        },
]]},
}

-- A requirement that lives in a file xmake.lua includes is read and checked: the lock lacks it, so it is a problem.
local function included_file_case()
    local files = {
        ["xmake.lua"] = 'includes("xmake/packages.lua")\n',
        ["xmake/packages.lua"] = '    add_deps("revenant@openssl", {alias = "openssl"})\n',
    }
    local project = import("tools.build.project_text", {rootdir = path.join(os.scriptdir(), "..")})
    local collected = project.collect("xmake.lua", function (file) return files[file] end, function (file) return files[file] ~= nil end)
    local problems = evaluate(collected, "")
    for _, problem in ipairs(problems) do
        if problem:find("openssl", 1, true) then
            return true
        end
    end
    return false
end

local function self_test()
    local failures = 0
    for _, case in ipairs(SELF_TESTS) do
        local problems = evaluate(case.xmake, case.lock)
        local ok = #problems == #case.expect
        if not ok then
            print(string.format("revenant-pin: self-test '%s' gave %d problem(s), expected %d", case.name, #problems, #case.expect))
        end
        for _, text in ipairs(case.expect) do
            local found = false
            for _, problem in ipairs(problems) do
                if problem:find(text, 1, true) then
                    found = true
                    break
                end
            end
            if not found then
                ok = false
                print(string.format("revenant-pin: self-test '%s' has no problem containing '%s'", case.name, text))
            end
        end
        if not ok then
            failures = failures + 1
            for _, problem in ipairs(problems) do
                print("  " .. problem)
            end
        end
    end
    if not included_file_case() then
        print("revenant-pin: self-test 'requirement in an included file' has no problem containing 'openssl'")
        failures = failures + 1
    end
    if failures > 0 then
        print(string.format("revenant-pin: self-test failed in %d case(s)", failures))
        os.exit(1)
    end
    print(string.format("revenant-pin: self-test passed (%d cases)", #SELF_TESTS))
    os.exit(0)
end

function main(xmake_file, lock_file)
    if xmake_file == "--self-test" then
        self_test()
    end
    xmake_file = xmake_file or "xmake.lua"
    lock_file = lock_file or "xmake-requires.lock"
    -- xmake.lua with the project files it includes: a requirement in an included file is checked too.
    local project = import("tools.build.project_text", {rootdir = path.join(os.scriptdir(), "..")})
    local problems, info = evaluate(project.collect(xmake_file), read(lock_file))
    for _, problem in ipairs(problems) do
        print(string.format("revenant-pin: %s: %s", lock_file, problem))
    end
    if #problems > 0 then
        print(string.format("revenant-pin: %d problem(s) in %s against %s", #problems, xmake_file, lock_file))
        os.exit(1)
    end
    print(string.format("revenant-pin: %d revenant lock entries on %s; %d requirement(s), each under its exact key",
        info.entries, info.commit, info.requirements))
    os.exit(0)
end
