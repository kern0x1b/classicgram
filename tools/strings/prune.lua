local strings_file = import("strings_file", {rootdir = os.scriptdir()})

local LOCALIZATION = path.join("src", "Resources", "Localization")
local ENGLISH = path.join(LOCALIZATION, "en.lproj", "Localizable.strings")
local CUSTOM_KEYS = path.join("src", "Resources", "CustomKeys.txt")

local function lines_of(text)
    local lines = {}
    local start = 1
    while start <= #text do
        local finish = text:find("\n", start, true)
        if not finish then
            lines[#lines + 1] = text:sub(start)
            break
        end
        lines[#lines + 1] = text:sub(start, finish - 1)
        start = finish + 1
    end
    return lines
end

local function joined(lines)
    return table.concat(lines, "\n") .. (#lines > 0 and "\n" or "")
end

function prune_table(text, name, keep)
    local parsed = strings_file.parse(text, name)
    local lines = lines_of(text)
    local drop, removed = {}, {}
    for index, entry in ipairs(parsed.entries) do
        if not keep[entry.key] then
            removed[#removed + 1] = entry.key
            local following = parsed.entries[index + 1]
            local stop = following and following.line - 1 or #lines
            for line = entry.line, stop do
                drop[line] = true
            end
        end
    end
    local kept = {}
    for index, line in ipairs(lines) do
        if not drop[index] then
            kept[#kept + 1] = line
        end
    end
    local pruned = joined(kept)
    local verified = strings_file.parse(pruned, name)
    local expected = 0
    for _, entry in ipairs(parsed.entries) do
        if keep[entry.key] then
            expected = expected + 1
            if verified.values[entry.key] ~= entry.value then
                raise("%s", name .. ": pruning changed the value of " .. entry.key)
            end
        end
    end
    if #verified.entries ~= expected then
        raise("%s", name .. ": pruning changed the entries that stay")
    end
    return pruned, removed
end

function prune_listing(text, keep)
    local kept, removed = {}, {}
    for _, line in ipairs(lines_of(text)) do
        if line == "" or keep[line] then
            kept[#kept + 1] = line
        else
            removed[#removed + 1] = line
        end
    end
    return joined(kept), removed
end

function prune(root)
    local english_file = path.join(root, ENGLISH)
    local english = strings_file.parse(strings_file.read(english_file), english_file)
    local keep = {}
    for _, entry in ipairs(english.entries) do
        keep[entry.key] = true
    end
    local report = {}
    for _, directory in ipairs(os.dirs(path.join(root, LOCALIZATION, "*.lproj"))) do
        local code = path.basename(directory):gsub("%.lproj$", "")
        if code ~= "en" then
            local file = path.join(directory, "Localizable.strings")
            local pruned, removed = prune_table(strings_file.read(file), file, keep)
            if #removed > 0 then
                io.writefile(file, pruned)
                report[#report + 1] = string.format("%s: removed %d key(s): %s", code, #removed, table.concat(removed, ", "))
            end
            local listing = path.join(root, LOCALIZATION, "untranslated." .. code .. ".txt")
            if os.isfile(listing) then
                local pruned_listing, listed = prune_listing(io.readfile(listing), keep)
                if #listed > 0 then
                    io.writefile(listing, pruned_listing)
                    report[#report + 1] = string.format("untranslated.%s.txt: removed %d key(s): %s", code, #listed, table.concat(listed, ", "))
                end
            end
        end
    end
    local custom = path.join(root, CUSTOM_KEYS)
    local pruned_custom, custom_removed = prune_listing(io.readfile(custom), keep)
    if #custom_removed > 0 then
        io.writefile(custom, pruned_custom)
        report[#report + 1] = string.format("CustomKeys.txt: removed %d key(s): %s", #custom_removed, table.concat(custom_removed, ", "))
    end
    return report
end

function main()
    local root = path.absolute(path.join(os.scriptdir(), "..", ".."))
    local report = prune(root)
    if #report == 0 then
        print("prune: nothing to remove")
    end
    for _, line in ipairs(report) do
        print(line)
    end
end
