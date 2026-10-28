import("tree", {rootdir = os.scriptdir()})
import("regex", {rootdir = os.scriptdir()})

local POSITIONS = {
    [==[@"@type"\s*:\s*@"([A-Za-z]\w*)"]==],
    [==[\[@"@type"\]\s*=\s*@"([A-Za-z]\w*)"]==],
    [==[\[@"@type"\]\s+isEqualToString:@"([A-Za-z]\w*)"]==],
    [==[TGTDLibTypeOf\([^()]*(?:\([^()]*\))?[^()]*\)\s+isEqualToString:@"([A-Za-z]\w*)"]==],
}

local function declared_types(text)
    local names = {}
    for _, line in ipairs(tree.split(text)) do
        if tree.contains_text(line, "=") and line:sub(1, 2) ~= "//" then
            local m = regex.match("^([a-zA-Z]\\w*)\\s", line, "")
            if m then
                names[regex.group(m, 1)] = true
            end
        end
    end
    return names
end

local function offenders_in(file, text, types)
    local found = {}
    for _, pattern in ipairs(POSITIONS) do
        for _, m in ipairs(regex.finditer(pattern, text, "")) do
            local name = regex.group(m, 1)
            if not types[name] then
                found[#found + 1] = {path = file, line = tree.line_at(text, m.start),
                    reason = string.format('"%s" is not a type in td_api.tl, so this branch can never run', name)}
            end
        end
    end
    return found
end

function self_test()
    local types = declared_types("messagePhoto photo:photo = MessageContent;\nupdateNewMessage message:message = Update;\n")
    local file = "src/Wire/Flatten/TGFlattenMessage.m"
    tree.ensure(#offenders_in(file, '\tif ([content[@"@type"] isEqualToString:@"messagePhoto"])\n', types) == 0,
        "a real type passes")
    tree.ensure(#offenders_in(file, '\tif ([content[@"@type"] isEqualToString:@"messagePhotos"])\n', types) > 0,
        "a misspelled type must be reported")
    tree.ensure(#offenders_in(file, '\trequest[@"@type"] = @"getChatHistoryy";\n', types) > 0,
        "so must one written into a request")
    tree.ensure(#offenders_in(file, '\tif ([kind isEqualToString:@"photo"])\n', types) == 0,
        "a kind of our own is not a TDLib type")
    print("lint-tdlib-type-names: self-test passed")
    return 0
end

function main(args)
    if tree.has_flag(args, "--self-test") then
        return self_test()
    end
    local types = declared_types(tree.read(tree.td_api_scheme()))
    local found = {}
    local checked = 0
    for _, file in ipairs(tree.walk(tree.root_argument(args, tree.src()))) do
        local body = tree.read(file)
        for _, pattern in ipairs(POSITIONS) do
            checked = checked + #regex.findall(pattern, body, "")
        end
        table.join2(found, offenders_in(file, body, types))
    end
    return tree.report("lint-tdlib-type-names", found,
        string.format("all %d TDLib type names in the tree are real", checked),
        "%d name(s) td_api.tl does not declare")
end
