import("spec", {rootdir = os.scriptdir()})
local write_outputs = import("lib.files", {rootdir = path.join(os.scriptdir(), "..")}).write_outputs
local unknown_keys = import("lib.declared_keys", {rootdir = path.join(os.scriptdir(), "..")}).unknown_keys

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
local SPEC_FIELDS = {class = true, keys = true}
local KEY_FIELDS = {name = true, key = true, type = true, default = true, durable = true, valid = true, scope = true}
local EXCEPTION_FIELDS = {key = true, files = true, reason = true}
local NAME_PATTERN = "^[A-Za-z_][A-Za-z0-9_]*$"
local KEY_PATTERN = "^[A-Za-z0-9_]+$"
local FAULT_LOG_LIMIT = 16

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

local function valid_problem(entry)
    if entry.valid == nil then return nil end
    if entry.type == "bool" then return "a bool takes no valid list" end
    if type(entry.valid) ~= "table" or #entry.valid == 0 then return "valid must be a non-empty list" end
    if entry.default == nil then return "a key with a valid list needs a declared never-set default" end
    local expected = entry.type == "string" and "string" or "number"
    local seen = {}
    for _, value in ipairs(entry.valid) do
        if type(value) ~= expected then return "every valid value must be a " .. expected end
        if (entry.type == "int" or entry.type == "int64") and value ~= math.floor(value) then
            return "every valid value of an integer key must be a whole number"
        end
        if seen[value] then return "valid lists " .. tostring(value) .. " twice" end
        seen[value] = true
    end
    if not seen[entry.default] then return "the never-set default must be one of the valid values" end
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

