import("tree", {rootdir = os.scriptdir()})
import("regex", {rootdir = os.scriptdir()})
import("route_spec", {rootdir = path.join(os.scriptdir(), "..", "tdlib")})
import("dispatching", {rootdir = path.join(os.scriptdir(), "..", "tdlib")})

local PROPERTY = [==[@property\s*\(([^)]*)\)\s*[\w\s\*<>,]+?\**(\w+)\s*;]==]
local METHOD = [==[^[-+]\s*\([\w\s\*<>]+\)\s*(\w+)\s*;$]==]
local SIGNATURE = [==[^[-+]\s*\([\w\s\*<>]+\)\s*(\w+)\s*[;{]?\s*$]==]
local GETTER = [==[getter\s*=\s*(\w+)]==]
local WORD = [==[[A-Za-z_]\w*]==]

local function count_words(text, counts)
    for _, word in ipairs(regex.findall(WORD, text, "")) do counts[word] = (counts[word] or 0) + 1 end
end

function main(args)
    local known = tree.baseline(tree.option(args, "--baseline"))
    local words, generated, signatures = {}, {}, {}
    local declarations, methods = {}, {}
    count_words(tree.read(path.join(tree.root(), "tools", "screens", "emit.lua")), generated)
    count_words(dispatching.files(route_spec.spec())["TGUpdateDispatch.inc"], generated)
    for _, spec in ipairs(tree.walk(path.join(tree.root(), "screens"), {".tsx"})) do
        count_words(tree.read(spec), generated)
    end
    count_words(tree.read(path.join(tree.root(), "screens", "plugins.json")), generated)
    for _, file in ipairs(tree.walk(tree.src(), tree.implementation_and_headers())) do
        local text = tree.read(file)
        count_words(text, words)
        local header = file:sub(-2) == ".h"
        for number, line in ipairs(tree.split(text)) do
            local stripped = line:match("^%s*(.-)%s*$")
            local signature = regex.match(SIGNATURE, stripped, "")
            if signature then
                local name = regex.group(signature, 1)
                signatures[name] = (signatures[name] or 0) + 1
            end
            if header then
                local property = regex.match(PROPERTY, stripped, "")
                if property then
                    local getter = regex.search(GETTER, regex.group(property, 1), "")
                    declarations[#declarations + 1] = {file, number, regex.group(property, 2),
                        getter and regex.group(getter, 1) or nil}
                else
                    local method = regex.match(METHOD, stripped, "")
                    if method then methods[#methods + 1] = {file, number, regex.group(method, 1)} end
                end
            end
        end
    end

    local function uses(name)
        return words[name] or 0
    end

    local dead = {}
    for _, declaration in ipairs(declarations) do
        local file, number, name, getter = declaration[1], declaration[2], declaration[3], declaration[4]
        local count = uses(name) + uses("_" .. name) + uses("set" .. name:sub(1, 1):upper() .. name:sub(2))
            + (getter and uses(getter) or 0)
        local relative = tree.relative(file)
        if count <= 1 and not known[relative .. " " .. name] then dead[#dead + 1] = {relative, number, name} end
    end
    for _, method in ipairs(methods) do
        local file, number, name = method[1], method[2], method[3]
        local relative = tree.relative(file)
        if uses(name) + (generated[name] or 0) - (signatures[name] or 0) <= 0 and not known[relative .. " " .. name] then
            dead[#dead + 1] = {relative, number, name}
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
