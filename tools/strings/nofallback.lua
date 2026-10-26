local WORD = "fallback"
local ALLOWLIST = "tools/strings/nofallback.allow"
local SCANNED = {
    {"src", "**.m"},
    {"src", "**.mm"},
    {"src", "**.h"},
    {"screens", "**.lua"},
    {"tools", "*/generate.lua"},
    {"tools", "*/emit.lua"},
}

function count_word(text)
    local lower = text:lower()
    local count, position = 0, 1
    while true do
        local found = lower:find(WORD, position, true)
        if not found then
            return count
        end
        count = count + 1
        position = found + #WORD
    end
end

function parse_allowlist(text)
    local allowed = {}
    for line in text:gmatch("[^\n]+") do
        local count, file = line:match("^(%d+) (.+)$")
        if not count then
            raise("%s", "malformed allowlist line: " .. line)
        end
        allowed[file] = tonumber(count)
    end
    return allowed
end

function format_allowlist(counts)
    local files = {}
    for file in pairs(counts) do
        files[#files + 1] = file
    end
    table.sort(files, byte_less_text)
    local lines = {}
    for _, file in ipairs(files) do
        lines[#lines + 1] = string.format("%d %s", counts[file], file)
    end
    return table.concat(lines, "\n") .. "\n"
end

function byte_less_text(a, b)
    return a < b
end

function evaluate(counts, allowed)
    local problems, shrunk = {}, {}
    local files = {}
    for file in pairs(counts) do
        files[#files + 1] = file
    end
    for file in pairs(allowed) do
        if counts[file] == nil then
            files[#files + 1] = file
        end
    end
    table.sort(files, byte_less_text)
    for _, file in ipairs(files) do
        local now, before = counts[file] or 0, allowed[file]
        if before == nil then
            problems[#problems + 1] = string.format("%s uses the word %d time(s) and is not in the allowlist", file, now)
        elseif now > before then
            problems[#problems + 1] = string.format("%s grew from %d to %d use(s) of the word", file, before, now)
        elseif now == 0 then
            problems[#problems + 1] = string.format("%s no longer uses the word: remove its allowlist entry", file)
        elseif now < before then
            shrunk[#shrunk + 1] = string.format("%s shrank from %d to %d", file, before, now)
        end
    end
    return problems, shrunk
end

function file_count(counts)
    local files = 0
    for _ in pairs(counts) do
        files = files + 1
    end
    return files
end

function use_count(counts)
    local uses = 0
    for _, count in pairs(counts) do
        uses = uses + count
    end
    return uses
end

function scan(root)
    local counts = {}
    for _, pattern in ipairs(SCANNED) do
        for _, file in ipairs(os.files(path.join(root, pattern[1], pattern[2]))) do
            local text = io.readfile(file)
            local count = count_word(text)
            if count > 0 then
                counts[path.relative(file, root)] = count
            end
        end
    end
    return counts
end

function self_test()
    local checks, failures = 0, 0
    local function check(condition, description)
        checks = checks + 1
        if not condition then
            failures = failures + 1
            print("FAIL " .. description)
        end
    end

    check(count_word("localizedFallback sendFallback FALLBACK fallbackUrl") == 4, "every case of the word counts")
    check(count_word("no such word here") == 0, "text without the word counts zero")
    check(count_word("fallbacks: 2 fallback") == 2, "plural and repeated uses count")

    local problems = evaluate({["src/A.m"] = 1}, {})
    check(#problems == 1 and problems[1]:find("not in the allowlist", 1, true) ~= nil, "a new file with the word is refused")

    problems = evaluate({["src/A.m"] = 2}, {["src/A.m"] = 1})
    check(#problems == 1 and problems[1]:find("grew", 1, true) ~= nil, "a listed file that grows is refused")

    local shrunk
    problems, shrunk = evaluate({["src/A.m"] = 1}, {["src/A.m"] = 2})
    check(#problems == 0 and #shrunk == 1, "a listed file that shrinks is reported for the allowlist to follow")

    problems = evaluate({}, {["src/A.m"] = 1})
    check(#problems == 1 and problems[1]:find("no longer uses", 1, true) ~= nil, "a stale entry is refused")

    problems = evaluate({["src/A.m"] = 1}, {["src/A.m"] = 1})
    check(#problems == 0, "a listed file at its recorded count passes")

    local text = format_allowlist({["src/B.m"] = 3, ["src/A.m"] = 1})
    check(text == "1 src/A.m\n3 src/B.m\n", "the allowlist is written sorted by path")
    local parsed = parse_allowlist(text)
    check(parsed["src/A.m"] == 1 and parsed["src/B.m"] == 3, "the allowlist reads back what it wrote")

    print(string.format("nofallback self-test: %d check(s), %d failure(s)", checks, failures))
    return failures
end

function main(...)
    local mode = ({...})[1] or "--check"
    local root = path.absolute(".")
    if mode == "--self-test" then
        if self_test() > 0 then
            raise("%s", "nofallback self-test failed")
        end
        return
    end
    local counts = scan(root)
    local allowlist_path = path.join(root, ALLOWLIST)
    if mode == "--adopt" then
        io.writefile(allowlist_path, format_allowlist(counts))
        print(string.format("adopted %d file(s) with %d use(s) of the word", file_count(counts), use_count(counts)))
        return
    end
    local allowed = parse_allowlist(io.readfile(allowlist_path))
    local problems, shrunk = evaluate(counts, allowed)
    if mode == "--write" then
        if #problems > 0 then
            for _, problem in ipairs(problems) do
                print(problem)
            end
            raise("%s", "allowlist not written: resolve the problems above first")
        end
        io.writefile(allowlist_path, format_allowlist(counts))
        print(string.format("allowlist written: %d file(s)", #shrunk))
        return
    end
    for _, line in ipairs(shrunk) do
        print("shrunk: " .. line)
    end
    for _, problem in ipairs(problems) do
        print("problem: " .. problem)
    end
    if #problems > 0 then
        raise("%s", string.format("%d problem(s) with the word fallback", #problems))
    end
    print(string.format("nofallback: %d file(s), %d use(s) of the word, all in the allowlist", file_count(counts), use_count(counts)))
end
