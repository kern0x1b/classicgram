import("tree", {rootdir = os.scriptdir()})
import("regex", {rootdir = os.scriptdir()})

local READ = [==[(?<!@)\[\s*@"([a-z][A-Za-z0-9]*)"\s*\]]==]
local FROM_JSON = "JSONObjectWithData"
local WRITES = {
    [==[@"([a-z][A-Za-z0-9]*)"\s*:]==],
    [==[\w\s*\[\s*@"([a-z][A-Za-z0-9]*)"\s*\]\s*=]==],
    [==[forKey:\s*@"([a-z][A-Za-z0-9]*)"]==],
    [==[,\s*@"([a-z][A-Za-z0-9]*)"]==],
    [==[\(\s*\w+\s*,\s*@"([a-z][A-Za-z0-9]*)"]==],
}
local SKIP_FILES = {"TGLottieView"}
local SCHEMA_FIELD = [==[(\w+):[\w<>\.]+]==]
local DEFAULT_BASELINE = "scripts/baselines/unset-dictionary-keys.txt"
local DEFAULT_ALLOWANCE = "scripts/lint-legacy-keys.txt"

local function schema_fields(file)
    if file == nil or file == "" then
        file = tree.td_api_scheme()
    end
    if not os.isfile(file) then
        tree.die("lint-unset-dictionary-keys: the vendored schema " .. file .. " is missing")
    end
    local set = {}
    for _, field in ipairs(regex.findall(SCHEMA_FIELD, tree.read(file), "")) do
        set[field] = true
    end
    return set
end

local function splitlines(text)
    local lines = tree.split(text)
    if text:sub(-1) == "\n" then
        lines[#lines] = nil
    end
    return lines
end

local function parse_allowance(lines, file)
    local allowance = {}
    for number, line in ipairs(lines) do
        local text = line:match("^%s*(.-)%s*$")
        if text ~= "" then
            local key, condition = text:match("^(%S+)%s+(.+)$")
            if not key then
                return nil, string.format("lint-unset-dictionary-keys: %s:%d must name a key and the condition for removing it", file, number)
            end
            allowance[key] = {condition, number}
        end
    end
    return allowance
end

local function legacy_allowance(file)
    if not file or file == "" or not os.isfile(file) then
        return {}
    end
    local allowance, message = parse_allowance(splitlines(tree.read(file)), file)
    if not allowance then
        tree.die(message)
    end
    return allowance
end

local function scan(root, schema, baseline)
    local written, read, seen = {}, {}, {}
    for _, file in ipairs(tree.walk(root, tree.implementation_and_headers(), {})) do
        local name = path.filename(file)
        local text = tree.read(file)
        for _, pattern in ipairs(WRITES) do
            for _, key in ipairs(regex.findall(pattern, text, "")) do
                written[key] = true
            end
        end
        local implementation = name:sub(-2) == ".m" or name:sub(-3) == ".mm"
        if implementation and not tree.contains_any(name, SKIP_FILES) then
            local parses_json = tree.contains_text(text, FROM_JSON)
            for _, m in ipairs(regex.finditer(READ, text, "")) do
                local key = regex.group(m, 1)
                seen[key] = true
                if not (schema[key] or #key < 4 or baseline[key] or parses_json) and not read[key] then
                    read[key] = {file, tree.line_at(text, m.start)}
                end
            end
        end
    end
    return read, written, seen
end

local function sorted_keys(map)
    local keys = {}
    for key in pairs(map) do
        keys[#keys + 1] = key
    end
    table.sort(keys)
    return keys
end

local function problems(read, written, seen, allowance, allowance_path)
    local found = {}
    for _, key in ipairs(sorted_keys(read)) do
        if not written[key] and not allowance[key] then
            found[#found + 1] = {path = read[key][1], line = read[key][2],
                reason = string.format('reads @"%s", which nothing in the tree ever writes, so it is always nil', key)}
        end
    end
    for _, key in ipairs(sorted_keys(allowance)) do
        if not seen[key] then
            found[#found + 1] = {path = allowance_path, line = allowance[key][2],
                reason = string.format('allows @"%s", which no tree file reads any more: remove its line, the list only shrinks', key)}
        end
    end
    return found
end

function self_test()
    local written = {}
    local sample = '@{@"alpha" : @1}\n out[@"beta"] = @2;\n'
        .. '[d setObject:@3 forKey:@"gamma"];\n'
        .. '[[NSMutableDictionary alloc] initWithObjectsAndKeys:@4, @"delta", nil];\n'
        .. 'TGWLSetString(out, @"epsilon", raw);\n'
    for _, pattern in ipairs(WRITES) do
        for _, key in ipairs(regex.findall(pattern, sample, "")) do
            written[key] = true
        end
    end
    for _, key in ipairs({"alpha", "beta", "gamma", "delta", "epsilon"}) do
        tree.ensure(written[key], "a key written as " .. key .. " must count as written")
    end
    tree.ensure(#regex.findall(READ, 'x = row[@"zeta"];', "") == 1 and regex.findall(READ, 'x = row[@"zeta"];', "")[1] == "zeta",
        "a plain read is a read")
    tree.ensure(#regex.findall(READ, 'kinds = @[ @"eta" ];', "") == 0,
        "a one-element array literal is a value, not a key being read")
    local allowance = parse_allowance({"maxPhotoSize remove with the migration\n", "\n", "useLessDataForCalls  remove later\n"}, "list.txt")
    tree.ensure(allowance.maxPhotoSize[1] == "remove with the migration" and allowance.maxPhotoSize[2] == 1
        and allowance.useLessDataForCalls[1] == "remove later" and allowance.useLessDataForCalls[2] == 3,
        "the allowance must carry each condition and line")
    local _, message = parse_allowance({"loneKey\n"}, "list.txt")
    tree.ensure(message ~= nil and message:find("loneKey", 1, true) == nil and message:find("list.txt:1", 1, true) ~= nil,
        "an allowance line without a removal condition must be refused")
    local read = {alpha = {"a.m", 1}, beta = {"b.m", 2}, zeta = {"z.m", 3}}
    local found = problems(read, {alpha = true}, {alpha = true, beta = true, zeta = true},
        {beta = {"later", 1}, gamma = {"later", 2}}, "list.txt")
    tree.ensure(#found == 2 and found[1].path == "z.m" and found[1].line == 3 and found[2].path == "list.txt"
        and found[2].line == 2, "an unwritten unallowed read is reported, an allowed read is not, and an unread allowance is stale")
    tree.ensure(found[2].reason:find("gamma", 1, true) ~= nil, "the stale entry must name its key")
    tree.ensure(#problems({beta = {"b.m", 2}}, {}, {beta = true}, {beta = {"later", 1}}, "list.txt") == 0,
        "an allowed key that is still read is neither reported nor stale")
    print("lint-unset-dictionary-keys: self-test passed")
    return 0
end

function main(args)
    if tree.has_flag(args, "--self-test") then
        return self_test()
    end
    local positional = {}
    for _, arg in ipairs(args) do
        if arg:sub(1, 2) ~= "--" then
            positional[#positional + 1] = arg
        end
    end
    local root = positional[1] or "src"
    local schema_path = positional[2]
    local baseline_path = positional[3] or DEFAULT_BASELINE
    local allowance_path = positional[4] or DEFAULT_ALLOWANCE
    local read, written, seen = scan(root, schema_fields(schema_path), tree.baseline(baseline_path))
    local found = problems(read, written, seen, legacy_allowance(allowance_path), allowance_path)
    return tree.report("lint-unset-dictionary-keys", found,
        "every dictionary key a screen reads is written somewhere, bar the ones the baseline names and the legacy allowance names, and every allowance is still read",
        "%d key(s) read but never written, or allowed but no longer read")
end
