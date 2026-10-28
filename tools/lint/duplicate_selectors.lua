import("tree", {rootdir = os.scriptdir()})
import("regex", {rootdir = os.scriptdir()})

local METHOD_START = [==[^\s*[-+]\s*\(]==]
local IMPLEMENTATION_LINE = [==[^\s*@implementation\s+([A-Za-z0-9_]+)]==]
local END_LINE = [==[^\s*@end\b]==]

local function squeeze(text)
    return (text:gsub("%s+", " "):match("^%s*(.-)%s*$"))
end

local function signatures(text)
    local lines = tree.split(text)
    local out = {}
    local current = nil
    local i = 1
    while i <= #lines do
        local impl = regex.match(IMPLEMENTATION_LINE, lines[i], "")
        if impl then
            current = regex.group(impl, 1)
        elseif regex.match(END_LINE, lines[i], "") then
            current = nil
        elseif current and regex.match(METHOD_START, lines[i], "") then
            local j = i
            while not tree.contains_text(lines[j], "{") and not tree.contains_text(lines[j], ";") and j + 1 <= #lines do
                j = j + 1
            end
            if tree.contains_text(lines[j], "{") then
                local parts = {}
                for k = i, j do
                    parts[#parts + 1] = lines[k]:match("^[^{]*")
                end
                out[#out + 1] = {current, squeeze(table.concat(parts, " ")), i}
            end
            i = j
        end
        i = i + 1
    end
    return out
end

local function find_duplicates()
    local seen, order = {}, {}
    for _, file in ipairs(tree.walk(tree.src(), nil, {})) do
        for _, entry in ipairs(signatures(tree.read(file))) do
            local key = entry[1] .. "\0" .. entry[2]
            if not seen[key] then
                seen[key] = {class = entry[1], sig = entry[2], hits = {}}
                order[#order + 1] = key
            end
            table.insert(seen[key].hits, {tree.relative(file), entry[3]})
        end
    end
    table.sort(order, function(a, b)
        return seen[a].class < seen[b].class or (seen[a].class == seen[b].class and seen[a].sig < seen[b].sig)
    end)
    local duplicates = {}
    for _, key in ipairs(order) do
        if #seen[key].hits > 1 then
            duplicates[#duplicates + 1] = seen[key]
        end
    end
    return duplicates
end

function self_test()
    local body = "@implementation TGProbe\n- (void)twice {\n}\n- (void)twice {\n}\n- (void)once {\n}\n@end\n"
    local clean = "@implementation TGProbe\n- (void)once {\n}\n@end\n"
    local found = signatures(body)
    local count = 0
    for _, entry in ipairs(found) do
        if entry[2] == "- (void)twice" then
            count = count + 1
        end
    end
    tree.ensure(count == 2, "a selector defined twice in one file must be seen twice, even when the file is not named after the class")
    found = signatures(clean)
    tree.ensure(#found == 1, "a class that defines each selector once has no duplicate")
    tree.ensure(found[1][1] == "TGProbe", "the class is taken from @implementation, not the file name")
    print("lint-duplicate-selectors: self-test passed")
    return 0
end

function main(args)
    if tree.has_flag(args, "--self-test") then
        return self_test()
    end
    local baseline_file = path.join(tree.root(), "scripts", "baselines", "duplicate-selectors.txt")
    for index, arg in ipairs(args) do
        if arg == "--baseline" then
            baseline_file = args[index + 1]
        end
    end
    local baseline = tree.baseline(baseline_file)
    local duplicates = find_duplicates()
    local new_found = false
    for _, duplicate in ipairs(duplicates) do
        local entry = duplicate.class .. " | " .. duplicate.sig
        local marker = baseline[entry] and "" or " [NEW]"
        if marker ~= "" then
            new_found = true
        end
        print(entry .. marker)
        for _, hit in ipairs(duplicate.hits) do
            print(string.format("  %s:%d", hit[1], hit[2]))
        end
    end
    if #duplicates == 0 then
        print("lint-duplicate-selectors: no class defines the same selector twice, wherever the parts of that class live")
        return 0
    end
    if new_found then
        print("commit refused: a class implements the same selector twice; only one @implementation of a selector runs at runtime for a given class, so this always shadows the other (see the [NEW] lines above); a baseline entry may be added only for a deliberate case, such as an intentional +load-time swizzle")
        return 1
    end
    return 0
end
