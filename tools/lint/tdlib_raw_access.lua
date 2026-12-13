import("tree", {rootdir = os.scriptdir()})
import("regex", {rootdir = os.scriptdir()})

-- Every TDLib object in the app is a generated TD class. A raw "@type" key, read or written or
-- spelled in a dictionary literal, is a request or a read that bypasses the typed layer, so it
-- may only appear in the runtime that the generated classes are built on (src/Wire/TD). Outside
-- it the count per file may only go down: scripts/baselines/tdlib-raw-access.txt holds today's
-- counts, and a file with more raw keys than its baseline, or fewer (the baseline is stale), fails.

local RAW_KEY = [==[@"@type"]==]
local BASELINE = path.join("scripts", "baselines", "tdlib-raw-access.txt")
local RUNTIME = {"Wire/TD/"}

local function is_runtime(relative)
    for _, prefix in ipairs(RUNTIME) do
        if relative:sub(1, #prefix) == prefix or relative:find("/" .. prefix, 1, true) then return true end
    end
    return false
end

-- Lines carrying a raw key, one entry per occurrence, so the report can point at each.
local function raw_sites(text)
    local sites = {}
    for _, m in ipairs(regex.finditer(RAW_KEY, text, "")) do
        sites[#sites + 1] = tree.line_at(text, m.start)
    end
    return sites
end

local function read_baseline(file)
    local counts = {}
    if not os.isfile(file) then return counts end
    for _, line in ipairs(tree.split(tree.read(file))) do
        local entry = line:match("^[^#]*"):match("^%s*(.-)%s*$")
        if entry ~= "" then
            local name, count = entry:match("^(%S+)%s+(%d+)$")
            if not name then error("tdlib-raw-access: malformed baseline line: " .. line) end
            counts[name] = tonumber(count)
        end
    end
    return counts
end

-- Returns the files whose raw-key count differs from the baseline, with the sites to show.
local function compare(counts, baseline)
    local grew, shrank = {}, {}
    local names = {}
    for name in pairs(counts) do names[name] = true end
    for name in pairs(baseline) do names[name] = true end
    for _, name in ipairs(tree.sorted(names)) do
        local have, allowed = counts[name] and #counts[name].sites or 0, baseline[name] or 0
        if have > allowed then
            grew[#grew + 1] = {path = name, line = counts[name].sites[allowed + 1] or 1,
                reason = string.format("%d raw \"@type\" key(s) outside the generated layer, baseline allows %d; use the generated TD class",
                    have, allowed)}
        elseif have < allowed then
            shrank[#shrank + 1] = string.format("%s: %d raw key(s) now, baseline still says %d; lower the baseline", name, have, allowed)
        end
    end
    return grew, shrank
end

local function counts_in(files)
    local counts = {}
    for _, file in ipairs(files) do
        local relative = tree.relative(file)
        if not is_runtime(relative) then
            local sites = raw_sites(tree.read(file))
            if #sites > 0 then counts[relative] = {sites = sites} end
        end
    end
    return counts
end

function self_test()
    local sites = raw_sites('NSString *t = obj[@"@type"];\n// ok\n[req setObject:x forKey:@"@type"];\n')
    tree.ensure(#sites == 2, "every raw key occurrence is counted")
    tree.ensure(sites[1] == 1 and sites[2] == 3, "each occurrence reports its line")
    tree.ensure(#raw_sites('TDMessageContent *c = [[TDMessagePhoto alloc] init];\n') == 0, "generated class use is not raw")
    tree.ensure(is_runtime("Wire/TD/TDObject.m"), "the runtime directory is exempt")
    tree.ensure(not is_runtime("TDLibClient/TGClient.m"), "the dispatch is not exempt")
    local grew = compare({["TDLibClient/TGClient.m"] = {sites = {4, 9}}}, {["TDLibClient/TGClient.m"] = 1})
    tree.ensure(#grew == 1 and grew[1].line == 9, "a file over its baseline is reported at its first extra site")
    local _, shrank = compare({["TDLibClient/TGClient.m"] = {sites = {4}}}, {["TDLibClient/TGClient.m"] = 2})
    tree.ensure(#shrank == 1, "a stale baseline is reported")
    local ok_grew, ok_shrank = compare({["TDLibClient/TGClient.m"] = {sites = {4}}}, {["TDLibClient/TGClient.m"] = 1})
    tree.ensure(#ok_grew == 0 and #ok_shrank == 0, "an exact baseline passes")
end

function main(args)
    local root = tree.root_argument(args, tree.src())
    local files = tree.walk(root, {".m", ".mm", ".h"})
    local counts = counts_in(files)
    local baseline = read_baseline(path.join(tree.root(), BASELINE))
    local grew, shrank = compare(counts, baseline)
    for _, line in ipairs(shrank) do print("lint-tdlib-raw-access: " .. line) end
    local total = 0
    for _, entry in pairs(counts) do total = total + #entry.sites end
    if #grew == 0 and #shrank == 0 then
        print(string.format("tdlib-raw-access: %d raw \"@type\" key(s) outside the generated layer, all in the baseline", total))
        return 0
    end
    for _, entry in ipairs(grew) do print(string.format("%s:%d %s", entry.path, entry.line, entry.reason)) end
    print(string.format("tdlib-raw-access: %d file(s) above the baseline, %d stale baseline entr(ies)", #grew, #shrank))
    return 1
end
