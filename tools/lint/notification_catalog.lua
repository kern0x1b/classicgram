local json = import("core.base.json")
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
    for _, entry in ipairs(entries) do set[entry.name] = entry end
    return set
end

local function sdk_symbols()
    local commands = json.decode(io.readfile(path.join(tree.root(), "build", "compile-commands.json")))
    local sysroot
    for _, command in ipairs(commands) do
        local args = command.arguments or {}
        for i, arg in ipairs(args) do
            if arg == "-isysroot" then sysroot = args[i + 1] end
        end
        if sysroot then break end
    end
    if not sysroot then
        raise("%s", "notification-catalog: build/compile-commands.json names no -isysroot; build first")
    end
    local symbols = {}
    for _, file in ipairs(os.files(path.join(sysroot, "System", "Library", "Frameworks", "*.framework", "*.tbd"))) do
        for symbol in io.readfile(file):gmatch("[%s'\"%-]_([%w_]+)") do
            symbols[symbol] = true
        end
    end
    return symbols
end

local function add_names(result, pattern, verb, text, file, names, sdk)
    for _, m in ipairs(regex.finditer(pattern, text, "")) do
        local name = regex.group(m, 1)
        local found = {path = file, line = regex.line_at(text, m.start)}
        local entry = names[name]
        if not name:match("^%u[%w_]*$") then
            found.reason = verb .. " a notification by a name that is not a constant"
            table.insert(result.raw, found)
        elseif (entry and entry.owner) or (sdk[name] and (verb == "posts" or not entry)) then
        elseif entry then
            found.reason = verb .. " " .. name .. " directly; use its generated API"
            table.insert(result.raw, found)
        else
            found.reason = verb .. " " .. name .. ", which is not in tools/notifications/spec.lua"
            table.insert(result.undeclared, found)
        end
    end
end

local function scan(file, text, names, sdk)
    local result = {raw = {}, userinfo = {}, undeclared = {}}
    add_names(result, POST, "posts", text, file, names, sdk)
    add_names(result, OBSERVE, "observes", text, file, names, sdk)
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

local function collect(names, sdk)
    local files, counts, undeclared, hits = {}, {}, {}, {}
    for _, file in ipairs(tree.walk(tree.src(), {".m", ".mm", ".h"})) do
        local rel = tree.relative(file)
        local result = scan(rel, tree.read(file), names, sdk)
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

local OBSERVE_CALL = "%[%s*(TG%w+)%s+(observe%w*):"
local POST_CALL = "%[%s*(TG%w+)%s+postObject:"
local METHOD = "[-+]%s*%(%s*void%s*%)%s*([%w_]+)%s*:%s*%(%s*(%w+)%s*%*?%s*%)%s*(%w+)"
local SCOPE_NAMES = {scope = true, stickerType = true}

local ALLOWED = {
    ["src/Screens/ChatList/TGChatListViewController+Observers.m|TGChatUnreadMentionsDidChange|chatId"] = "the badge reloads for every chat",
    ["src/Screens/ChatList/TGChatListViewController+Observers.m|TGChatUnreadReactionsDidChange|chatId"] = "the badge reloads for every chat",
    ["src/Screens/Settings/TGBlockedUsersViewController.m|TGUserBlockedStateDidChange|peerId"] = "the blocked list reloads for any change",
    ["src/Screens/Search/TGSearchViewController+ScopeBar.m|TGSavedMessagesTagsDidChange|topicId"] = "the saved tags reload for any change",
    ["src/Screens/Chat/TGTopicsViewController.m|TGForumTopicDidChange|topicId"] = "the topic list filters on the chat only",
    ["src/Views/TGMusicPlayerBar.m|TGAudioMetadataChanged|fileId"] = "the bar syncs for any track's metadata",
    ["src/Screens/Media/TGMusicPlayerViewController.m|TGAudioMetadataChanged|fileId"] = "the player syncs for any track's metadata",
}

local function line_of(text, pos)
    local line = 1
    for _ in text:sub(1, pos):gmatch("\n") do line = line + 1 end
    return line
end

local function skip_space(text, i)
    while i <= #text and text:sub(i, i):match("%s") do i = i + 1 end
    return i
end

local function match_close(text, i, open, close)
    local depth = 0
    for j = i, #text do
        local c = text:sub(j, j)
        if c == open then
            depth = depth + 1
        elseif c == close then
            depth = depth - 1
            if depth == 0 then return j end
        end
    end
    return #text
end

