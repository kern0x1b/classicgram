import("core.base.json")
import("core.base.process")

local ROOT = path.absolute(path.join(os.scriptdir(), ".."))
local CONFIG_HEADER = path.join(ROOT, "src", "Resources", "Config", "tg_config.h")
local CONFIG_EXAMPLE = CONFIG_HEADER .. ".example"
local USAGE = "usage: lint-header-standalone.lua --compile-commands PATH [--full|--changed|HEADER...]"
local REFUSAL = "commit refused: a header above only compiles because whatever includes it first imports something it needs - add the missing #import to the header itself"

local function is_source_header(file)
    return file:sub(1, 4) == "src/" and file:sub(-2) == ".h"
end

local function lines(text)
    local out = {}
    for line in text:gmatch("[^\n]+") do
        out[#out + 1] = line
    end
    return out
end

local function index_of(list, value)
    for i, item in ipairs(list) do
        if item == value then
            return i
        end
    end
    return nil
end

local function shell_words(text)
    local words, word, quote = {}, nil, nil
    for c in text:gmatch(".") do
        if quote then
            if c == quote then
                quote = nil
            else
                word = (word or "") .. c
            end
        elseif c == "'" or c == '"' then
            quote = c
            word = word or ""
        elseif c:match("%s") then
            if word then
                words[#words + 1] = word
                word = nil
            end
        else
            word = (word or "") .. c
        end
    end
    if word then
        words[#words + 1] = word
    end
    return words
end

local function parse_commands(commands_path)
    local wanted = {{".m", "objc"}, {".mm", "objcxx"}}
    local found, order = {}, {}
    for _, entry in ipairs(json.decode(io.readfile(commands_path))) do
        local file = entry.file or ""
        local words = (entry.arguments and #entry.arguments > 0) and entry.arguments or shell_words(entry.command or "")
        local flag = index_of(words, "-c")
        if flag and ("/" .. file):find("/src/", 1, true) then
            local language
            for _, pair in ipairs(wanted) do
                if not language and file:sub(-#pair[1]) == pair[1] then
                    language = pair[2]
                end
            end
            if language and not found[language] then
                local flags, skip = {}, false
                for w = 2, #words do
                    local word = words[w]
                    if skip then
                        skip = false
                    elseif word == "-o" or word == "-c" or word == "-MF" or word == "-MT" or word == "-MQ" then
                        skip = true
                    elseif word ~= "-MD" and word ~= "-MMD" and word ~= file then
                        flags[#flags + 1] = word
                    end
                end
                found[language] = {compiler = words[1], flags = flags}
                order[#order + 1] = language
                if #order == #wanted then
                    break
                end
            end
        end
    end
    local missing = {}
    for _, pair in ipairs(wanted) do
        if not found[pair[2]] then
            missing[#missing + 1] = pair[2]
        end
    end
    if #missing > 0 then
        return nil, "lint-header-standalone: the compile commands hold no " .. table.concat(missing, " or ") .. " source"
    end
    return {compiler = found[order[#order]].compiler, objc = found.objc.flags, objcxx = found.objcxx.flags}
end

local function header_language(header)
    local base = header:sub(1, -3)
    if os.isfile(base .. ".mm") and not os.isfile(base .. ".m") then
        return "objective-c++-header", "objcxx"
    end
    return "objective-c-header", "objc"
end

local function run_pool(headers, parallel, clang, flags, work)
    local running, next_job = {}, 1
    local function start(slot)
        local header = headers[slot]
        local language, flavour = header_language(header)
        local args = {"-x", language, "-fsyntax-only"}
        for _, flag in ipairs(flags[flavour]) do
            args[#args + 1] = flag
        end
        args[#args + 1] = header
        local log = path.join(work, "logs", slot .. ".log")
        running[#running + 1] = {slot = slot, header = header, log = log,
            proc = process.openv(clang, args, {stdout = log, stderr = log})}
    end
    while next_job <= #headers or #running > 0 do
        while #running < parallel and next_job <= #headers do
            start(next_job)
            next_job = next_job + 1
        end
        local still = {}
        for _, job in ipairs(running) do
            local result, code = job.proc:wait(20)
            if result == 0 then
                still[#still + 1] = job
            else
                job.proc:close()
                if code ~= 0 then
                    local output = io.readfile(job.log):gsub("\n+$", "")
                    io.writefile(path.join(work, "fails", job.slot .. ".txt"),
                        "FAIL\t" .. job.header .. "\n" .. output .. "\n")
                end
                os.rm(job.log)
            end
        end
        running = still
    end
end

local function check(args, state)
    os.cd(ROOT)
    local mode, given, commands_arg = "full", {}, nil
    local i = 1
    while i <= #args do
        local arg = args[i]
        if arg == "--full" then
            mode = "full"
        elseif arg == "--changed" then
            mode = "changed"
        elseif arg == "--compile-commands" then
            if i + 1 > #args then
                io.stderr:write(USAGE .. "\n")
                return 2
            end
            commands_arg = args[i + 1]
            i = i + 1
        elseif arg:sub(1, 1) == "-" then
            io.stderr:write(USAGE .. "\n")
            return 2
        else
            mode = "given"
            given[#given + 1] = arg
        end
        i = i + 1
    end
    if not commands_arg then
        io.stderr:write(USAGE .. "\n")
        return 2
    end

    local commands_path = path.absolute(commands_arg)
    if not os.isfile(commands_path) then
        io.stderr:write("lint-header-standalone: " .. commands_arg .. " is missing: run the compile-commands check (xmake compile-commands -P . -o " .. commands_arg .. " Telegram) first\n")
        return 1
    end

    state.work = path.join(os.tmpdir(), "lint-header-standalone-" .. os.time() .. "-" .. math.random(100000, 999999))
    os.mkdir(path.join(state.work, "logs"))
    os.mkdir(path.join(state.work, "fails"))

    local commands, message = parse_commands(commands_path)
    if not commands then
        io.stderr:write(message .. "\n")
        return 1
    end

    local headers = {}
    if mode == "given" then
        for _, file in ipairs(given) do
            if is_source_header(file) then
                headers[#headers + 1] = file
            end
        end
        if #headers == 0 then
            print("lint-header-standalone: no headers under src/ given, nothing to check.")
            return 0
        end
    elseif mode == "changed" then
        for _, file in ipairs(lines(os.iorunv("git", {"diff", "--cached", "--name-only", "--diff-filter=ACMR"}))) do
            if is_source_header(file) then
                headers[#headers + 1] = file
            end
        end
        if #headers == 0 then
            print("lint-header-standalone: no staged headers under src/, nothing to check.")
            return 0
        end
    else
        headers = lines(os.iorunv("git", {"ls-files", "src/*.h"}))
        table.sort(headers)
    end

    if index_of(headers, "src/Resources/Config/api_id.h") and not os.isfile(CONFIG_HEADER) then
        print("lint-header-standalone: src/Resources/Config/tg_config.h is git-ignored and not present in this checkout.")
        print("lint-header-standalone: src/Resources/Config/api_id.h #includes it and cannot stand alone without it, so a placeholder is being copied from tg_config.h.example for the duration of this check.")
        os.cp(CONFIG_EXAMPLE, CONFIG_HEADER)
        state.synthesized = true
    end

    local parallel = os.cpuinfo().ncpu or 4
    local started = os.time()
    run_pool(headers, parallel, commands.compiler, {objc = commands.objc, objcxx = commands.objcxx}, state.work)
    local elapsed = os.time() - started

    local failures = os.files(path.join(state.work, "fails", "*.txt"))
    local names = {}
    for _, file in ipairs(failures) do
        names[#names + 1] = path.filename(file)
    end
    table.sort(names)

    print(string.format("lint-header-standalone: checked %d header(s) in %ds (mode: %s, %d parallel jobs, flags of the xmake compile commands)",
        #headers, elapsed, mode, parallel))

    if #names > 0 then
        print("")
        print(string.format("lint-header-standalone: %d header(s) do not compile standalone:", #names))
        print("")
        for _, name in ipairs(names) do
            io.write(io.readfile(path.join(state.work, "fails", name)))
        end
        print(REFUSAL)
        return 1
    end
    return 0
end

function main(...)
    local args = {...}
    local state = {}
    local status = 1
    try { function()
        status = check(args, state)
    end, catch { function(errors)
        io.stderr:write(tostring(errors) .. "\n")
    end } }
    if state.work and os.isdir(state.work) then
        os.rm(state.work)
    end
    if state.synthesized then
        os.rm(CONFIG_HEADER)
        print("lint-header-standalone: removed the placeholder src/Resources/Config/tg_config.h that this run synthesized.")
    end
    os.exit(status)
end
