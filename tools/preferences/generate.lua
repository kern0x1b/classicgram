import("spec", {rootdir = os.scriptdir()})

local SPEC = spec
local OUT = path.join("build", "generated", "preferences")
local TYPES = {
    bool = {object = "BOOL"},
    int = {object = "NSInteger"},
    double = {object = "double"},
    int64 = {object = "long long"},
    string = {object = "NSString *"},
}
local SCOPES = {global = true, account = true}
local NAME_PATTERN = "^[A-Za-z_][A-Za-z0-9_]*$"
local KEY_PATTERN = "^[A-Za-z0-9_]+$"

local function write_if_changed(file, content)
    if os.isfile(file) and io.readfile(file) == content then
        return false
    end
    io.writefile(file, content)
    return true
end

local function default_problem(entry)
    if entry.type == "bool" then
        if type(entry.default) ~= "boolean" then return "a bool needs a default of true or false" end
    elseif entry.type == "string" then
        if entry.default ~= nil and type(entry.default) ~= "string" then return "a string default must be a string or absent" end
    elseif type(entry.default) ~= "number" then
        return "a " .. entry.type .. " needs a numeric default"
    end
    return nil
end

local function key_problems(entry, where, report)
    if not (type(entry.key) == "string" and entry.key:match(KEY_PATTERN)) then
        report(where .. ": the stored key must be a plain name")
    end
    if not (entry.scope == nil or SCOPES[entry.scope]) then
        report(where .. ": scope must be global or account")
    end
    if not (entry.durable == nil or type(entry.durable) == "boolean") then
        report(where .. ": durable must be true or absent")
    end
end

