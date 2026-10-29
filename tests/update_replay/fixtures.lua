local FIXTURE_IMPORTS = {
    "#import <Foundation/Foundation.h>",
    "#import \"tg_update_replay_harness.h\"",
}

local function split_lines(text)
    local out = {}
    for line in (text .. "\n"):gmatch("(.-)\n") do
        out[#out + 1] = line
    end
    return out
end

local function objc_literal(line)
    local escaped = line:gsub("\\", "\\\\"):gsub("\"", "\\\"")
    return "        @\"" .. escaped .. "\","
end

local function fixture_names(projectdir)
    local names = {}
    for _, file in ipairs(os.files(path.join(projectdir, "tests", "update_replay", "fixtures", "*.jsonl"))) do
        names[#names + 1] = (path.basename(file):gsub("%.jsonl$", ""))
    end
    table.sort(names)
    return names
end

local function camel(name)
    return (name:gsub("(%a)(%w*)", function(first, rest) return first:upper() .. rest end):gsub("_", ""))
end

local function fixture_source(projectdir)
    local names = fixture_names(projectdir)
    local out = {}
    for _, line in ipairs(FIXTURE_IMPORTS) do
        out[#out + 1] = line
    end
    out[#out + 1] = ""
    for _, name in ipairs(names) do
        local lines = split_lines(io.readfile(path.join(projectdir, "tests", "update_replay", "fixtures", name .. ".jsonl")))
        out[#out + 1] = "static NSArray<NSString *> *TGReplayFixtureLines" .. camel(name) .. "(void) {"
        out[#out + 1] = "    return @["
        for _, line in ipairs(lines) do
            if line ~= "" then
                out[#out + 1] = objc_literal(line)
            end
        end
        out[#out + 1] = "    ];"
        out[#out + 1] = "}"
        out[#out + 1] = ""
    end
    out[#out + 1] = "NSArray<NSString *> *TGReplayFixture(NSString *name) {"
    for _, name in ipairs(names) do
        out[#out + 1] = "    if ([name isEqualToString:@\"" .. name .. "\"])"
        out[#out + 1] = "        return TGReplayFixtureLines" .. camel(name) .. "();"
    end
    out[#out + 1] = "    return nil;"
    out[#out + 1] = "}"
    return table.concat(out, "\n") .. "\n"
end

function generate(projectdir, outdir)
    os.mkdir(outdir)
    local file = path.join(outdir, "TGReplayFixtures.m")
    local content = fixture_source(projectdir)
    if not (os.isfile(file) and io.readfile(file) == content) then
        io.writefile(file, content)
    end
end
