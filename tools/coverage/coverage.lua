import("tools.tdlib.model", {rootdir = os.projectdir()})
import("tools.tdlib.schema", {rootdir = os.projectdir()})

local SCHEMA = "tdlib/td_api.tl"
local PIN = "tdlib/PIN"
local ROUTER = "TGUpdateRoute.m"
local ROUTER_IGNORED = "TGUpdateGroupIgnored"
local ALLOWLIST = "tools/coverage/allowlist.txt"
local REPORT = "build/coverage/COVERAGE.md"
local SOURCES = {"src/**.m", "src/**.mm", "src/**.h", "services/**.lua"}

local AREAS = {
    {"stories", {"story", "stories"}},
    {"sponsored", {"sponsored", "advertisement", "advertisements"}},
    {"premium", {"premium", "boost", "boosts", "subscription", "subscriptions"}},
    {"payments", {"payment", "payments", "invoice", "invoices", "star", "stars", "gift", "gifts", "gram", "grams", "revenue", "checkout", "shipping", "credit", "credits", "paid"}},
    {"calls", {"call", "calls"}},
    {"settings", {"setting", "settings", "privacy", "notification", "notifications", "option", "options", "language", "languages", "localization", "theme", "themes", "background", "backgrounds", "appearance", "autosave"}},
    {"account", {"account", "authentication", "authorization", "login", "log", "logout", "password", "passkey", "passkeys", "session", "sessions", "qr", "email", "recovery", "tdlib", "phone", "country", "countries", "passport", "state", "destroy", "database", "encryption", "application", "verification"}},
    {"business", {"business", "quick", "shortcut", "shortcuts"}},
    {"messages", {"message", "messages", "reaction", "reactions", "reply", "replies", "text", "texts", "translate", "translation", "history", "entity", "entities", "markdown", "quote", "location", "locations", "poll", "polls", "checklist", "checklists", "draft", "drafts", "composition", "effect", "effects"}},
    {"pages", {"page", "pages", "instant"}},
    {"bots", {"bot", "bots", "inline", "callback", "game", "games", "web", "app", "menu", "attachment", "attachments", "keyboard", "button"}},
    {"users", {"user", "users", "me", "contact", "contacts", "profile", "username", "usernames", "birthday", "status", "bio", "nearby"}},
    {"groups", {"group", "groups", "supergroup", "supergroups", "basic", "channel", "channels", "community", "communities", "secret", "member", "members", "admin", "admins"}},
    {"chats", {"chat", "chats", "folder", "folders", "topic", "topics", "forum", "list", "lists", "pinned", "pin", "pins", "recent", "recently", "open", "invite", "link", "links", "join", "archive", "archived", "mute", "dialog", "unread"}},
    {"files", {"file", "files", "document", "documents", "download", "downloads", "upload", "uploads", "storage", "photo", "photos", "media", "video", "videos", "voice", "audio", "thumbnail"}},
    {"stickers", {"sticker", "stickers", "emoji", "emojis", "animation", "animations", "gif", "gifs", "emoticon", "emoticons"}},
    {"network", {"network", "traffic", "statistics", "statistic", "proxy", "proxies", "diagnostics"}},
}

local CONTENT = {
    {title = "Message content types", abstract = "MessageContent"},
    {title = "Text entity types", abstract = "TextEntityType"},
    {title = "Page blocks", abstract = "PageBlock"},
    {title = "Chat actions", abstract = "ChatAction"},
}

local ADOPT_REASON = {
    sponsored = "deliberately never implemented: no advertising, see AGENTS.md",
}

local function words(name)
    local found = {}
    for word in name:gsub("%u", " %0"):lower():gmatch("%a+") do
        table.insert(found, word)
    end
    return found
end

local function area_of(name)
    local found = words(name)
    for _, rule in ipairs(AREAS) do
        for _, keyword in ipairs(rule[2]) do
            if table.contains(found, keyword) then
                return rule[1]
            end
        end
    end
    return "other"
end

local function sender_bases(token, into)
    if not token:match("^td%u") then
        return
    end
    for _, marker in ipairs({"With"}) do
        local from = 1
        while true do
            local at = token:find(marker, from, true)
            if not at then
                break
            end
            into["TD" .. (token:sub(3, at - 1):gsub("Ok$", ""))] = true
            from = at + 1
        end
    end
end

local function routing(text, routed, ignored)
    local pending = {}
    for line in text:gmatch("[^\n]+") do
        local label = line:match("case (TDUpdateKind%w+):")
        if label then
            table.insert(pending, label)
        end
        local group = line:match("return (TGUpdateGroup%w*);")
        if group then
            for _, name in ipairs(pending) do
                if group == ROUTER_IGNORED then
                    ignored[name] = true
                else
                    routed[name] = true
                end
            end
            pending = {}
        end
    end