function problems(root)
    local spec = SPEC.preferences()
    local found = {}
    local function report(text) found[#found + 1] = text end
    if not (type(spec.class) == "string" and spec.class:match(NAME_PATTERN)) then
        report("class name is not an identifier: " .. tostring(spec.class))
    end
    local names, keys = {}, {}
    for index, entry in ipairs(spec.keys) do
        local where = string.format("keys[%d] %s", index, tostring(entry.key))
        if not (type(entry.name) == "string" and entry.name:match(NAME_PATTERN)) then
            report(where .. ": the name is not an identifier")
        elseif names[entry.name] then
            report(where .. ": the name " .. entry.name .. " is already declared")
        end
        names[entry.name] = true
        if not TYPES[entry.type] then
            report(where .. ": unknown type " .. tostring(entry.type))
        else
            local problem = default_problem(entry)
            if problem then report(where .. ": " .. problem) end
        end
        key_problems(entry, where, report)
        if keys[entry.key] then report(where .. ": the stored key is declared twice") end
        keys[entry.key] = true
    end
    local seen = {}
    for index, entry in ipairs(SPEC.exceptions()) do
        local where = string.format("exceptions[%d] %s", index, tostring(entry.key))
        if type(entry.key) ~= "string" or entry.key == "" then
            report(where .. ": the key is missing")
        elseif keys[entry.key] then
            report(where .. ": the key is already in the generated spec")
        elseif seen[entry.key] then
            report(where .. ": the key is listed twice")
        end
        seen[entry.key] = true
        if type(entry.reason) ~= "string" or entry.reason == "" then
            report(where .. ": a reason is required")
        end
        if type(entry.files) ~= "table" or #entry.files == 0 then
            report(where .. ": at least one file is required")
        else
            for _, file in ipairs(entry.files) do
                if not os.isfile(path.join(root, file)) then
                    report(where .. ": " .. file .. " does not exist")
                end
            end
        end
    end
    return found
end

local function capitalise(text)
    return text:sub(1, 1):upper() .. text:sub(2)
end

local function key_expression(entry)
    if entry.scope == "account" then
        return string.format('[TGAccountManager defaultsKey:@"%s"]', entry.key)
    end
    return string.format('@"%s"', entry.key)
end

local function read_expression(entry)
    local default = entry.default
    if entry.type == "bool" then
        if default then
            return "[defaults objectForKey:key] ? [defaults boolForKey:key] : YES"
        end
        return "[defaults boolForKey:key]"
    end
    if entry.type == "int" then
        if default == 0 then return "[defaults integerForKey:key]" end
        return string.format("[defaults objectForKey:key] ? [defaults integerForKey:key] : %s", tostring(default))
    end
    if entry.type == "double" then
        if default == 0 then return "[defaults doubleForKey:key]" end
        return string.format("[defaults objectForKey:key] ? [defaults doubleForKey:key] : %s", tostring(default))
    end
    if entry.type == "int64" then
        if default == 0 then return "[[defaults objectForKey:key] longLongValue]" end
        return string.format("[defaults objectForKey:key] ? [[defaults objectForKey:key] longLongValue] : %s", tostring(default))
    end
    if default == nil then return "[defaults stringForKey:key]" end
    return string.format('[defaults stringForKey:key] ?: @"%s"', default)
end

local function write_statement(entry)
    if entry.type == "bool" then return "[defaults setBool:value forKey:key];" end
    if entry.type == "int" then return "[defaults setInteger:value forKey:key];" end
    if entry.type == "double" then return "[defaults setDouble:value forKey:key];" end
    if entry.type == "int64" then return "[defaults setObject:@(value) forKey:key];" end
    return "if (value)\n\t\t[defaults setObject:value forKey:key];\n\telse\n\t\t[defaults removeObjectForKey:key];"
end

local function accessor_lines(entry)
    local object = TYPES[entry.type].object
    local setter = "set" .. capitalise(entry.name) .. ":"
    local header = {
        string.format("+ (%s)%s;", object, entry.name),
        string.format("+ (void)%s(%s)value;", setter, object),
    }
    local body = {
        string.format("+ (%s)%s {", object, entry.name),
        "\tNSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];",
        string.format("\tNSString *key = %s;", key_expression(entry)),
        string.format("\treturn %s;", read_expression(entry)),
        "}",
        "",
        string.format("+ (void)%s(%s)value {", setter, object),
        "\tNSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];",
        string.format("\tNSString *key = %s;", key_expression(entry)),
        "\t" .. write_statement(entry),
        "}",
    }
    if entry.durable then
        body[#body] = nil
        body[#body + 1] = "\t[defaults synchronize];"
        body[#body + 1] = "}"
    end
    return header, body
end

local function header_text(spec)
    local lines = {"#import <Foundation/Foundation.h>", "", string.format("@interface %s : NSObject", spec.class), ""}
    for _, entry in ipairs(spec.keys) do
        local header = accessor_lines(entry)
        for _, line in ipairs(header) do
            lines[#lines + 1] = line
        end
        lines[#lines + 1] = ""
    end
    lines[#lines + 1] = "+ (void)flush;"
    lines[#lines + 1] = ""
    lines[#lines + 1] = "@end"
    lines[#lines + 1] = ""
    return table.concat(lines, "\n")
end

local function implementation_text(spec)
    local lines = {string.format('#import "%s.h"', spec.class)}
    local account = false
    for _, entry in ipairs(spec.keys) do
        if entry.scope == "account" then account = true end
    end
    if account then lines[#lines + 1] = '#import "TGAccountManager.h"' end
    lines[#lines + 1] = ""
    lines[#lines + 1] = string.format("@implementation %s", spec.class)
    lines[#lines + 1] = ""
    for _, entry in ipairs(spec.keys) do
        local _, body = accessor_lines(entry)
        for _, line in ipairs(body) do
            lines[#lines + 1] = line
        end
        lines[#lines + 1] = ""
    end
    lines[#lines + 1] = "+ (void)flush {"
    lines[#lines + 1] = "\t[[NSUserDefaults standardUserDefaults] synchronize];"
    lines[#lines + 1] = "}"
    lines[#lines + 1] = ""
    lines[#lines + 1] = "@end"
    lines[#lines + 1] = ""
    return table.concat(lines, "\n")
end

function generate(root, out_dir)
    local found = problems(root)
    if #found > 0 then
        raise("%s", "the preferences spec is not consistent:\n  " .. table.concat(found, "\n  "))
    end
    local spec = SPEC.preferences()
    os.mkdir(out_dir)
    local outputs = {
        [spec.class .. ".h"] = header_text(spec),
        [spec.class .. ".m"] = implementation_text(spec),
    }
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
    return {written = written, keys = #spec.keys, exceptions = #SPEC.exceptions()}
end

function main(mode)
    local root = os.projectdir()
    if mode == "--check" then
        local found = problems(root)
        if #found > 0 then
            raise("%s", "the preferences spec is not consistent:\n  " .. table.concat(found, "\n  "))
        end
        print(string.format("preferences: %d generated keys and %d exceptions agree", #SPEC.preferences().keys, #SPEC.exceptions()))
        return
    end
    local result = generate(root, path.join(root, OUT))
    print(string.format("generated %d preference accessors into %s (%d file(s) written, %d exceptions)", result.keys, path.join(root, OUT), result.written, result.exceptions))
end
