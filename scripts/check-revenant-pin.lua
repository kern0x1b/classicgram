-- Checks that xmake-requires.lock holds every revenant@ requirement of xmake.lua on one pinned commit, under the
-- exact key xmake computes for it.
--
-- xmake looks a requirement up in the lock by its whole key: the require string, '#', and a hash of the requirement.
-- A requirement without configs has the hash NO_CONFIG_HASH. A requirement with configs in add_requires has a hash
-- of them (revenant@libcxx#5a7b3a05 for packaged=true), which the lock does not hold; xmake then reads that package's
-- recipe from the tip of the unlocked repository and rewrites the lock. So: no configs in add_requires for revenant,
-- and the lock must hold the exact key of every requirement. A failing check stops the build before that happens.
--
-- usage: xmake lua scripts/check-revenant-pin.lua [xmake.lua] [xmake-requires.lock]
--        xmake lua scripts/check-revenant-pin.lua --self-test

local REVENANT = "revenant@"
local NO_CONFIG_HASH = "f56260b5"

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
-- configs in add_requires, which change its key.
local function requirements(text)
    local found, seen = {}, {}
    local function add(requirement, has_configs)
        if not seen[requirement] then
            seen[requirement] = true
            found[#found + 1] = {requirement = requirement, configs = has_configs}
        end
    end
    for line in text:gmatch("[^\n]+") do
        local name, version, rest = line:match('{%s*"([^"]+)"%s*,%s*"([^"]*)"%s*,%s*"revenant@"(.*)$')
        if name then
            local configs = rest:find(",%s*{") ~= nil
            add(REVENANT .. name .. (version == "" and "" or (" " .. version)), configs)
        end
        local spec, after = line:match('add_requires%("(revenant@[^"]*)"(.*)$')
        if spec then
            add(spec, after:find("configs", 1, true) ~= nil)
        end
    end
    for requirement in text:gmatch('add_deps%("(revenant@[^"]+)"') do
        add(requirement, false)
    end
    return found
end

-- Problems of one xmake.lua and one lock, and what the lock holds. Pure: the self-test calls it on fixtures.
local function evaluate(xmake_text, lock_text)
    local problems = {}
    local keys = locked_keys(lock_text)
    local commits, distinct, commit = {}, 0, "none"
    for _, entry in ipairs(keys) do
        if not commits[entry.commit] then
            commits[entry.commit] = true
            distinct = distinct + 1
            commit = entry.commit
        end
    end
    if distinct > 1 then
        problems[#problems + 1] = string.format("the lock has revenant entries on %d commits; all must name the pin", distinct)
    end

    local wanted = requirements(xmake_text)
    for _, item in ipairs(wanted) do
        if item.configs then
            problems[#problems + 1] = string.format("'%s' has configs in add_requires; its lock key carries a hash of them, which the lock does not hold: move them to add_requireconfs", item.requirement)
        else
            local expected = item.requirement .. "#" .. NO_CONFIG_HASH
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
    return problems, {entries = #keys, commit = commit, requirements = #wanted}
end

-- Fixtures for --self-test: each names how many problems its pair must produce (0 = a clean pair).
local SELF_TESTS = {
    {name = "clean pair", expect = 0,
     xmake = [[
    {"openssl", "", "revenant@"},
    {"libcxx", "", "revenant@"},
]] .. '    add_deps("revenant@libcxx", {alias = "libcxx"})\n',
     lock = [[
        ["revenant@openssl#f56260b5"] = {
            repo = {
                commit = "f21103a8ba96933fe05682d01edc292b2434a25a",
            },
        },
        ["revenant@libcxx#f56260b5"] = {
            repo = {
                commit = "f21103a8ba96933fe05682d01edc292b2434a25a",
            },
        },
]]},
    {name = "the e6a62f48 pair: versions and packaged configs", expect = 2,
     xmake = [[
    {"openssl", "4.0.2", "revenant@"},
    {"libcxx", "23.1.1", "revenant@", {packaged = true}},
]],
     lock = [[
        ["revenant@openssl#f56260b5"] = {
            repo = {
                commit = "f21103a8ba96933fe05682d01edc292b2434a25a",
            },
        },
        ["revenant@libcxx#f56260b5"] = {
            repo = {
                commit = "f21103a8ba96933fe05682d01edc292b2434a25a",
            },
        },
]]},
    {name = "the 76082259 pair: packaged configs on libcxx", expect = 1,
     xmake = [[
    {"openssl", "", "revenant@"},
    {"libcxx", "", "revenant@", {packaged = true}},
]],
     lock = [[
        ["revenant@openssl#f56260b5"] = {
            repo = {
                commit = "f21103a8ba96933fe05682d01edc292b2434a25a",
            },
        },
        ["revenant@libcxx#f56260b5"] = {
            repo = {
                commit = "f21103a8ba96933fe05682d01edc292b2434a25a",
            },
        },
]]},
    {name = "configs hashed into the key", expect = 1,
     xmake = [[
    {"libcxx", "", "revenant@", {packaged = true}},
]],
     lock = [[
        ["revenant@libcxx#5a7b3a05"] = {
            repo = {
                commit = "f21103a8ba96933fe05682d01edc292b2434a25a",
            },
        },
]]},
    {name = "two commits in the lock", expect = 1,
     xmake = [[
    {"openssl", "", "revenant@"},
]],
     lock = [[
        ["revenant@openssl#f56260b5"] = {
            repo = {
                commit = "f21103a8ba96933fe05682d01edc292b2434a25a",
            },
        },
        ["revenant@apple-compat#f56260b5"] = {
            repo = {
                commit = "f704acd529fa38de17d201b6285141367d2eb6da",
            },
        },
]]},
}

local function self_test()
    local failures = 0
    for _, case in ipairs(SELF_TESTS) do
        local problems = evaluate(case.xmake, case.lock)
        if #problems ~= case.expect then
            failures = failures + 1
            print(string.format("revenant-pin: self-test '%s' gave %d problem(s), expected %d", case.name, #problems, case.expect))
            for _, problem in ipairs(problems) do
                print("  " .. problem)
            end
        end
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
    local problems, info = evaluate(read(xmake_file), read(lock_file))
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
