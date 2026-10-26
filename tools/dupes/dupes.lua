local extensions = {m = true, mm = true, h = true}
local windowSizes = {40, 60, 100}
local shift = 16777216
local keywords = {}
for word in ("if else for while do switch case default return break continue goto sizeof typedef struct enum union static const extern void nil YES NO self super char short int long unsigned signed float double BOOL"):gmatch("%S+") do
    keywords[word] = true
end

local function sourceFiles(root)
    local found = {}
    for _, file in ipairs(os.files(path.join(root, "**"))) do
        if extensions[path.extension(file):sub(2)] then
            table.insert(found, file:sub(#root + 2))
        end
    end
    table.sort(found)
    return found
end

local function splitLines(text)
    local rows = {}
    for row in text:gmatch("([^\n]*)\n") do
        table.insert(rows, row)
    end
    local last = text:match("([^\n]+)$")
    if last then
        table.insert(rows, last)
    end
    return rows
end

local function declarationLine(row)
    local text = row:match("^%s*(.-)%s*$")
    return text:match("^#") or text:match("^@property") or text:match("^@synthesize") or text:match("^@dynamic")
        or text:match("^@class") or text:match("^extern%s") or text:match("^[%u_]*EXPORT%s") or text:match("^[%u_]*EXTERN%s")
        or (text:match("^[-+]%s*%(") and text:match(";$")) or text:match("^case%s[^;{]*:$") or text == "default:"
end

local function codeRows(rows)
    local code = {}
    for index, row in ipairs(rows) do
        code[index] = declarationLine(row) and "" or row
    end
    return code
end

local function abstract(token, equivalence)
    if equivalence == "param" and not keywords[token] then
        if token:match("^[%a_]") then
            return "<name>"
        end
        if token:match("^%d") then
            return "<number>"
        end
    end
    return token
end

local function idOf(vocab, key)
    if not vocab.ids[key] then
        vocab.size = vocab.size + 1
        vocab.ids[key] = vocab.size
    end
    return vocab.ids[key]
end

local function quoted(text, i)
    local prefix = text:match("^@?[\"']", i)
    if not prefix then
        return nil
    end
    local quote = prefix:sub(-1)
    local j = i + #prefix
    local c = text:sub(j, j)
    while c ~= quote and c ~= "" and c ~= "\n" do
        j = j + (c == "\\" and 2 or 1)
        c = text:sub(j, j)
    end
    return text:sub(i, c == quote and j or j - 1)
end

local function tokenize(text, equivalence, vocab)
    local ids, lines, line, i, n = {}, {}, 1, 1, #text
    while i <= n do
        local c = text:sub(i, i)
        if c == "\n" then
            line, i = line + 1, i + 1
        elseif c:match("[ \t\r\f\v]") then
            i = i + #text:match("^[ \t\r\f\v]+", i)
        elseif text:sub(i, i + 1) == "//" then
            i = text:find("\n", i, true) or n + 1
        elseif text:sub(i, i + 1) == "/*" then
            local stop = (text:find("*/", i + 2, true) or n - 1) + 1
            local _, newlines = text:sub(i, stop):gsub("\n", "")
            line, i = line + newlines, stop + 1
        else
            local token = text:match("^[%a_][%w_]*", i) or text:match("^%d[%w_%.]*", i) or quoted(text, i) or c
            table.insert(ids, idOf(vocab, abstract(token, equivalence)))
            table.insert(lines, line)
            i = i + #token
        end
    end
    return {ids = ids, lines = lines}
end

local function loadFile(name, text, equivalence, vocab)
    local rows = splitLines(text)
    local tokens = tokenize(table.concat(codeRows(rows), "\n"), equivalence, vocab)
    tokens.name, tokens.rows, tokens.count = name, rows, #rows
    return tokens
end

local function equalRuns(a, p, b, q, length)
    for k = 0, length - 1 do
        if a[p + k] ~= b[q + k] then
            return false
        end
    end
    return true
end

local function equalArrays(a, b)
    return #a == #b and equalRuns(a, 1, b, 1, #a)
end

local function addCode(buckets, hash, code)
    local slot = buckets[hash]
    if slot == nil then
        buckets[hash] = code
    elseif type(slot) == "number" then
        buckets[hash] = {slot, code}
    else
        table.insert(slot, code)
    end
end

local function windowBuckets(files, n)
    local base, top, buckets = 1000003, 1, {}
    for _ = 2, n do
        top = top * base
    end
    for index, file in ipairs(files) do
        local ids, count = file.ids, #file.ids
        if count >= n then
            local hash = 0
            for k = 1, n do
                hash = hash * base + ids[k]
            end
            for p = 1, count - n + 1 do
                if p > 1 then
                    hash = (hash - ids[p - 1] * top) * base + ids[p + n - 1]
                end
                addCode(buckets, hash, index * shift + p)
            end
        end
    end
    return buckets
end

local function extend(idsA, idsB, same, a, b, n)
    local sa, sb, ea, eb = a, b, a + n, b + n
    while sa > 1 and sb > 1 and idsA[sa - 1] == idsB[sb - 1] and (not same or sb - 1 >= ea) do
        sa, sb = sa - 1, sb - 1
    end
    while ea <= #idsA and eb <= #idsB and idsA[ea] == idsB[eb] and (not same or ea < sb) do
        ea, eb = ea + 1, eb + 1
    end
    return sa, ea, sb, eb
end

local function inside(spans, start, n)
    for _, span in ipairs(spans) do
        if span[1] <= start and start + n <= span[2] then
            return true
        end
    end
    return false
end

local function root(parent, key)
    while parent[key] ~= key do
        key = parent[key]
    end
    return key
end

local function findClasses(files, n)
    local buckets = windowBuckets(files, n)
    local nodes, parent, covered = {}, {}, {}
    local function node(file, start, stop)
        local key = file .. ":" .. start .. ":" .. stop
        if not nodes[key] then
            nodes[key] = {file = file, start = start, stop = stop}
            parent[key] = key
        end
        return key
    end
    for _, slot in pairs(buckets) do
        if type(slot) == "table" then
            table.sort(slot)
            for i = 1, #slot do
                for j = i + 1, #slot do
                    local fa, a = slot[i] // shift, slot[i] % shift
                    local fb, b = slot[j] // shift, slot[j] % shift
                    local idsA, idsB = files[fa].ids, files[fb].ids
                    local key = fa .. ":" .. fb .. ":" .. (b - a)
                    covered[key] = covered[key] or {}
                    if (fa ~= fb or b - a >= n) and not inside(covered[key], a, n) and equalRuns(idsA, a, idsB, b, n) then
                        local sa, ea, sb, eb = extend(idsA, idsB, fa == fb, a, b, n)
                        table.insert(covered[key], {sa, ea})
                        parent[root(parent, node(fa, sa, ea))] = root(parent, node(fb, sb, eb))
                    end
                end
            end
        end
    end
    local groups, classes = {}, {}
    for key, member in pairs(nodes) do
        local r = root(parent, key)
        groups[r] = groups[r] or {}
        table.insert(groups[r], member)
    end
    for _, members in pairs(groups) do
        if #members > 1 then
            table.sort(members, function(x, y)
                if x.file ~= y.file then
                    return x.file < y.file
                end
                return x.start < y.start
            end)
            local first = members[1]
            for _, member in ipairs(members) do
                local length = first.stop - first.start
                if member.stop - member.start ~= length or not equalRuns(files[first.file].ids, first.start, files[member.file].ids, member.start, length) then
                    raise("clone class mixes token sequences")
                end
            end
            local kept, last = {}, nil
            for _, member in ipairs(members) do
                if not last or last.file ~= member.file or member.start >= last.stop then
                    table.insert(kept, member)
                    last = member
                end
            end
            if #kept > 1 then
                table.insert(classes, kept)
            end
        end
    end
    return classes
end

local function spanLines(files, member)
    local lines = files[member.file].lines
    return lines[member.stop - 1] - lines[member.start] + 1
end

local function directoryOf(name)
    local parts = {}
    for part in name:gmatch("[^/]+") do
        table.insert(parts, part)
    end
    if #parts == 1 then
        return "."
    end
    if #parts == 2 then
        return parts[1]
    end
    return parts[1] .. "/" .. parts[2]
end

local function sortedKeys(map)
    local keys = {}
    for key in pairs(map) do
        table.insert(keys, key)
    end
    table.sort(keys)
    return keys
end

local function analyse(files, classes)
    local stats = {classes = #classes, instances = 0, duplicated = 0, covered = 0, directories = {}}
    local marks = {}
    for index, file in ipairs(files) do
        local directory = directoryOf(file.name)
        stats.directories[directory] = stats.directories[directory] or {files = 0, lines = 0, duplicated = 0, covered = 0}
        local entry = stats.directories[directory]
        entry.files, entry.lines = entry.files + 1, entry.lines + file.count
        marks[index] = {}
    end
    for _, members in ipairs(classes) do
        stats.instances = stats.instances + #members
        for position, member in ipairs(members) do
            local file = files[member.file]
            local entry = stats.directories[directoryOf(file.name)]
            if position > 1 then
                stats.duplicated = stats.duplicated + spanLines(files, member)
                entry.duplicated = entry.duplicated + spanLines(files, member)
            end
            for line = file.lines[member.start], file.lines[member.stop - 1] do
                if not marks[member.file][line] then
                    marks[member.file][line] = true
                    stats.covered = stats.covered + 1
                    entry.covered = entry.covered + 1
                end
            end
        end
    end
    return stats
end

local function report(files, classes, stats)
    local ranked = {}
    for _, members in ipairs(classes) do
        local total = 0
        for _, member in ipairs(members) do
            total = total + spanLines(files, member)
        end
        local per = math.floor(total / #members + 0.5)
        table.insert(ranked, {members = members, per = per, score = per * (#members - 1)})
    end
    table.sort(ranked, function(x, y)
        if x.score ~= y.score then
            return x.score > y.score
        end
        if x.members[1].file ~= y.members[1].file then
            return x.members[1].file < y.members[1].file
        end
        return x.members[1].start < y.members[1].start
    end)
    for rank = 1, math.min(40, #ranked) do
        local item = ranked[rank]
        local first = item.members[1]
        local source = files[first.file]
        print(string.format("#%d score %d: %d lines per instance, %d instances", rank, item.score, item.per, #item.members))
        for _, member in ipairs(item.members) do
            local file = files[member.file]
            print(string.format("  %s:%d-%d", file.name, file.lines[member.start], file.lines[member.stop - 1]))
        end
        print("  | " .. source.rows[source.lines[first.start]]:match("^%s*(.-)%s*$"))
    end
    print()
    print("directory                     files   lines  duplicated  inside instances")
    for _, directory in ipairs(sortedKeys(stats.directories)) do
        local entry = stats.directories[directory]
        print(string.format("%-28s %6d %7d %11d %17d", directory, entry.files, entry.lines, entry.duplicated, entry.covered))
    end
end

local function selftest()
    local vocab = {ids = {}, size = 0}
    local function tokenIds(text, equivalence)
        return tokenize(text, equivalence, vocab).ids
    end
    local function expect(condition, message)
        if not condition then
            raise("dupes selftest failed: " .. message)
        end
    end
    expect(equalArrays(tokenIds("int x = 3.5f; /* c */ y(a);\n", "param"), tokenIds("int   z=7;\n w(b);", "param")), "whitespace, comments, names and numbers abstract in param mode")
    expect(not equalArrays(tokenIds("x = 1;", "exact"), tokenIds("y = 2;", "exact")), "exact mode keeps names")
    expect(not equalArrays(tokenIds('TGL(@"Chat.Send")', "param"), tokenIds('TGL(@"Chat.Read")', "param")), "string literals stay exact")
    local rows = codeRows(splitLines('#import "A.h"\n@property (nonatomic) int x;\n- (void)foo;\ncase 1:\nreturn 2;\n'))
    expect(rows[1] == "" and rows[2] == "" and rows[3] == "" and rows[4] == "" and rows[5] == "return 2;", "declaration lines are dropped")
    local first = "@implementation A\n- (void)run {\n  int a = b + c;\n  if (a > d) { e = f * g; }\n  return h;\n}\n"
    local second = "@implementation B\n- (void)go {\n  int x = y + z;\n  if (x > w) { u = v * t; }\n  return s;\n}\n"
    local param = {loadFile("A.m", first, "param", vocab), loadFile("B.m", second, "param", vocab)}
    local classes = findClasses(param, 8)
    expect(#classes == 1 and #classes[1] == 2, "renamed copies form one class")
    for _, member in ipairs(classes[1]) do
        expect(param[member.file].lines[member.start] == 1 and param[member.file].lines[member.stop - 1] == 6, "instance spans lines 1 to 6")
    end
    local exact = {loadFile("A.m", first, "exact", vocab), loadFile("B.m", second, "exact", vocab)}
    expect(#findClasses(exact, 8) == 0, "exact mode finds no renamed clone")
    local declarations = '#import "X.h"\n@property (nonatomic) int a;\n- (void)b;\n'
    local headers = {loadFile("C.h", declarations, "param", vocab), loadFile("D.h", declarations, "param", vocab)}
    expect(#headers[1].ids == 0 and #findClasses(headers, 2) == 0, "declaration-only files form no clone")
    local repeated = {}
    for k = 1, 40 do
        repeated[k] = "x = y + z;"
    end
    for _, members in ipairs(findClasses({loadFile("P.m", table.concat(repeated, "\n"), "param", vocab)}, 8)) do
        for k = 2, #members do
            expect(members[k].start >= members[k - 1].stop, "instances of one class do not overlap")
        end
    end
    print("dupes selftest: ok")
end

function main(root, equivalence)
    if root == "selftest" then
        return selftest()
    end
    root = path.absolute(root or "src")
    equivalence = equivalence or "param"
    if equivalence ~= "param" and equivalence ~= "exact" then
        raise("equivalence must be param or exact")
    end
    local vocab = {ids = {}, size = 0}
    local files = {}
    for index, name in ipairs(sourceFiles(root)) do
        files[index] = loadFile(name, io.readfile(path.join(root, name)), equivalence, vocab)
    end
    print(string.format("equivalence %s, %d files", equivalence, #files))
    for _, n in ipairs(windowSizes) do
        local classes = findClasses(files, n)
        local stats = analyse(files, classes)
        local lines = 0
        for _, dir in pairs(stats.directories) do
            lines = lines + dir.lines
        end
        print(string.format("window %d: classes %d, instances %d, duplicated lines %d, lines inside instances %d, src lines %d", n, stats.classes, stats.instances, stats.duplicated, stats.covered, lines))
        if n == 60 then
            report(files, classes, stats)
        end
    end
end
