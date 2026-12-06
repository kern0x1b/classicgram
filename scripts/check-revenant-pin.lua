-- Checks that xmake-requires.lock holds every revenant@ requirement of xmake.lua on one pinned commit.
--
-- xmake looks a requirement up in the lock by its key, the require string plus a hash ("revenant@openssl#f56260b5").
-- A requirement with no key of its own is not found, so xmake reads that package's recipe from the tip of the
-- unlocked repository and rewrites the lock to that tip. This check fails before a build can do that.
--
-- usage: xmake lua scripts/check-revenant-pin.lua [xmake.lua] [xmake-requires.lock]

local REVENANT = "revenant@"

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

-- Every revenant@ key of the lock with the commit of its repository.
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

-- The requirement strings xmake.lua makes for revenant: the dependency table entries, and add_deps.
local function requirements(text)
    local found, seen = {}, {}
    local function add(requirement)
        if not seen[requirement] then
            seen[requirement] = true
            found[#found + 1] = requirement
        end
    end
    for name, version in text:gmatch('{%s*"([^"]+)"%s*,%s*"([^"]*)"%s*,%s*"revenant@"') do
        add(REVENANT .. name .. (version == "" and "" or (" " .. version)))
    end
    for requirement in text:gmatch('add_deps%("(revenant@[^"]+)"') do
        add(requirement)
    end
    return found
end

-- The requirement a lock key belongs to: the key without its hash.
local function key_requirement(key)
    return key:match("^(.*)#[^#]*$")
end

function main(xmake_file, lock_file)
    xmake_file = xmake_file or "xmake.lua"
    lock_file = lock_file or "xmake-requires.lock"
    local failures = 0

    local keys = locked_keys(read(lock_file))
    local commits, distinct, commit = {}, 0, "none"
    for _, entry in ipairs(keys) do
        if not commits[entry.commit] then
            commits[entry.commit] = true
            distinct = distinct + 1
            commit = entry.commit
        end
    end
    if distinct > 1 then
        failures = failures + 1
        print(string.format("revenant-pin: %s has revenant entries on %d commits; all must name the pin", lock_file, distinct))
    end

    local wanted = requirements(read(xmake_file))
    for _, requirement in ipairs(wanted) do
        local found = false
        for _, entry in ipairs(keys) do
            if key_requirement(entry.key) == requirement then
                found = true
                break
            end
        end
        if not found then
            failures = failures + 1
            print(string.format("revenant-pin: %s requires '%s', and %s has no key for that require string; the build would read its recipe from the unlocked tip",
                xmake_file, requirement, lock_file))
        end
    end

    if failures > 0 then
        print(string.format("revenant-pin: %d problem(s)", failures))
        os.exit(1)
    end
    print(string.format("revenant-pin: %d revenant lock entries on %s; %d requirement(s) each with its own key", #keys, commit, #wanted))
    os.exit(0)
end
