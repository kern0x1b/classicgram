local catalogue = import("catalogue", {rootdir = os.scriptdir()})
local specifiers = import("specifiers", {rootdir = os.scriptdir()})
local strings_file = import("strings_file", {rootdir = os.scriptdir()})

local LOCALIZATION = path.join("src", "Resources", "Localization")
local ENGLISH = path.join(LOCALIZATION, "en.lproj", "Localizable.strings")
local SCREENS = path.join("screens", "**.lua")

local function objc_string(text)
    local escaped = text:gsub('["\\]', function (character)
        return "\\" .. character
    end)
    return '@"' .. escaped .. '"'
end

local function signature(info)
    local parts = {}
    for index, ctype in ipairs(info.types) do
        local separator = ctype:sub(-1) == "*" and "" or " "
        parts[index] = ctype .. separator .. "arg" .. index
    end
    if #parts == 0 then
        return "void"
    end
    return table.concat(parts, ", ")
end

local function argument_list(info)
    local names = {}
    for index = 1, #info.types do
        names[index] = "arg" .. index
    end
    return table.concat(names, ", ")
end

local function accessor(key, info)
    local literal = objc_string(key)
    if info.kind == "plural" then
        return string.format("static inline NSString *%s(NSInteger count) {\n\treturn TGLocalizedPlural(%s, count);\n}\n",
            info.name, literal)
    end
    if info.kind == "plain" then
        return string.format("static inline NSString *%s(void) {\n\treturn TGLocalizedString(%s);\n}\n",
            info.name, literal)
    end
    if #info.types == 0 then
        return string.format("static inline NSString *%s(void) {\n\treturn TGLocalizedLiteralPercent(TGLocalizedString(%s));\n}\n",
            info.name, literal)
    end
    local arguments = argument_list(info)
    return string.format("static inline NSString *%s(%s) {\n\treturn [NSString stringWithFormat:TGLocalizedString(%s), %s];\n}\n",
        info.name, signature(info), literal, arguments)
end

function render_header(cat)
    local parts = {'#import "TGLocalization.h"\n'}
    for _, key in ipairs(cat.keys) do
        local info = cat.by_key[key]
        if info.name then
            parts[#parts + 1] = accessor(key, info)
        end
        if info.format_name then
            parts[#parts + 1] = string.format("static inline NSString *%s(void) {\n\treturn TGLocalizedString(%s);\n}\n",
                info.format_name, objc_string(key))
        end
    end
    return table.concat(parts, "\n")
end

local function sorted_types(types)
    local copy = {}
    for index, ctype in ipairs(types) do
        copy[index] = ctype
    end
    table.sort(copy)
    return table.concat(copy, "|")
end

function check_translation(cat, language, parsed)
    local problems = {}
    local function problem(key, message)
        problems[#problems + 1] = string.format("%s %s: %s", language, key, message)
    end
    local present = {}
    for _, entry in ipairs(parsed.entries) do
        present[entry.key] = true
        local info = cat.by_key[entry.key]
        if not info then
            problem(entry.key, "is not a key of the English table")
        elseif info.kind == "format" then
            local specs, reason = specifiers.parse(entry.value)
            local types = nil
            if not specs then
                problem(entry.key, reason)
            else
                local argument_problem
                types, argument_problem = specifiers.arguments(specs)
                if not types then
                    problem(entry.key, argument_problem)
                end
            end
            if types and sorted_types(types) ~= sorted_types(info.types) then
                problem(entry.key, string.format("takes %d argument(s) where English takes %d",
                    #types, #info.types))
            end
        elseif info.kind == "member" then
            local specs, reason = specifiers.parse(entry.value)
            if not specs or not specifiers.counts_only(specs) then
                problem(entry.key, "a plural form may only hold the count" .. (reason and (": " .. reason) or ""))
            end
        end
    end
    for _, key in ipairs(cat.keys) do
        if cat.values[key] ~= nil and not present[key] then
            problem(key, "is missing")
        end
    end
    return problems
end

local function listing(keys)
    if #keys == 0 then
        return ""
    end
    return table.concat(keys, "\n") .. "\n"
end

function untranslated_listing(cat, parsed)
    local keys = {}
    for _, key in ipairs(cat.keys) do
        if cat.values[key] ~= nil and parsed.values[key] == cat.values[key] then
            keys[#keys + 1] = key
        end
    end
    return listing(keys)
end

function screen_key_problems(root, cat)
    local problems = {}
    for _, file in ipairs(os.files(path.join(root, SCREENS))) do
        local text = strings_file.read(file)
        for key in text:gmatch('key%s*=%s*"([^"]+)"') do
            if cat.values[key] == nil then
                problems[#problems + 1] = string.format("%s: key '%s' is not in en.lproj",
                    path.relative(file, root), key)
            end
        end
    end
    return problems
end

function build(root)
    local english = strings_file.parse(strings_file.read(path.join(root, ENGLISH)), ENGLISH)
    local cat = catalogue.build(english)
    local problems = cat.problems
    local languages = {}
    for _, directory in ipairs(os.dirs(path.join(root, LOCALIZATION, "*.lproj"))) do
        local code = path.basename(directory)
        if code ~= "en" then
            local file = path.join(directory, "Localizable.strings")
            local translated = strings_file.parse(strings_file.read(file), file)
            languages[#languages + 1] = {name = code, keys = #translated.entries}
            for _, found in ipairs(check_translation(cat, code, translated)) do
                problems[#problems + 1] = found
            end
            local listed = path.join(root, LOCALIZATION, "untranslated." .. code .. ".txt")
            local expected = untranslated_listing(cat, translated)
            local actual = os.isfile(listed) and io.readfile(listed) or nil
            if actual ~= expected then
                problems[#problems + 1] = string.format("%s: untranslated.%s.txt does not list the keys whose text is English; run xmake lua tools/strings/complete.lua",
                    code, code)
            end
        end
    end
    for _, found in ipairs(screen_key_problems(root, cat)) do
        problems[#problems + 1] = found
    end
    table.sort(languages, function (a, b) return a.name < b.name end)
    return {
        catalogue = cat,
        languages = languages,
        problems = problems,
        header = render_header(cat),
    }
end

local function write_if_changed(file, content)
    if os.isfile(file) and io.readfile(file) == content then
        return false
    end
    io.writefile(file, content)
    return true
end

function generate(root, out_dir)
    local result = build(root)
    if #result.problems > 0 then
        raise("%s", "the strings tables do not agree:\n  " .. table.concat(result.problems, "\n  "))
    end
    os.mkdir(out_dir)
    local outputs = {["TGStrings.h"] = result.header}
    local written = 0
    for name, content in pairs(outputs) do
        if write_if_changed(path.join(out_dir, name), content) then
            written = written + 1
        end
    end
    for _, existing in ipairs(os.files(path.join(out_dir, "*"))) do
        if not outputs[path.filename(existing)] then
            os.rm(existing)
        end
    end
    return {
        keys = #result.catalogue.keys,
        languages = result.languages,
        written = written,
    }
end

function main(out_dir)
    local root = path.absolute(path.join(os.scriptdir(), "..", ".."))
    local target = path.absolute(out_dir or path.join(root, "build", "generated", "strings"))
    local result = generate(root, target)
    print(string.format("generated strings for %d key(s) into %s (%d file(s) written)",
        result.keys, target, result.written))
    for _, language in ipairs(result.languages) do
        print(string.format("  %s: %d of %d key(s) in the table", language.name, language.keys, result.keys))
    end
end
