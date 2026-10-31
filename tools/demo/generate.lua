local REAL_BUNDLE = "com%.kern0x1b%.telegram"
local DEMO_BUNDLE = "com.kern0x1b.telegram.demo"

local function scenario_files(projectdir)
    local files = os.files(path.join(projectdir, "demo", "scenario", "*.jsonl"))
    table.sort(files)
    return files
end

local function objc_string(line)
    return '@"' .. line:gsub("\\", "\\\\"):gsub('"', '\\"') .. '"'
end

local function lines_of(text)
    local lines = {}
    for line in text:gmatch("[^\n]+") do
        table.insert(lines, line)
    end
    return lines
end

local function scenario_source(projectdir)
    local out = {
        "#import <Foundation/Foundation.h>",
        "",
        "NSArray<NSString *> *TGDemoScenarioLines(NSString *name) {",
    }
    for _, file in ipairs(scenario_files(projectdir)) do
        local name = (path.basename(file):gsub("%.jsonl$", ""))
        out[#out + 1] = '    if ([name isEqualToString:@"' .. name .. '"]) {'
        out[#out + 1] = "        return @["
        for _, line in ipairs(lines_of(io.readfile(file))) do
            out[#out + 1] = "            " .. objc_string(line) .. ","
        end
        out[#out + 1] = "        ];"
        out[#out + 1] = "    }"
    end
    out[#out + 1] = "    return nil;"
    out[#out + 1] = "}"
    return table.concat(out, "\n") .. "\n"
end

local function entitlements_source(projectdir)
    local text = io.readfile(path.join(projectdir, "src", "Resources", "entitlements.plist"))
    return (text:gsub(REAL_BUNDLE, DEMO_BUNDLE))
end

local function write_if_changed(file, content)
    if not (os.isfile(file) and io.readfile(file) == content) then
        io.writefile(file, content)
    end
end

function generate(projectdir, outdir)
    os.mkdir(outdir)
    write_if_changed(path.join(outdir, "TGDemoScenario.m"), scenario_source(projectdir))
    write_if_changed(path.join(outdir, "entitlements.plist"), entitlements_source(projectdir))
end
