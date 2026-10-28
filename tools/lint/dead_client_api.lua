import("tree", {rootdir = os.scriptdir()})
import("regex", {rootdir = os.scriptdir()})

local CLIENT = path.join(tree.src(), "TDLibClient")
local DECLARATION = [==[^[-+]\s*\([^)]*\)\s*(\w+):]==]
local SEND = [==[\b([A-Za-z_]\w*):]==]

local function baseline_path()
    return path.join(tree.root(), "scripts", "baselines", "dead-client-api.txt")
end

local function client_headers()
    local headers = {}
    for _, file in ipairs(tree.walk(CLIENT, {".h"}, {})) do
        if path.filename(file):sub(1, 9) == "TGClient+" then
            headers[#headers + 1] = file
        end
    end
    return headers
end

local function declarations()
    local found, order = {}, {}
    for _, file in ipairs(client_headers()) do
        local text = tree.read(file)
        for _, m in ipairs(regex.finditer(DECLARATION, text, "m")) do
            local name = regex.group(m, 1)
            if not found[name] then
                found[name] = {tree.relative(file), tree.line_at(text, m.start)}
            end
        end
    end
    return found
end

local function counts()
    local sends, defs = {}, {}
    for _, file in ipairs(tree.walk(tree.src())) do
        local text = tree.read(file)
        for _, m in ipairs(regex.finditer(SEND, text, "")) do
            local name = regex.group(m, 1)
            sends[name] = (sends[name] or 0) + 1
        end
        for _, m in ipairs(regex.finditer(DECLARATION, text, "m")) do
            local name = regex.group(m, 1)
            defs[name] = (defs[name] or 0) + 1
        end
    end
    return sends, defs
end

local function dead_families()
    local sends, defs = counts()
    local names = {}
    for name in pairs(declarations()) do
        names[#names + 1] = name
    end
    table.sort(names)
    local out = {}
    local declared = declarations()
    for _, name in ipairs(names) do
        if (sends[name] or 0) - (defs[name] or 0) <= 0 then
            out[#out + 1] = {name, declared[name][1], declared[name][2]}
        end
    end
    return out
end

function main(args)
    if tree.has_flag(args, "--write-baseline") then
        local names = {}
        for _, row in ipairs(dead_families()) do
            names[#names + 1] = row[1]
        end
        local handle = io.open(baseline_path(), "wb")
        handle:write(table.concat(names, "\n") .. "\n")
        handle:close()
        print(string.format("lint-dead-client-api: wrote %d name(s) to the baseline", #names))
        return 0
    end
    local known = tree.baseline(baseline_path())
    local dead = dead_families()
    local fresh = {}
    for _, row in ipairs(dead) do
        if not known[row[1]] then
            fresh[#fresh + 1] = row
        end
    end
    for _, row in ipairs(fresh) do
        print(string.format("[NEW] %s:%d %s is declared on TGClient and nothing ever sends it", row[2], row[3], row[1]))
    end
    if #fresh > 0 then
        print(string.format("lint-dead-client-api: %d new method(s) nothing calls; delete them rather than adding them to the baseline", #fresh))
        return 1
    end
    print(string.format("lint-dead-client-api: no new dead client API (%d known, none added)", #dead))
    return 0
end
