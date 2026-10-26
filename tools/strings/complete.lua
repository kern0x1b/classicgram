local catalogue = import("catalogue", {rootdir = os.scriptdir()})
local generate = import("generate", {rootdir = os.scriptdir()})
local strings_file = import("strings_file", {rootdir = os.scriptdir()})

local LOCALIZATION = path.join("src", "Resources", "Localization")
local ENGLISH = path.join(LOCALIZATION, "en.lproj", "Localizable.strings")
local ESCAPES = {['"'] = '\\"', ["\n"] = "\\n", ["\t"] = "\\t", ["\r"] = "\\r"}

local function quoted(text)
    return '"' .. text:gsub('["\n\t\r]', ESCAPES) .. '"'
end

function complete(root)
    local english_file = path.join(root, ENGLISH)
    local english = strings_file.parse(strings_file.read(english_file), english_file)
    local cat = catalogue.build(english)
    local summary = {}
    for _, directory in ipairs(os.dirs(path.join(root, LOCALIZATION, "*.lproj"))) do
        local code = path.basename(directory):gsub("%.lproj$", "")
        if code ~= "en" then
            local file = path.join(directory, "Localizable.strings")
            local text = strings_file.read(file)
            local translated = strings_file.parse(text, file)
            local added = {}
            for _, entry in ipairs(english.entries) do
                if translated.values[entry.key] == nil then
                    added[#added + 1] = quoted(entry.key) .. " = " .. quoted(entry.value) .. ";"
                end
            end
            if #added > 0 then
                if text:sub(-1) ~= "\n" then
                    text = text .. "\n"
                end
                io.writefile(file, text .. table.concat(added, "\n") .. "\n")
            end
            local complete_table = strings_file.parse(strings_file.read(file), file)
            local listing = generate.untranslated_listing(cat, complete_table)
            io.writefile(path.join(root, LOCALIZATION, "untranslated." .. code .. ".txt"), listing)
            local untranslated = 0
            for _ in listing:gmatch("\n") do
                untranslated = untranslated + 1
            end
            summary[#summary + 1] = string.format("%s: %d key(s) added, %d untranslated", code, #added, untranslated)
        end
    end
    return summary
end

function main()
    local root = path.absolute(path.join(os.scriptdir(), "..", ".."))
    for _, line in ipairs(complete(root)) do
        print(line)
    end
end