end

local function scan_sources()
    local tokens, routed, ignored = {}, {}, {}
    local router_seen = false
    for _, pattern in ipairs(SOURCES) do
        for _, file in ipairs(os.files(pattern)) do
            local text = io.readfile(file)
            if path.filename(file) == ROUTER then
                router_seen = true
                routing(text, routed, ignored)
            else
                for token in text:gmatch("[%a_][%w_]*") do
                    tokens[token] = true
                    sender_bases(token, tokens)
                end
            end
        end
    end
    if not router_seen then
        raise(string.format("feature-coverage: %s not found under src/", ROUTER))
    end
    return tokens, routed, ignored
end

local function read_reasons()
    local reasons = {}
    local text = os.isfile(ALLOWLIST) and io.readfile(ALLOWLIST) or ""
    for line in text:gmatch("[^\n]+") do
        local name, reason = line:match("^(%S+)%s*|%s*(%S.-)%s*$")
        if not name then
            raise(string.format("%s: expected `name | reason`, got: %s", ALLOWLIST, line))
        end
        reasons[name] = reason
    end
    return reasons
end

local function judge(used, reason)
    if used then
        return "used", nil
    end
    if reason then
        return "declared", reason
    end
    return "missing", nil
end

local function build_rows(parsed, m, tokens, routed, ignored, reasons)
    local rows = {}
    for _, item in ipairs(parsed.functions) do
        if not schema.bot_only(item) then
            local status, reason = judge(tokens[m.fn_class[item.name]], reasons[item.name])
            table.insert(rows, {group = "functions", name = item.name, area = area_of(item.name), status = status, reason = reason})
        end
    end
    for _, item in ipairs(parsed.classes.Update) do
        if not schema.bot_only(item) then
            local member = m.class_class.Update .. "Kind" .. model.capitalize(item.name)
            local reason = ignored[member] and "ignored by TGUpdateRoute" or reasons[item.name]
            local status, shown = judge(routed[member] or tokens[member], reason)
            table.insert(rows, {group = "updates", name = item.name, area = area_of(item.name), status = status, reason = shown})
        end
    end
    for _, category in ipairs(CONTENT) do
        for _, item in ipairs(parsed.classes[category.abstract]) do
            local member = m.ctor_class[item.name]
            local kind = m.class_class[category.abstract] .. "Kind" .. model.capitalize(item.name)
            local status, reason = judge(tokens[member] or tokens[kind], reasons[item.name])
            table.insert(rows, {group = category.abstract, name = item.name, status = status, reason = reason})
        end
    end
    return rows
end

local function percent(part, whole)
    if whole == 0 then
        return "n/a"
    end
    return string.format("%.1f%%", 100 * part / whole)
end

