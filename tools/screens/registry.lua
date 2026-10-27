import("library", {rootdir = os.scriptdir()})

local KINDS = {custom = true, pending = true}
local FIELDS = {class = true, kind = true, reason = true}

local function declared_headers(root)
    local map = {}
    for _, file in ipairs(os.files(path.join(root, "src", "**.h")) or {}) do
        local name = path.filename(file)
        for class in string.gmatch(io.readfile(file), "@interface%s+(TG%w+)%s*:") do
            map[class] = map[class] or {}
            if map[class][#map[class]] ~= name then
                table.insert(map[class], name)
            end
        end
    end
    return map
end

function check(list, headers)
    local seen, found = {}, {}
    for index, entry in ipairs(list) do
        local context = "registry/custom.lua entry " .. index
        if type(entry) ~= "table" then
            raise(context .. " must be a table with a class and a kind")
        end
        for key in pairs(entry) do
            if not FIELDS[key] then
                raise(context .. ": unknown field '" .. tostring(key) .. "'")
            end
        end
        if not KINDS[entry.kind] then
            raise(context .. ": kind must be custom or pending, got '" .. tostring(entry.kind) .. "'")
        end
        if entry.kind == "custom" then
            if type(entry.reason) ~= "string" or not string.match(entry.reason, "^[^\n]+$") then
                raise(context .. ": a custom screen needs a one-line reason why it is not a table of rows")
            end
        elseif entry.reason ~= nil then
            raise(context .. ": only a custom screen takes a reason, a pending screen is still to migrate")
        end
        if type(entry.class) ~= "string" or not string.match(entry.class, "^TG%u%w*$") then
            raise(context .. ": class must be a TG class name, got '" .. tostring(entry.class) .. "'")
        end
        if seen[entry.class] then
            raise(context .. ": repeats class '" .. entry.class .. "'")
        end
        seen[entry.class] = true
        local declared = headers[entry.class] or {}
        if #declared == 0 then
            raise(context .. ": no header in src declares @interface " .. entry.class)
        end
        if #declared > 1 then
            raise(context .. ": " .. entry.class .. " is declared in more than one header: " .. table.concat(declared, ", "))
        end
        if entry.kind == "custom" then
            table.insert(found, {class = entry.class, header = declared[1]})
        end
    end
    if #found == 0 then
        raise("registry/custom.lua lists no screens")
    end
    return found
end

function entries(root)
    local list = library.parse_registry("registry/custom", path.join(root, "registry", "custom.lua"))
    return check(list, declared_headers(root))
end

local function imports(list)
    local seen, out = {}, {}
    for _, entry in ipairs(list) do
        if not seen[entry.header] then
            seen[entry.header] = true
            table.insert(out, entry.header)
        end
    end
    return out
end

function header()
    return table.concat({"#import <Foundation/Foundation.h>", "", "NSArray<Class> *TGCustomScreenClasses(void);", ""}, "\n")
end

function implementation(list)
    local lines = {'#import "TGCustomScreenRegistry.h"'}
    for _, file in ipairs(imports(list)) do
        table.insert(lines, '#import "' .. file .. '"')
    end
    table.insert(lines, "")
    table.insert(lines, "NSArray<Class> *TGCustomScreenClasses(void) {")
    table.insert(lines, "\treturn @[")
    for _, entry in ipairs(list) do
        table.insert(lines, "\t\t[" .. entry.class .. " class],")
    end
    table.insert(lines, "\t];")
    table.insert(lines, "}")
    table.insert(lines, "")
    return table.concat(lines, "\n")
end

function outputs(list)
    return {["TGCustomScreenRegistry.h"] = header(), ["TGCustomScreenRegistry.m"] = implementation(list)}
end