local function block_at(text, from)
    local caret = text:find("^", from, true)
    local semi = text:find(";", from, true)
    if not caret or (semi and semi < caret) then return nil end
    local block = {params = false}
    local i = skip_space(text, caret + 1)
    if text:sub(i, i) == "(" then
        local close = text:find(")", i, true)
        if not close then return nil end
        block.params = true
        block.class, block.name = text:sub(i + 1, close - 1):match("^%s*(%w+)%s*%*%s*(%w+)%s*$")
        i = skip_space(text, close + 1)
    end
    if text:sub(i, i) ~= "{" then return nil end
    block.body = text:sub(i + 1, match_close(text, i, "{", "}") - 1)
    return block
end

local function is_scope(field)
    return field.name:match("Id$") ~= nil or SCOPE_NAMES[field.name] == true
end

local function payload_classes(entries)
    local by_class = {}
    for _, entry in ipairs(entries) do
        if entry.fields and #entry.fields > 0 then
            local class = entry.class or (entry.name:gsub("Notification$", ""))
            by_class[class] = entry
        end
    end
    return by_class
end

local function method_index(texts)
    local methods = {}
    for _, text in ipairs(texts) do
        local init = 1
        while true do
            local s, e, sel, class, name = text:find(METHOD, init)
            if not s then break end
            local open = text:find("{", e, true)
            local semi = text:find(";", e, true)
            if open and (not semi or open < semi) then
                methods[sel] = methods[sel] or {}
                table.insert(methods[sel], {class = class, name = name,
                    body = text:sub(open + 1, match_close(text, open, "{", "}") - 1)})
            end
            init = e + 1
        end
    end
    return methods
end

local function forwards_untyped(body, name, methods)
    for sel in body:gmatch("([%w_]+):%s*" .. name .. "%f[^%w_]") do
        for _, method in ipairs(methods[sel] or {}) do
            if method.class == "id" then return sel end
        end
    end
    return nil
end

local function reads_field(body, name, field)
    return body:find(name .. "%." .. field .. "%f[^%w_]") ~= nil
end

local function filters_on(body, name, field, methods)
    if reads_field(body, name, field) then return true end
    for sel in body:gmatch("([%w_]+):%s*" .. name .. "%f[^%w_]") do
        for _, method in ipairs(methods[sel] or {}) do
            if reads_field(method.body, method.name, field) then return true end
        end
    end
    return false
end

