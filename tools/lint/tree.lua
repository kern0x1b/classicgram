import("regex", {rootdir = os.scriptdir()})

local ROOT = path.absolute(path.join(os.scriptdir(), "..", ".."))
local SRC = path.join(ROOT, "src")
local IMPLEMENTATION = {".m", ".mm"}
local IMPLEMENTATION_AND_HEADERS = {".m", ".mm", ".h"}
local ALL_SOURCES = {".m", ".mm", ".h", ".c"}
local STRINGS_ENTRY = [==[^"((?:[^"\\]|\\.)*)"\s*=\s*"((?:[^"\\]|\\.)*)";]==]
local IMPLEMENTATION_LINE = "^@implementation\\s+(\\w+)"
local OWN_GROUPED = [==[\[(?:self|super) initWithStyle:UITableViewStyleGrouped\]|(?:self\.tableView|_tableView|self\.table|_table)\s*=\s*\[[^;]{0,200}?UITableViewStyleGrouped]==]
local OWN_PLAIN = [==[\[(?:self|super) initWithStyle:UITableViewStylePlain\]|(?:self\.tableView|_tableView|self\.table|_table)\s*=\s*\[[^;]{0,200}?UITableViewStylePlain]==]
local STRIP_RULES = {
    {"[ \t]+\n", "\n"},
    {"\n{3,}", "\n\n"},
    {"\\{\n\n+", "{\n"},
    {"\n\n+\\}", "\n}"},
}

function root()
    return ROOT
end

function src()
    return SRC
end

function all_sources()
    return ALL_SOURCES
end

function implementation()
    return IMPLEMENTATION
end

function implementation_and_headers()
    return IMPLEMENTATION_AND_HEADERS
end

function die(message)
    io.stderr:write(message .. "\n")
    os.exit(1)
end

function ensure(condition, message)
    if not condition then
        die("AssertionError: " .. message)
    end
end

function split(text)
    local lines, start = {}, 1
    while true do
        local stop = text:find("\n", start, true)
        if not stop then
            lines[#lines + 1] = text:sub(start)
            return lines
        end
        lines[#lines + 1] = text:sub(start, stop - 1)
        start = stop + 1
    end
end

function occurrences(text, plain)
    local count, start = 0, 1
    while true do
        local found = text:find(plain, start, true)
        if not found then
            return count
        end
        count = count + 1
        start = found + #plain
    end
end

function contains_text(text, plain)
    return text:find(plain, 1, true) ~= nil
end

function contains_any(text, plains)
    for _, plain in ipairs(plains) do
        if contains_text(text, plain) then
            return true
        end
    end
    return false
end

function has_flag(args, flag)
    for _, arg in ipairs(args) do
        if arg == flag then
            return true
        end
    end
    return false
end

function read(file)
    local handle = io.open(file, "rb")
    if not handle then
        die("cannot read " .. file)
    end
    local text = handle:read("a")
    handle:close()
    return (text:gsub("\r\n?", "\n"))
end

local function has_suffix(name, suffixes)
    for _, suffix in ipairs(suffixes) do
        if name:sub(-#suffix) == suffix then
            return true
        end
    end
    return false
end

local function listed(dir, lister)
    local names = {}
    for _, file in ipairs(lister(path.join(dir, "*"))) do
        names[#names + 1] = path.filename(file)
    end
    table.sort(names)
    return names
end

local function visit(dir, extensions, skip, found)
    for _, name in ipairs(listed(dir, os.files)) do
        if has_suffix(name, extensions) then
            found[#found + 1] = path.join(dir, name)
        end
    end
    for _, name in ipairs(listed(dir, os.dirs)) do
        if not table.contains(skip, name) then
            visit(path.join(dir, name), extensions, skip, found)
        end
    end
end

function walk(root_dir, extensions, skip)
    if not os.isdir(root_dir) then
        die("source root not found: " .. root_dir)
    end
    local found = {}
    visit(root_dir, extensions or IMPLEMENTATION, skip or {"Resources"}, found)
    return found
end

function texts(root_dir, extensions, skip)
    local entries = {}
    for _, file in ipairs(walk(root_dir, extensions, skip)) do
        entries[#entries + 1] = {path = file, text = read(file)}
    end
    return entries
end

function line_at(text, offset)
    return regex.line_at(text, offset)
end

function relative(file)
    local full = path.absolute(file)
    if full:sub(1, #ROOT + 1) == ROOT .. "/" then
        return full:sub(#ROOT + 2)
    end
    return path.relative(full, ROOT)
end

function strings_table(text)
    local table_of = {}
    for _, m in ipairs(regex.finditer(STRINGS_ENTRY, text, "ms")) do
        table_of[regex.group(m, 1)] = regex.group(m, 2)
    end
    return table_of
end

function english_table()
    return strings_table(read(path.join(SRC, "Resources", "Localization", "en.lproj", "Localizable.strings")))
end

function baseline(file)
    local entries = {}
    if not file or not os.isfile(file) then
        return entries
    end
    for line in (read(file) .. "\n"):gmatch("(.-)\n") do
        local entry = line:match("^[^#]*"):match("^%s*(.-)%s*$")
        if entry ~= "" then
            entries[entry] = true
        end
    end
    return entries
end

function root_argument(args, default)
    for _, arg in ipairs(args) do
        if arg:sub(1, 2) ~= "--" then
            return arg
        end
    end
    return default or "src"
end

function report(name, found, clean, summary)
    if #found == 0 then
        print(name .. ": " .. clean)
        return 0
    end
    for _, entry in ipairs(found) do
        print(string.format("%s:%d %s", entry.path, entry.line, entry.reason))
    end
    print(name .. ": " .. string.format(summary, #found))
    return 1
end

function td_api_scheme()
    return path.join(ROOT, "tdlib", "td_api.tl")
end

function classes_in(text)
    local names = {}
    for _, m in ipairs(regex.finditer(IMPLEMENTATION_LINE, text, "m")) do
        names[regex.group(m, 1)] = true
    end
    return names
end

local function add_names(target, names)
    for name in pairs(names) do
        target[name] = true
    end
end

function style_by_class(entries)
    local grouped, plain = {}, {}
    for _, entry in ipairs(entries) do
        if regex.search(OWN_GROUPED, entry.text, "s") then
            add_names(grouped, classes_in(entry.text))
        end
        if regex.search(OWN_PLAIN, entry.text, "s") then
            add_names(plain, classes_in(entry.text))
        end
    end
    return grouped, plain
end

function file_is_grouped(text, grouped, plain)
    local names = classes_in(text)
    if regex.search(OWN_GROUPED, text, "s") and not regex.search(OWN_PLAIN, text, "s") then
        return true
    end
    local shares_grouped, shares_plain = false, false
    for name in pairs(names) do
        shares_grouped = shares_grouped or grouped[name] == true
        shares_plain = shares_plain or plain[name] == true
    end
    return shares_grouped and not shares_plain
end

function grouped_offenders(root_dir, offenders_in)
    local entries = texts(root_dir)
    local grouped, plain = style_by_class(entries)
    table.sort(entries, function(a, b) return a.path < b.path end)
    local found = {}
    for _, entry in ipairs(entries) do
        if file_is_grouped(entry.text, grouped, plain) then
            table.join2(found, offenders_in(entry.path, entry.text, true))
        end
    end
    return found
end

local function strip_cps(cps, n)
    local out, count = {}, 0
    local state = nil
    local i = 1
    while i <= n do
        local c = cps[i]
        local nxt = cps[i + 1]
        if state == nil then
            if c == 34 or c == 39 then
                state = c
                count = count + 1
                out[count] = c
                i = i + 1
            elseif c == 47 and nxt == 47 then
                i = i + 2
                while i <= n and cps[i] ~= 10 do
                    i = i + 1
                end
            elseif c == 47 and nxt == 42 then
                local j = i + 2
                while j < n and not (cps[j] == 42 and cps[j + 1] == 47) do
                    j = j + 1
                end
                i = j < n and j + 2 or n + 1
            else
                count = count + 1
                out[count] = c
                i = i + 1
            end
        else
            count = count + 1
            out[count] = c
            if c == 92 and i + 1 <= n then
                count = count + 1
                out[count] = nxt
                i = i + 2
            else
                if c == state then
                    state = nil
                end
                i = i + 1
            end
        end
    end
    return out, count
end

function strip_comments(text)
    local hit = regex.decode(text)
    local out, count = strip_cps(hit.cps, hit.n)
    local stripped = regex.encode(out, 1, count)
    for _, rule in ipairs(STRIP_RULES) do
        stripped = regex.sub(rule[1], stripped, rule[2], "")
    end
    return (stripped:gsub("^\n+", ""))
end

function self_test()
    local own = "@implementation TGExample\n- (id)init { return [self initWithStyle:UITableViewStyleGrouped]; }\n"
    local other = "@implementation TGOther (Actions)\nTGInfo *info = [[TGInfo alloc] initWithStyle:UITableViewStyleGrouped];\n"
    local plainer = "@implementation TGPlain\n- (id)init { return [super initWithStyle:UITableViewStylePlain]; }\n"
    local grouped, plain = style_by_class({
        {path = "a.m", text = own},
        {path = "b.m", text = other},
        {path = "c.m", text = plainer},
    })
    ensure(grouped.TGExample, "a class that builds its own grouped table counts as grouped")
    ensure(not grouped.TGOther, "a class that merely builds someone else's grouped screen does not count as grouped")
    ensure(plain.TGPlain, "a class that builds a plain table counts as plain")
    ensure(file_is_grouped("@implementation TGExample (Cells)\n", grouped, plain),
        "a category of a grouped class is grouped, which is the point of this helper")
    ensure(not file_is_grouped("@implementation TGPlain (Cells)\n", grouped, plain),
        "and a category of a plain class is not")
    print("lint-grouped-classes: self-test passed")
    return 0
end
