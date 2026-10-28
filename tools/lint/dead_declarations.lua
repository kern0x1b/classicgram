import("tree", {rootdir = os.scriptdir()})
import("regex", {rootdir = os.scriptdir()})

local PROPERTY = [==[@property\s*\(([^)]*)\)\s*[\w\s\*<>,]+?\**(\w+)\s*;]==]
local METHOD = [==[^[-+]\s*\([\w\s\*<>]+\)\s*(\w+)\s*;$]==]
local SIGNATURE = [==[^[-+]\s*\([\w\s\*<>]+\)\s*(\w+)\s*[;{]?\s*$]==]
local GETTER = [==[getter\s*=\s*(\w+)]==]
local WORD = [==[[A-Za-z_]\w*]==]

local function strip(line)
    return (line:match("^%s*(.-)%s*$"))
end

local function count_words(text, counts)
    for _, word in ipairs(regex.findall(WORD, text, "")) do
        counts[word] = (counts[word] or 0) + 1
    end
end

local function count_of(counts, name)
    return counts[name] or 0
end

function main(args)
    local baseline_file = nil
    for index, arg in ipairs(args) do
        if arg == "--baseline" then
            baseline_file = args[index + 1]
        end
    end
    local known = tree.baseline(baseline_file)
    local words, generated, signatures = {}, {}, {}
    local declarations, methods = {}, {}
    count_words(tree.read(path.join(tree.root(), "tools", "screens", "emit.lua")), generated)
    for _, file in ipairs(tree.walk(tree.src(), tree.implementation_and_headers())) do
        local text = tree.read(file)
        count_words(text, words)
        local lines = tree.split(text)
        for _, line in ipairs(lines) do
            local signature = regex.match(SIGNATURE, strip(line), "")
            if signature then
                local name = regex.group(signature, 1)
                signatures[name] = (signatures[name] or 0) + 1
            end
        end
        if file:sub(-2) == ".h" then
            for number, line in ipairs(lines) do
                local text_line = strip(line)
                local property = regex.match(PROPERTY, text_line, "")
                if property then
                    local getter = regex.search(GETTER, regex.group(property, 1), "")
                    declarations[#declarations + 1] = {file, number, regex.group(property, 2),
                        getter and regex.group(getter, 1) or nil}
                else
                    local method = regex.match(METHOD, text_line, "")
                    if method then
                        methods[#methods + 1] = {file, number, regex.group(method, 1)}
                    end
                end
            end
        end
    end

    local dead = {}
    for _, declaration in ipairs(declarations) do
        local file, number, name, getter = declaration[1], declaration[2], declaration[3], declaration[4]
        local spellings = {name, "_" .. name, "set" .. name:sub(1, 1):upper() .. name:sub(2)}
        if getter then
            spellings[#spellings + 1] = getter
        end
        local uses = 0
        for _, spelling in ipairs(spellings) do
            uses = uses + count_of(words, spelling)
        end
        local relative = tree.relative(file)
        if uses <= 1 and not known[relative .. " " .. name] then
            dead[#dead + 1] = {relative, number, name}
        end
    end

    for _, method in ipairs(methods) do
        local file, number, name = method[1], method[2], method[3]
        if count_of(words, name) + count_of(generated, name) - count_of(signatures, name) <= 0 then
            local relative = tree.relative(file)
            if not known[relative .. " " .. name] then
                dead[#dead + 1] = {relative, number, name}
            end
        end
    end

    for _, entry in ipairs(dead) do
        print(string.format('[NEW] %s:%d declares "%s" and nothing ever calls, reads or writes it', entry[1], entry[2], entry[3]))
    end
    if #dead > 0 then
        print(string.format("lint-dead-declarations: %d declaration(s) nothing uses", #dead))
        return 1
    end
    print(string.format("lint-dead-declarations: every one of %d declared properties and %d argument-less methods is used", #declarations, #methods))
    return 0
end