local function tally(list)
    local count = {total = #list, used = 0, declared = 0, missing = 0}
    for _, row in ipairs(list) do
        count[row.status] = count[row.status] + 1
    end
    return count
end

local function select_rows(rows, group, area)
    local list = {}
    for _, row in ipairs(rows) do
        if row.group == group and (area == nil or row.area == area) then
            table.insert(list, row)
        end
    end
    return list
end

local function area_names()
    local names = {}
    for _, rule in ipairs(AREAS) do
        table.insert(names, rule[1])
    end
    table.insert(names, "other")
    return names
end

local function table_row(label, count)
    return string.format("| %s | %d | %d | %d | %d | %s |", label, count.used, count.declared, count.missing, count.total, percent(count.used, count.total))
end

local function bullet(row)
    if row.status == "used" then
        return string.format("- [x] `%s`", row.name)
    end
    if row.status == "declared" then
        return string.format("- [ ] `%s`: %s", row.name, row.reason)
    end
    return string.format("- [ ] `%s`: **missing**", row.name)
end

local function render(rows, reasons, commit, bots)
    local out = {}
    local function add(line)
        table.insert(out, line or "")
    end
    local known = {}
    for _, row in ipairs(rows) do
        known[row.name] = row.status
    end

    add("# Feature coverage")
    add()
    add(string.format("Generated by `xmake lua tools/coverage/coverage.lua` from `tdlib/td_api.tl` (TDLib %s) and `src/`.", commit))
    add("The `feature-coverage` check writes this file on every run. Do not edit it; change `tools/coverage/allowlist.txt` or the code.")
    add()
    add("- **used**: src names the generated request class or sender (functions), routes the update kind (updates), or names the generated class or enum member (types).")
    add("- **declared**: `tools/coverage/allowlist.txt` gives a reason, or `TGUpdateRoute.m` ignores the update.")
    add("- **missing**: neither. The `feature-coverage` check fails until one of the two holds.")
    add()
    add(string.format("Bot-only functions (%d) and updates (%d) are left out.", bots.functions, bots.updates))

    add()
    add("## Totals by area")
    add()
    add("| area | used | declared | missing | total | used % |")
    add("|---|---|---|---|---|---|")
    for _, group in ipairs({"functions", "updates"}) do
        add(string.format("| **%s** | | | | | |", group))
        for _, area in ipairs(area_names()) do
            local count = tally(select_rows(rows, group, area))
            if count.total > 0 then
                add(table_row(area, count))
            end
        end
        add(table_row("**all " .. group .. "**", tally(select_rows(rows, group))))
    end
    add("| **types** | | | | | |")
    for _, category in ipairs(CONTENT) do
        add(table_row(category.title, tally(select_rows(rows, category.abstract))))
    end

    for _, group in ipairs({"functions", "updates"}) do
        add()
        add(string.format("## %s", group == "functions" and "Functions" or "Updates"))
        for _, area in ipairs(area_names()) do
            local list = select_rows(rows, group, area)
            if #list > 0 then
                local count = tally(list)
                add()
                add(string.format("### %s: %d of %d used (%s)", area, count.used, count.total, percent(count.used, count.total)))
                add()
                for _, row in ipairs(list) do
                    add(bullet(row))
                end
            end
        end
    end

    for _, category in ipairs(CONTENT) do
        local list = select_rows(rows, category.abstract)
        local count = tally(list)
        add()
        add(string.format("## %s: %d of %d used (%s)", category.title, count.used, count.total, percent(count.used, count.total)))
        add()
        for _, row in ipairs(list) do
            add(bullet(row))
        end
    end

    local stale = {}
    for name in pairs(reasons) do
        if known[name] == nil or known[name] == "used" then
            table.insert(stale, name)
        end
    end
    table.sort(stale)
    add()
    add(string.format("## Allowlist entries not needed (%d)", #stale))
    add()
    for _, name in ipairs(stale) do
        add(string.format("- `%s`: %s", name, known[name] == nil and "not a user-facing TDLib item" or "now used, remove the entry"))
    end
    add()
    return table.concat(out, "\n")
end

local function adopt(rows)
    local lines = {}
    local text = os.isfile(ALLOWLIST) and io.readfile(ALLOWLIST) or ""
    if text ~= "" and text:sub(-1) ~= "\n" then
        table.insert(lines, "")
    end
    local added = 0
    for _, row in ipairs(rows) do
        if row.status == "missing" then
            local reason = ADOPT_REASON[row.area] or (row.area and ("not implemented: " .. row.area)) or "not implemented"
            table.insert(lines, string.format("%s | %s", row.name, reason))
            added = added + 1
        end
    end
    if added > 0 then
        io.writefile(ALLOWLIST, text .. table.concat(lines, "\n") .. "\n")
    end
    return added
end

function main(mode)
    if mode ~= nil and mode ~= "--check" and mode ~= "--adopt" then
        raise(string.format("usage: coverage.lua [--check | --adopt], got %s", mode))
    end
    local parsed = schema.parse(io.readfile(SCHEMA))
    local m = model.build(parsed)
    local tokens, routed, ignored = scan_sources()
    local reasons = read_reasons()
    local rows = build_rows(parsed, m, tokens, routed, ignored, reasons)
    local commit = io.readfile(PIN):match("^(%x+)")
    local bots = {functions = 0, updates = 0}
    for _, item in ipairs(parsed.functions) do
        if schema.bot_only(item) then
            bots.functions = bots.functions + 1
        end
    end
    for _, item in ipairs(parsed.classes.Update) do
        if schema.bot_only(item) then
            bots.updates = bots.updates + 1
        end
    end

    if mode == "--adopt" then
        print(string.format("feature-coverage: adopted %d missing items into %s", adopt(rows), ALLOWLIST))
        reasons = read_reasons()
        rows = build_rows(parsed, m, tokens, routed, ignored, reasons)
    end

    os.mkdir(path.directory(REPORT))
    io.writefile(REPORT, render(rows, reasons, commit, bots))

    local missing = {}
    for _, row in ipairs(rows) do
        if row.status == "missing" then
            table.insert(missing, row)
        end
    end
    local used = tally(rows)
    print(string.format("feature-coverage: %d of %d used, %d declared, %d missing (%s)", used.used, used.total, used.declared, used.missing, REPORT))

    if mode == "--check" and #missing > 0 then
        for _, row in ipairs(missing) do
            print(string.format("  missing %s %s", row.group, row.name))
        end
        raise(string.format("feature-coverage: %d TDLib items are neither used by src nor allowlisted in %s; implement them or add `name | reason`", #missing, ALLOWLIST))
    end
end
