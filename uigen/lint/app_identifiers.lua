local ROOT = path.absolute(path.join(os.scriptdir(), "..", ".."))
local EXEMPT = "uigen/lint/app_identifiers.lua"

function names_app(word)
    if word == "TG" or word == "TD" then
        return true
    end
    if word:find("TG[%u%d_]") or word:find("TD[%u%d_]") then
        return true
    end
    local lower = word:lower()
    return lower:find("telegram", 1, true) ~= nil or lower:find("tdjson", 1, true) ~= nil
end

function offences(name, text)
    local found = {}
    local number = 0
    for line in (text .. "\n"):gmatch("([^\n]*)\n") do
        number = number + 1
        for word in line:gmatch("[%a_][%w_]*") do
            if names_app(word) then
                table.insert(found, name .. ":" .. number .. ": '" .. word .. "' names the app; uigen must not")
            end
        end
    end
    return found
end

function scan(root)
    local found = {}
    for _, pattern in ipairs({"**.h", "**.m", "**.lua"}) do
        local files = os.files(path.join(root, "uigen", pattern))
        table.sort(files)
        for _, file in ipairs(files) do
            local relative = path.relative(file, root)
            if relative ~= EXEMPT then
                for _, offence in ipairs(offences(relative, io.readfile(file))) do
                    table.insert(found, offence)
                end
            end
        end
    end
    return found
end

function self_test()
    local failures = 0
    local function expect(text, count, label)
        if #offences("case", text) ~= count then
            failures = failures + 1
            io.write("FAIL " .. label .. "\n")
        end
    end
    expect("UGTableScreen UIButton DEBUGGING kUGTable UGtable", 0, "neutral names pass")
    expect("TG", 1, "a bare TG is refused")
    expect("TD", 1, "a bare TD is refused")
    expect("TGTableScreen", 1, "a TG prefixed class is refused")
    expect("TDLib", 1, "a TD prefixed library is refused")
    expect("kTGTable", 1, "a TG inside a static name is refused")
    expect("Telegram", 1, "the word Telegram is refused")
    expect("tdjson", 1, "tdjson is refused")
    expect("TGA TGB", 2, "each offence on a line is counted")
    io.write(string.format("uigen app identifiers self-test: %d failure(s)\n", failures))
    return failures
end

function main(args)
    local found = scan(ROOT)
    for _, offence in ipairs(found) do
        io.write(offence .. "\n")
    end
    if #found > 0 then
        return 1
    end
    return 0
end

local arguments = {...}
if table.contains(arguments, "--self-test") then
    os.exit(self_test() == 0 and 0 or 1)
end
os.exit(main(arguments))
