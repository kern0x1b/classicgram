local KNOWN_CRASHES = {
}

local function fixture_names(projectdir)
    local names = {}
    for _, file in ipairs(os.files(path.join(projectdir, "tests", "chat_rows", "fixtures", "*.json"))) do
        names[#names + 1] = (path.basename(file):gsub("%.json$", ""))
    end
    table.sort(names)
    return names
end

local function compact(text)
    local out = {}
    for line in (text .. "\n"):gmatch("(.-)\n") do
        out[#out + 1] = line:gsub("^%s+", ""):gsub("%s+$", "")
    end
    return table.concat(out)
end

local function objc_literal(text)
    local escaped = text:gsub("\\", "\\\\"):gsub("\"", "\\\"")
    return "@\"" .. escaped .. "\""
end

local function emit_table(out, array_name, entries)
    if #entries == 0 then
        out[#out + 1] = "const TGTestCaseEntry " .. array_name .. "[1] = {{NULL, NULL}};"
    else
        out[#out + 1] = "const TGTestCaseEntry " .. array_name .. "[] = {"
        for _, entry in ipairs(entries) do
            out[#out + 1] = "    " .. entry
        end
        out[#out + 1] = "};"
    end
end

local function fixture_source(projectdir)
    local names = fixture_names(projectdir)
    local out = {
        "#import <Foundation/Foundation.h>",
        "#import \"tg_chat_rows_tests.h\"",
        "",
    }
    local regular, known = {}, {}
    for _, name in ipairs(names) do
        out[#out + 1] = "static TGTestOutcome TGChatRowsCase_" .. name .. "(void) {"
        out[#out + 1] = "    return TGChatRowsRunFixture(@\"" .. name .. "\");"
        out[#out + 1] = "}"
        out[#out + 1] = ""
        if KNOWN_CRASHES[name] then
            known[#known + 1] = "{\"known_crash_chat_rows_" .. name .. "\", TGChatRowsCase_" .. name .. "},"
        else
            regular[#regular + 1] = "{\"chat_rows_" .. name .. "\", TGChatRowsCase_" .. name .. "},"
        end
    end
    emit_table(out, "TGChatRowsCases", regular)
    out[#out + 1] = "const size_t TGChatRowsCaseCount = " .. (#regular > 0 and "sizeof(TGChatRowsCases) / sizeof(TGChatRowsCases[0])" or "0") .. ";"
    out[#out + 1] = ""
    emit_table(out, "TGChatRowsKnownCrashCases", known)
    out[#out + 1] = "const size_t TGChatRowsKnownCrashCaseCount = " .. (#known > 0 and "sizeof(TGChatRowsKnownCrashCases) / sizeof(TGChatRowsKnownCrashCases[0])" or "0") .. ";"
    out[#out + 1] = ""
    out[#out + 1] = "NSString *TGChatRowsFixtureJSON(NSString *name) {"
    for _, name in ipairs(names) do
        local text = io.readfile(path.join(projectdir, "tests", "chat_rows", "fixtures", name .. ".json"))
        out[#out + 1] = "    if ([name isEqualToString:@\"" .. name .. "\"])"
        out[#out + 1] = "        return " .. objc_literal(compact(text)) .. ";"
    end
    out[#out + 1] = "    return nil;"
    out[#out + 1] = "}"
    return table.concat(out, "\n") .. "\n"
end

function generate(projectdir, outdir)
    os.mkdir(outdir)
    local file = path.join(outdir, "TGChatRowsFixtures.m")
    local content = fixture_source(projectdir)
    if not (os.isfile(file) and io.readfile(file) == content) then
        io.writefile(file, content)
    end
end