local function payload_violations(entries, texts)
    local by_class = payload_classes(entries)
    local found, used = {}, {}
    local bodies = {}
    for _, file in ipairs(texts) do bodies[#bodies + 1] = file.text end
    local methods = method_index(bodies)
    local function report(path, text, pos, reason)
        table.insert(found, {path = path, line = line_of(text, pos), reason = reason})
    end
    for _, file in ipairs(texts) do
        local text = file.text
        local init = 1
        while true do
            local s, e, class, selector = text:find(OBSERVE_CALL, init)
            if not s then break end
            init = e + 1
            local entry = by_class[class]
            if entry then
                local block = block_at(text, e)
                if not block then
                    report(file.path, text, s, selector .. ":" .. class .. " is not observed with a literal block")
                elseif not block.params or block.class ~= class .. "Payload" or not block.name then
                    report(file.path, text, s, class .. " observer must take (" .. class .. "Payload *payload)")
                else
                    local untyped = forwards_untyped(block.body, block.name, methods)
                    if untyped then
                        report(file.path, text, s, class .. " observer forwards its payload to " .. untyped .. ", which takes an untyped (id) payload")
                    end
                    for _, field in ipairs(entry.fields) do
                        local key = file.path .. "|" .. class .. "|" .. field.name
                        if is_scope(field) and not filters_on(block.body, block.name, field.name, methods) then
                            if ALLOWED[key] then
                                used[key] = true
                            else
                                report(file.path, text, s, class .. " observer never reads payload." .. field.name .. "; filter on it or add an allowance with a reason")
                            end
                        end
                    end
                end
            end
        end
        init = 1
        while true do
            local s, e, class = text:find(POST_CALL, init)
            if not s then break end
            init = e + 1
            local entry = by_class[class]
            if entry then
                local close = match_close(text, s, "[", "]")
                local call = text:sub(s, close)
                for _, field in ipairs(entry.fields) do
                    if not field.optional and not call:find("%f[%w]" .. field.name .. ":") then
                        report(file.path, text, s, class .. " post omits required field " .. field.name)
                    end
                end
            end
        end
    end
    return found, used
end

local function payload_rules(entries, files)
    local texts = {}
    for _, file in ipairs(files) do texts[#texts + 1] = {path = tree.relative(file), text = tree.read(file)} end
    local found, used = payload_violations(entries, texts)
    for key in pairs(ALLOWED) do
        if not used[key] then
            table.insert(found, {path = key:match("^(.-)|"), line = 1,
                reason = "allowance " .. key .. " is not needed by any observer; remove it"})
        end
    end
    return found
end

function self_test()
    local names = names_of({{name = "TGFooDidChangeNotification"}, {name = "TGRowDidChangeNotification", owner = "the runtime"}})
    local sdk = {UIApplicationDidReceiveMemoryWarningNotification = true}
    local text = table.concat({
        "[[NSNotificationCenter defaultCenter] postNotificationName:TGFooDidChangeNotification object:self];",
        "[[NSNotificationCenter defaultCenter] postNotificationName:TGBarNotification object:nil];",
        "[c postNotificationName:name object:nil];",
        "x = note.userInfo[@\"chatId\"];",
        "y = [note.userInfo objectForKey:@\"x\"];",
        "p.userInfo = @{@\"a\": b};",
        "[[NSNotificationCenter defaultCenter] postNotificationName:TGFooDidChangeNotification userInfo:@{@\"a\": b}];",
        "[[NSNotificationCenter defaultCenter] postNotificationName:UIApplicationDidReceiveMemoryWarningNotification object:nil];",
        "[[NSNotificationCenter defaultCenter] postNotificationName:TGRowDidChangeNotification object:nil];",
    }, "\n")
    local result = scan("src/X.m", text, names, sdk)
    tree.ensure(#result.raw == 3, "a declared name, a dynamic name and a declared name in a payload post are raw calls")
    tree.ensure(#result.undeclared == 1 and result.undeclared[1].reason:find("TGBarNotification", 1, true),
        "a post of a name that is not in the spec is undeclared")
    tree.ensure(#result.userinfo == 2, "a subscript and objectForKey read are counted, a userInfo write is not")
    tree.ensure(#read_baseline(nil) == 0, "a missing baseline is empty")
    local payload_entries = {
        {name = "TGFooDidChangeNotification", fields = {{name = "chatId", type = "int64"}, {name = "note", type = "int64"}}},
    }
    local function problems_of(text)
        return payload_violations(payload_entries, {{path = "src/X.m", text = text}})
    end
    local good = problems_of(table.concat({
        "[TGFooDidChange observe:^(TGFooDidChangePayload *payload) { [self handle:payload]; }];",
        "- (void)handle:(TGFooDidChangePayload *)payload {",
        "	if (payload.chatId != self.chatId) return;",
        "}",
        "[TGFooDidChange postObject:nil chatId:chatId note:note];",
    }, "\n"))
    tree.ensure(#good == 0, "a typed observer that filters on its scope field and a complete post pass")
    local no_param = problems_of("[TGFooDidChange observe:^{ [self reload]; }];")
    tree.ensure(#no_param == 1 and no_param[1].reason:find("must take", 1, true),
        "an observer block that takes no payload is a violation")
    local unused = problems_of("[TGFooDidChange observe:^(TGFooDidChangePayload *payload) { [self reload]; }];")
    tree.ensure(#unused == 1 and unused[1].reason:find("never reads payload.chatId", 1, true),
        "an observer that never reads its scope field is a violation")
    local wrong_class = problems_of("[TGFooDidChange observe:^(TGBarDidChangePayload *payload) { [self handle:payload]; }];")
    tree.ensure(#wrong_class >= 1 and wrong_class[1].reason:find("must take", 1, true),
        "an observer block typed with another payload class is a violation")
    local untyped = problems_of(table.concat({
        "[TGFooDidChange observe:^(TGFooDidChangePayload *payload) { [self handle:payload]; }];",
        "- (void)handle:(id)payload {",
        "}",
    }, "\n"))
    local untyped_reported = false
    for _, problem in ipairs(untyped) do
        if problem.reason:find("untyped (id) payload", 1, true) then untyped_reported = true end
    end
    tree.ensure(untyped_reported, "forwarding a payload to an untyped (id) handler is a violation")
    local missing = problems_of("[TGFooDidChange postObject:nil chatId:chatId];")
    tree.ensure(#missing == 1 and missing[1].reason:find("note", 1, true),
        "a post that omits a required field is a violation")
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
    local files, counts, undeclared, hits = collect(names, sdk_symbols())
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
    table.join2(found, payload_rules(catalog.entries(), tree.walk(tree.src(), {".m", ".mm", ".h"})))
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
