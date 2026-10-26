local GENERATED = "build/generated/tdlib"
local OUT = "build/generated/coverage"
local COVERED_DIRS = {"src/Wire/Flatten"}

local function read_lines(file)
    local lines = {}
    for line in (io.readfile(file) .. "\n"):gmatch("([^\n]*)\n") do
        table.insert(lines, line)
    end
    return lines
end

local function pin(root)
    return io.readfile(path.join(root, "tdlib", "PIN")):match("^([^\n]+)")
end

local function variants(root)
    local found = {}
    for _, file in ipairs(os.files(path.join(root, GENERATED, "*.h"))) do
        local lines = read_lines(file)
        for index, line in ipairs(lines) do
            local kind = line:match("^typedef NS_ENUM%(NSInteger, (TD%w+Kind)%) {$")
            if kind then
                for next_index = index + 1, #lines do
                    if lines[next_index]:match("^};") then
                        break
                    end
                    local member = lines[next_index]:match("^\t([%w_]+)")
                    if member and member ~= kind .. "Unknown" then
                        table.insert(found, member)
                    end
                end
            end
        end
    end
    table.sort(found)
    return found
end

local function mentioned(root)
    local tokens = {}
    for _, dir in ipairs(COVERED_DIRS) do
        for _, pattern in ipairs({"*.m", "*.h"}) do
            for _, file in ipairs(os.files(path.join(root, dir, pattern))) do
                for token in io.readfile(file):gmatch("[%w_]+") do
                    tokens[token] = true
                end
            end
        end
    end
    return tokens
end

local function known(root)
    local file = path.join(root, "tdlib", "KNOWN")
    if not os.isfile(file) then
        error("tdlib/KNOWN is missing; run xmake lua tools/tdlib/variants.lua known")
    end
    local names = {}
    for index, line in ipairs(read_lines(file)) do
        if index > 1 and line ~= "" then
            names[line] = true
        end
    end
    return names
end

local function write_array(lines, name, items)
    table.insert(lines, "static const char *const " .. name .. "[] = {")
    for _, item in ipairs(items) do
        table.insert(lines, '    "' .. item .. '",')
    end
    table.insert(lines, "    NULL")
    table.insert(lines, "};")
end

function generate(root)
    local list = variants(root)
    local names = known(root)
    local tokens = mentioned(root)
    local unmentioned, added = {}, {}
    for _, name in ipairs(list) do
        if not tokens[name] then
            table.insert(unmentioned, name)
            if not names[name] then
                table.insert(added, name)
            end
        end
    end
    os.mkdir(path.join(root, OUT))
    local lines = {
        string.format("#define TG_VARIANT_TOTAL %d", #list),
        string.format("#define TG_VARIANT_UNMENTIONED_COUNT %d", #unmentioned),
        string.format("#define TG_VARIANT_ADDED_COUNT %d", #added),
    }
    write_array(lines, "TGVariantAdded", added)
    io.writefile(path.join(root, OUT, "TGVariantCoverage.inc"), table.concat(lines, "\n") .. "\n")
    io.writefile(path.join(root, OUT, "unmentioned.txt"), table.concat(unmentioned, "\n") .. "\n")
    return {total = #list, unmentioned = #unmentioned, added = #added}
end

function main(mode, root)
    root = root or os.curdir()
    if mode == "known" then
        local list = variants(root)
        local lines = {"pin " .. pin(root)}
        for _, name in ipairs(list) do
            table.insert(lines, name)
        end
        io.writefile(path.join(root, "tdlib", "KNOWN"), table.concat(lines, "\n") .. "\n")
        print(string.format("wrote tdlib/KNOWN: %d variants at pin %s", #list, pin(root)))
        return
    end
    local result = generate(root)
    print(string.format("variants %d, not named in %s: %d, added since the pin: %d",
        result.total, table.concat(COVERED_DIRS, ", "), result.unmentioned, result.added))
end