function problems(root, spec, exceptions)
    local found = {}
    local function report(text) found[#found + 1] = text end
    for _, text in ipairs(unknown_keys(spec, SPEC_FIELDS, "spec")) do report(text) end
    if not (type(spec.class) == "string" and spec.class:match(NAME_PATTERN)) then
        report("class name is not an identifier: " .. tostring(spec.class))
    end
    local names, keys = {}, {}
    for index, entry in ipairs(spec.keys) do
        local where = string.format("keys[%d] %s", index, tostring(entry.key))
        for _, text in ipairs(unknown_keys(entry, KEY_FIELDS, where)) do report(text) end
        if not (type(entry.name) == "string" and entry.name:match(NAME_PATTERN)) then
            report(where .. ": the name is not an identifier")
        elseif names[entry.name] then
            report(where .. ": the name " .. entry.name .. " is already declared")
        end
        names[entry.name] = true
        if not TYPES[entry.type] then
            report(where .. ": unknown type " .. tostring(entry.type))
        else
            local problem = default_problem(entry) or valid_problem(entry)
            if problem then report(where .. ": " .. problem) end
        end
        key_problems(entry, where, report)
        if keys[entry.key] then report(where .. ": the stored key is declared twice") end
        keys[entry.key] = true
    end
    local seen = {}
    for index, entry in ipairs(exceptions) do
        local where = string.format("exceptions[%d] %s", index, tostring(entry.key))
        for _, text in ipairs(unknown_keys(entry, EXCEPTION_FIELDS, where)) do report(text) end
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

local function raise_problems(found)
    if #found > 0 then
        raise("%s", "the preferences spec is not consistent:\n  " .. table.concat(found, "\n  "))
    end
end

local function self_test()
    local function count(item)
        return #problems(os.projectdir(), {class = "TGPreferencesFixture", keys = {item}}, {})
    end
    local function entry(overrides)
        local value = {name = "fixture", key = "TGFixture", type = "int", default = 1, valid = {0, 1, 2}}
        for field, item in pairs(overrides) do value[field] = item end
        return value
    end
    local checks = {
        {entry({}), 0, "a valid list that holds the default is clean"},
        {entry({default = 3}), 1, "a never-set default outside the valid list is a finding"},
        {{name = "fixture", key = "TGFixture", type = "int", valid = {0, 1, 2}}, 1, "a valid list needs a declared never-set default"},
        {entry({valid = {}}), 1, "an empty valid list is a finding"},
        {entry({valid = {0, 1, 1}}), 1, "a repeated valid value is a finding"},
        {entry({valid = {0, 1.5, 2}}), 1, "a fraction in an int valid list is a finding"},
        {entry({type = "bool", default = false}), 1, "a bool with a valid list is a finding"},
        {entry({type = "double", default = 1, valid = {1.0, 1.5, "2"}}), 1, "a string in a double valid list is a finding"},
        {entry({type = "string", default = "a", valid = {"a", "b"}}), 0, "a string valid list is clean"},
        {entry({colour = "red"}), 1, "an unknown key is a finding"},
    }
    for _, check in ipairs(checks) do
        local got = count(check[1])
        if got ~= check[2] then
            raise("%s", "preferences generator self-test failed: " .. check[3] .. " (" .. got .. " finding(s), expected " .. check[2] .. ")")
        end
    end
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

local function write_statement(entry, checked)
    if entry.type == "bool" then return "[defaults setBool:value forKey:key];" end
    if entry.type == "int" then return "[defaults setInteger:value forKey:key];" end
    if entry.type == "double" then return "[defaults setDouble:value forKey:key];" end
    if entry.type == "int64" then return "[defaults setObject:@(value) forKey:key];" end
    if checked then return "[defaults setObject:value forKey:key];" end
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
        "\t" .. write_statement(entry, false),
        "}",
    }
    if entry.durable then
        body[#body] = nil
        body[#body + 1] = "\t[defaults synchronize];"
        body[#body + 1] = "}"
    end
    return header, body
end

local function literal(entry, value)
    if entry.type == "string" then return string.format('@"%s"', value) end
    return string.format("@(%.17g)", value)
end

local function valid_array(entry)
    local items = {}
    for _, value in ipairs(entry.valid) do
        items[#items + 1] = literal(entry, value)
    end
    return "@[ " .. table.concat(items, ", ") .. " ]"
end

local function valid_accessor_lines(entry)
    local object = TYPES[entry.type].object
    local setter = "set" .. capitalise(entry.name) .. ":"
    local getter = entry.name .. "WithError:"
    local reset = "reset" .. capitalise(entry.name) .. "AfterFault:"
    local boxed = entry.type == "string" and "value" or "@(value)"
    local read
    if entry.type == "string" then
        read = string.format("return TGPreferencesCheckedValue(%s, %s, %s, error);", key_expression(entry), valid_array(entry), literal(entry, entry.default))
    else
        local message = {int = "integerValue", double = "doubleValue", int64 = "longLongValue"}
        read = string.format("return [TGPreferencesCheckedValue(%s, %s, %s, error) %s];", key_expression(entry), valid_array(entry), literal(entry, entry.default), message[entry.type])
    end
    local header = {
        string.format("+ (%s)%s(NSError **)error;", object, getter),
        string.format("+ (void)%s(%s)value;", setter, object),
        string.format("+ (BOOL)%s(NSError *)fault;", reset),
    }
    local body = {
        string.format("+ (%s)%s(NSError **)error {", object, getter),
        "\t" .. read,
        "}",
        "",
        string.format("+ (void)%s(%s)value {", setter, object),
        string.format("\tif (![%s containsObject:%s])", valid_array(entry), boxed),
        string.format('\t\t[NSException raise:NSInternalInconsistencyException format:@"TGPreferences: %s is set outside its declared list"];', entry.name),
        "\tNSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];",
        string.format("\tNSString *key = %s;", key_expression(entry)),
        "\t" .. write_statement(entry, true),
    }
    if entry.durable then
        body[#body + 1] = "\t[defaults synchronize];"
    end
    body[#body + 1] = "}"
    body[#body + 1] = ""
    body[#body + 1] = string.format("+ (BOOL)%s(NSError *)fault {", reset)
    body[#body + 1] = string.format("\treturn TGPreferencesResetFault(fault, %s, %s);", key_expression(entry), valid_array(entry))
    body[#body + 1] = "}"
    return header, body
end

local function has_valid(spec)
    for _, entry in ipairs(spec.keys) do
        if entry.valid then return true end
    end
    return false
end

local function header_text(spec)
    local lines = {"#import <Foundation/Foundation.h>", ""}
    if has_valid(spec) then
        lines[#lines + 1] = "extern NSString *const TGPreferencesErrorDomain;"
        lines[#lines + 1] = ""
        lines[#lines + 1] = "typedef NS_ENUM(NSInteger, TGPreferencesErrorCode) {"
        lines[#lines + 1] = "\tTGPreferencesErrorInvalidStoredValue = 1"
        lines[#lines + 1] = "};"
        lines[#lines + 1] = ""
    end
    lines[#lines + 1] = string.format("@interface %s : NSObject", spec.class)
    lines[#lines + 1] = ""
    for _, entry in ipairs(spec.keys) do
        local header
        if entry.valid then
            header = valid_accessor_lines(entry)
        else
            header = accessor_lines(entry)
        end
        for _, line in ipairs(header) do
            lines[#lines + 1] = line
        end
        lines[#lines + 1] = ""
    end
    lines[#lines + 1] = "+ (void)flush;"
    if has_valid(spec) then
        lines[#lines + 1] = "+ (NSArray *)faultRecords;"
    end
    lines[#lines + 1] = ""
    lines[#lines + 1] = "@end"
    lines[#lines + 1] = ""
    return table.concat(lines, "\n")
end

local FAULT_HELPERS = {
    "NSString *const TGPreferencesErrorDomain = @\"TGPreferencesErrorDomain\";",
    "",
    "static NSMutableArray *TGPreferencesFaultLog = nil;",
    "",
    "static id TGPreferencesCheckedValue(NSString *key, NSArray *valid, id unset, NSError **error) {",
    "\tid stored = [[NSUserDefaults standardUserDefaults] objectForKey:key];",
    "\tif (error)",
    "\t\t*error = nil;",
    "\tif (!stored)",
    "\t\treturn unset;",
    "\tif ([valid containsObject:stored])",
    "\t\treturn stored;",
    "\tif (error)",
    "\t\t*error = [NSError errorWithDomain:TGPreferencesErrorDomain code:TGPreferencesErrorInvalidStoredValue userInfo:@{ @\"key\" : key, @\"value\" : stored }];",
    "\treturn nil;",
    "}",
    "",
    "static BOOL TGPreferencesResetFault(NSError *fault, NSString *key, NSArray *valid) {",
    "\tif (![fault.domain isEqualToString:TGPreferencesErrorDomain] || ![[fault.userInfo objectForKey:@\"key\"] isEqualToString:key])",
    "\t\treturn NO;",
    "\tNSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];",
    "\tid stored = [defaults objectForKey:key];",
    "\tif (!stored || [valid containsObject:stored])",
    "\t\treturn NO;",
    "\t[defaults removeObjectForKey:key];",
    "\t[defaults synchronize];",
    "\t@synchronized ([TGPreferences class]) {",
    "\t\tif (!TGPreferencesFaultLog)",
    "\t\t\tTGPreferencesFaultLog = [[NSMutableArray alloc] init];",
    "\t\t[TGPreferencesFaultLog addObject:@{ @\"key\" : key, @\"value\" : stored, @\"date\" : [NSDate date] }];",
    string.format("\t\twhile ([TGPreferencesFaultLog count] > %d)", FAULT_LOG_LIMIT),
    "\t\t\t[TGPreferencesFaultLog removeObjectAtIndex:0];",
    "\t}",
    "\treturn YES;",
    "}",
    "",
}

local function implementation_text(spec)
    local lines = {string.format('#import "%s.h"', spec.class)}
    local account = false
    for _, entry in ipairs(spec.keys) do
        if entry.scope == "account" then account = true end
    end
    if account then lines[#lines + 1] = '#import "TGAccountManager.h"' end
    lines[#lines + 1] = ""
    if has_valid(spec) then
        for _, line in ipairs(FAULT_HELPERS) do lines[#lines + 1] = line end
    end
    lines[#lines + 1] = string.format("@implementation %s", spec.class)
    lines[#lines + 1] = ""
    for _, entry in ipairs(spec.keys) do
        local _, body
        if entry.valid then
            _, body = valid_accessor_lines(entry)
        else
            _, body = accessor_lines(entry)
        end
        for _, line in ipairs(body) do
            lines[#lines + 1] = line
        end
        lines[#lines + 1] = ""
    end
    lines[#lines + 1] = "+ (void)flush {"
    lines[#lines + 1] = "\t[[NSUserDefaults standardUserDefaults] synchronize];"
    lines[#lines + 1] = "}"
    lines[#lines + 1] = ""
    if has_valid(spec) then
        lines[#lines + 1] = "+ (NSArray *)faultRecords {"
        lines[#lines + 1] = "\t@synchronized ([TGPreferences class]) {"
        lines[#lines + 1] = "\t\treturn TGPreferencesFaultLog ? [NSArray arrayWithArray:TGPreferencesFaultLog] : [NSArray array];"
        lines[#lines + 1] = "\t}"
        lines[#lines + 1] = "}"
        lines[#lines + 1] = ""
    end
    lines[#lines + 1] = "@end"
    lines[#lines + 1] = ""
    return table.concat(lines, "\n")
end

function generate(root, out_dir)
    local spec = SPEC.preferences()
    raise_problems(problems(root, spec, SPEC.exceptions()))
    local outputs = {
        [spec.class .. ".h"] = header_text(spec),
        [spec.class .. ".m"] = implementation_text(spec),
    }
    local written = write_outputs(out_dir, outputs)
    return {written = written, keys = #spec.keys, exceptions = #SPEC.exceptions()}
end

function main(mode)
    local root = os.projectdir()
    if mode == "--check" then
        self_test()
        local spec = SPEC.preferences()
        raise_problems(problems(root, spec, SPEC.exceptions()))
        print(string.format("preferences: %d generated keys and %d exceptions agree", #spec.keys, #SPEC.exceptions()))
        return
    end
    local result = generate(root, path.join(root, OUT))
    print(string.format("generated %d preference accessors into %s (%d file(s) written, %d exceptions)", result.keys, path.join(root, OUT), result.written, result.exceptions))
end
