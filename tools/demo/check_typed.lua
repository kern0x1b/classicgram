local ROOT = path.join(os.scriptdir(), "..", "..")
local PATTERN = '@"@type"%s*:'

local function literal_sites(name, text)
    local found = {}
    local number = 0
    for line in (text .. "\n"):gmatch("(.-)\n") do
        number = number + 1
        if line:find(PATTERN) then
            found[#found + 1] = string.format("%s:%d builds a TDLib object literal; use its TGDemoTD_ builder", name, number)
        end
    end
    return found
end

local failures = {}
local files = {}
for _, pattern in ipairs({"*.m", "*.h"}) do
    for _, file in ipairs(os.files(path.join(ROOT, "demo", "mock", pattern))) do
        files[#files + 1] = file
    end
end
table.sort(files)
for _, file in ipairs(files) do
    for _, message in ipairs(literal_sites(path.filename(file), io.readfile(file))) do
        failures[#failures + 1] = message
    end
end

local planted = literal_sites("planted.m", 'return @{@"@type": @"ok"};\nNSString *kind = type[@"@type"];\n')
if #planted ~= 1 then
    failures[#failures + 1] = string.format("the lint self-test found %d of 1 planted literal", #planted)
end

if #failures > 0 then
    for _, message in ipairs(failures) do
        print("demo typed check: " .. message)
    end
    os.exit(1)
end

print(string.format("demo typed check: %d mock sources build every TDLib object through a builder", #files))
