local tree = import("tree", {rootdir = os.scriptdir()})
local regex = import("regex", {rootdir = os.scriptdir()})
local catalog = import("spec", {rootdir = path.join(os.scriptdir(), "..", "notifications")})
local generate = import("generate", {rootdir = path.join(os.scriptdir(), "..", "notifications")})

local BASELINE = "scripts/baselines/notification-catalog.txt"
local POST = [==[postNotificationName:\s*([^\s\]]+)]==]
local OBSERVE = [==[addObserverForName:\s*([^\s\]]+)]==]
local READ = [==[userInfo\s*\[|userInfo\)?\s*objectForKey:]==]

local function names_of(entries)
    local set = {}
    for _, entry in ipairs(entries) do set[entry.name] = true end
    return set
end

local function add_names(result, pattern, verb, text, file, names)
    for _, m in ipairs(regex.finditer(pattern, text, "")) do
        local name = regex.group(m, 1)
        local found = {path = file, line = regex.line_at(text, m.start)}
        if not name:match("^%u[%w_]*$") then
            found.reason = verb .. " a notification by a name that is not a constant"
            table.insert(result.raw, found)
        elseif names[name] then
            found.reason = verb .. " " .. name .. " directly; use its generated API"
            table.insert(result.raw, found)
        else
            found.reason = verb .. " " .. name .. ", which is not in tools/notifications/spec.lua"
            table.insert(result.undeclared, found)
        end
    end
end

local function scan(file, text, names)
    local result = {raw = {}, userinfo = {}, undeclared = {}}
    add_names(result, POST, "posts", text, file, names)
    add_names(result, OBSERVE, "observes", text, file, names)
    for _, m in ipairs(regex.finditer(READ, text, "")) do
        table.insert(result.userinfo, {path = file, line = regex.line_at(text, m.start),
            reason = "reads userInfo by key; read it through the generated payload"})
    end
    return result
end

local function read_baseline(file)
    local counts = {}
    if not file or not os.isfile(file) then return counts end
    for _, line in ipairs(tree.split(tree.read(file))) do
        local rel, raw, userinfo = line:match("^(%S+)%s+(%d+)%s+(%d+)$")
        if rel then counts[rel] = {raw = tonumber(raw), userinfo = tonumber(userinfo)} end
    end
    return counts
end

local function collect(names)
    local files, counts, undeclared, hits = {}, {}, {}, {}
    for _, file in ipairs(tree.walk(tree.src(), {".m", ".mm", ".h"})) do
        local rel = tree.relative(file)
        local result = scan(rel, tree.read(file), names)
        counts[rel] = {raw = #result.raw, userinfo = #result.userinfo}
        hits[rel] = {raw = result.raw, userinfo = result.userinfo}
        table.join2(undeclared, result.undeclared)
        files[#files + 1] = rel
    end
    return files, counts, undeclared, hits
end

local function ratchet(files, counts, base, hits, found)
    local seen = {}
    for _, rel in ipairs(files) do seen[rel] = true end
    for rel in pairs(base) do
        if not seen[rel] then table.insert(found, {path = rel, line = 1, reason = "baseline names a file that is gone; remove the line"}) end
    end
    for _, rel in ipairs(tree.sorted(seen)) do
        local now = counts[rel] or {raw = 0, userinfo = 0}
        local was = base[rel] or {raw = 0, userinfo = 0}
        for _, column in ipairs({"raw", "userinfo"}) do
            if now[column] > was[column] then
                for _, hit in ipairs(hits[rel][column]) do table.insert(found, hit) end
            elseif now[column] < was[column] then
                table.insert(found, {path = rel, line = 1,
                    reason = column .. " count fell to " .. now[column] .. " from " .. was[column] .. "; lower the baseline with --counts"})
            end
        end
    end
end

function self_test()
    local names = names_of({{name = "TGFooDidChangeNotification"}})
    local text = table.concat({
        "[[NSNotificationCenter defaultCenter] postNotificationName:TGFooDidChangeNotification object:self];",
        "[[NSNotificationCenter defaultCenter] postNotificationName:TGBarNotification object:nil];",
        "[c postNotificationName:name object:nil];",
        "x = note.userInfo[@\"chatId\"];",
        "y = [note.userInfo objectForKey:@\"x\"];",
        "p.userInfo = @{@\"a\": b};",
        "[[NSNotificationCenter defaultCenter] postNotificationName:TGFooDidChangeNotification userInfo:@{@\"a\": b}];",
    }, "\n")
    local result = scan("src/X.m", text, names)
    tree.ensure(#result.raw == 3, "a declared name, a dynamic name and a declared name in a payload post are raw calls")
    tree.ensure(#result.undeclared == 1 and result.undeclared[1].reason:find("TGBarNotification", 1, true),
        "a post of a name that is not in the spec is undeclared")
    tree.ensure(#result.userinfo == 2, "a subscript and objectForKey read are counted, a userInfo write is not")
    tree.ensure(#read_baseline(nil) == 0, "a missing baseline is empty")
    print("lint-notification-catalog: self-test passed")
end

function main(args)
    local outputs, problems = generate.build(tree.root())
    if #problems > 0 then
        for _, problem in ipairs(problems) do print("tools/notifications/spec.lua: " .. problem) end
        print(string.format("notification-catalog: %d spec problem(s)", #problems))
        return 1
    end
    local names = names_of(catalog.entries())
    local files, counts, undeclared, hits = collect(names)
    if table.contains(args, "--counts") then
        for _, rel in ipairs(files) do
            local count = counts[rel]
            if count.raw > 0 or count.userinfo > 0 then
                print(string.format("%s %d %d", rel, count.raw, count.userinfo))
            end
        end
        return 0
    end
    local found = {}
    for _, entry in ipairs(undeclared) do table.insert(found, entry) end
    ratchet(files, counts, read_baseline(path.join(tree.root(), BASELINE)), hits, found)
    local total = {raw = 0, userinfo = 0}
    for _, count in pairs(counts) do
        total.raw = total.raw + count.raw
        total.userinfo = total.userinfo + count.userinfo
    end
    return tree.report("notification-catalog", found,
        string.format("%d catalog names; %d raw calls and %d userInfo reads, all within the baseline",
            #tree.sorted(names), total.raw, total.userinfo),
        "%d problem(s)")
end
