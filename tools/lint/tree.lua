import("regex", {rootdir = os.scriptdir()})

local ROOT = path.absolute(path.join(os.scriptdir(), "..", ".."))
local SRC = path.join(ROOT, "src")
local IMPLEMENTATION = {".m", ".mm"}
local IMPLEMENTATION_AND_HEADERS = {".m", ".mm", ".h"}
local ALL_SOURCES = {".m", ".mm", ".h", ".c"}
local IMPLEMENTATION_LINE = [==[^@implementation\s+(\w+)]==]
local FIELD = [==[(\w+):[\w<>\.]+]==]
local OWN = {
    grouped = [==[\[(?:self|super) initWithStyle:UITableViewStyleGrouped\]|(?:self\.tableView|_tableView|self\.table|_table)\s*=\s*\[[^;]{0,200}?UITableViewStyleGrouped]==],
    plain = [==[\[(?:self|super) initWithStyle:UITableViewStylePlain\]|(?:self\.tableView|_tableView|self\.table|_table)\s*=\s*\[[^;]{0,200}?UITableViewStylePlain]==],
}

function root() return ROOT end
function src() return SRC end
function all_sources() return ALL_SOURCES end
function implementation_and_headers() return IMPLEMENTATION_AND_HEADERS end
function td_api_scheme() return path.join(ROOT, "tdlib", "td_api.tl") end

function die(message)
    io.stderr:write(message .. "\n")
    os.exit(1)
end

function ensure(condition, message)
    if not condition then die("AssertionError: " .. message) end
end

function split(text)
    local lines = {}
    for line in (text .. "\n"):gmatch("(.-)\n") do lines[#lines + 1] = line end
    return lines
end

function contains_text(text, plain)
    return text:find(plain, 1, true) ~= nil
end

function contains_any(text, plains)
    for _, plain in ipairs(plains) do
        if contains_text(text, plain) then return true end
    end
    return false
end

function read(file)
    local handle = io.open(file, "rb")
    if not handle then die("cannot read " .. file) end
    local text = handle:read("a")
    handle:close()
    return (text:gsub("\r\n?", "\n"))
end

local function visit(dir, extensions, skip, found)
    local files, folders = os.files(path.join(dir, "*")), os.dirs(path.join(dir, "*"))
    table.sort(files)
    table.sort(folders)
    for _, file in ipairs(files) do
        if table.contains(extensions, path.extension(file)) then found[#found + 1] = file end
    end
    for _, folder in ipairs(folders) do
        if not table.contains(skip, path.filename(folder)) then visit(folder, extensions, skip, found) end
    end
end

function walk(root_dir, extensions, skip)
    if not os.isdir(root_dir) then die("source root not found: " .. root_dir) end
    local found = {}
    visit(root_dir, extensions or IMPLEMENTATION, skip or {"Resources"}, found)
    return found
end

function texts(root_dir, extensions, skip)
    local entries = {}
    for _, file in ipairs(walk(root_dir, extensions, skip)) do entries[#entries + 1] = {path = file, text = read(file)} end
    return entries
end

function scan(root_dir, offenders_in, extensions, skip)
    local found = {}
    for _, file in ipairs(walk(root_dir, extensions, skip)) do table.join2(found, offenders_in(file, read(file))) end
    return found
end

line_at = regex.line_at

function hits(file, text, pattern, reason, flags)
    local found = {}
    for _, m in ipairs(regex.finditer(pattern, text, flags or "")) do
        found[#found + 1] = {path = file, line = line_at(text, m.start), reason = reason}
    end
    return found
end

function relative(file)
    return path.relative(path.absolute(file), ROOT)
end

function baseline(file)
    local entries = {}
    if file and os.isfile(file) then
        for _, line in ipairs(split(read(file))) do
            local entry = line:match("^[^#]*"):match("^%s*(.-)%s*$")
            if entry ~= "" then entries[entry] = true end
        end
    end
    return entries
end

function positional(args)
    local found = {}
    for _, arg in ipairs(args) do
        if arg:sub(1, 2) ~= "--" then found[#found + 1] = arg end
    end
    return found
end

function root_argument(args, default)
    return positional(args)[1] or default or "src"
end

function option(args, flag, default)
    local value = default
    for index, arg in ipairs(args) do
        if arg == flag then value = args[index + 1] end
    end
    return value
end

function report(name, found, clean, summary)
    if #found == 0 then
        print(name .. ": " .. clean)
        return 0
    end
    for _, entry in ipairs(found) do print(string.format("%s:%d %s", entry.path, entry.line, entry.reason)) end
    print(name .. ": " .. string.format(summary, #found))
    return 1
end

function sorted(set)
    local keys = {}
    for key in pairs(set) do keys[#keys + 1] = key end
    table.sort(keys)
    return keys
end

function field_names(text)
    local set = {}
    for _, field in ipairs(regex.findall(FIELD, text, "")) do set[field] = true end
    return set
end

function classes_in(text)
    local names = {}
    for _, m in ipairs(regex.finditer(IMPLEMENTATION_LINE, text, "m")) do names[regex.group(m, 1)] = true end
    return names
end

local function classes_by_style(entries)
    local styles = {grouped = {}, plain = {}}
    for _, entry in ipairs(entries) do
        for style, set in pairs(styles) do
            if regex.search(OWN[style], entry.text, "s") then
                for name in pairs(classes_in(entry.text)) do set[name] = true end
            end
        end
    end
    return styles.grouped, styles.plain
end

local function is_grouped(text, grouped, plain)
    if regex.search(OWN.grouped, text, "s") and not regex.search(OWN.plain, text, "s") then return true end
    local shares_grouped, shares_plain = false, false
    for name in pairs(classes_in(text)) do
        shares_grouped = shares_grouped or grouped[name] == true
        shares_plain = shares_plain or plain[name] == true
    end
    return shares_grouped and not shares_plain
end

function grouped_style(text)
    return contains_text(text, "UITableViewStyleGrouped") and not contains_text(text, "UITableViewStylePlain")
end

function grouped_offenders(root_dir, offenders_in)
    local entries = texts(root_dir)
    local grouped, plain = classes_by_style(entries)
    table.sort(entries, function(a, b) return a.path < b.path end)
    local found = {}
    for _, entry in ipairs(entries) do
        if is_grouped(entry.text, grouped, plain) then table.join2(found, offenders_in(entry.path, entry.text, true)) end
    end
    return found
end

local function strip_cps(cps, n)
    local out, quote, i = {}, nil, 1
    while i <= n do
        local c, nxt = cps[i], cps[i + 1]
        if quote then
            out[#out + 1] = c
            if c == 92 and i < n then
                out[#out + 1] = nxt
                i = i + 1
            elseif c == quote then
                quote = nil
            end
        elseif c == 34 or c == 39 then
            quote = c
            out[#out + 1] = c
        elseif c == 47 and nxt == 47 then
            while i <= n and cps[i] ~= 10 do i = i + 1 end
            i = i - 1
        elseif c == 47 and nxt == 42 then
            local j = i + 2
            while j < n and not (cps[j] == 42 and cps[j + 1] == 47) do j = j + 1 end
            i = j < n and j + 1 or n
        else
            out[#out + 1] = c
        end
        i = i + 1
    end
    return out
end

function strip_comments(text)
    local hit = regex.decode(text)
    local out = strip_cps(hit.cps, hit.n)
    local stripped = regex.encode(out, 1, #out)
    stripped = stripped:gsub("[ \t]+\n", "\n"):gsub("\n\n\n+", "\n\n"):gsub("{\n\n+", "{\n"):gsub("\n\n+}", "\n}")
    return (stripped:gsub("^\n+", ""))
end

local function lua_long_open(text, index)
    return text:match("^%[(=*)%[", index)
end

function strip_lua_comments(text)
    local out, index, last = {}, 1, #text
    while index <= last do
        local char = text:sub(index, index)
        local level = char == "[" and lua_long_open(text, index)
        if char == '"' or char == "'" then
            local stop = index + 1
            while stop <= last and text:sub(stop, stop) ~= char do
                stop = text:sub(stop, stop) == "\\" and stop + 2 or stop + 1
            end
            ensure(stop <= last, "unterminated string at byte " .. index)
            out[#out + 1] = text:sub(index, stop)
            index = stop + 1
        elseif level then
            local _, stop = text:find("]" .. level .. "]", index + #level + 2, true)
            ensure(stop, "unterminated long string at byte " .. index)
            out[#out + 1] = text:sub(index, stop)
            index = stop + 1
        elseif text:sub(index, index + 1) == "--" then
            local comment = text:match("^%-%-%[(=*)%[", index)
            if comment then
                local _, stop = text:find("]" .. comment .. "]", index + #comment + 4, true)
                ensure(stop, "unterminated long comment at byte " .. index)
                index = stop + 1
            else
                index = text:find("\n", index, true) or (last + 1)
            end
        else
            out[#out + 1] = char
            index = index + 1
        end
    end
    return table.concat(out)
end

function self_test()
    local own ="@implementation TGExample\n- (id)init { return [self initWithStyle:UITableViewStyleGrouped]; }\n"
    local other = "@implementation TGOther (Actions)\nTGInfo *info = [[TGInfo alloc] initWithStyle:UITableViewStyleGrouped];\n"
    local plainer = "@implementation TGPlain\n- (id)init { return [super initWithStyle:UITableViewStylePlain]; }\n"
    local grouped, plain = classes_by_style({
        {path = "a.m", text = own},
        {path = "b.m", text = other},
        {path = "c.m", text = plainer},
    })
    ensure(grouped.TGExample, "a class that builds its own grouped table counts as grouped")
    ensure(not grouped.TGOther, "a class that merely builds someone else's grouped screen does not count as grouped")
    ensure(plain.TGPlain, "a class that builds a plain table counts as plain")
    ensure(is_grouped("@implementation TGExample (Cells)\n", grouped, plain),
        "a category of a grouped class is grouped, which is the point of this helper")
    ensure(not is_grouped("@implementation TGPlain (Cells)\n", grouped, plain),
        "and a category of a plain class is not")
    print("lint-grouped-classes: self-test passed")
end
