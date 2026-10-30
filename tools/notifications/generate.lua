local HERE = os.scriptdir()

local TYPES = {
    int64 = {ctype = "int64_t", class = "NSNumber", read = "longLongValue", box = "@(%s)"},
    int32 = {ctype = "int32_t", class = "NSNumber", read = "intValue", box = "@(%s)"},
    bool = {ctype = "BOOL", class = "NSNumber", read = "boolValue", box = "@(%s)"},
    double = {ctype = "double", class = "NSNumber", read = "doubleValue", box = "@(%s)"},
    float = {ctype = "float", class = "NSNumber", read = "floatValue", box = "@(%s)"},
    rect = {ctype = "CGRect", class = "NSValue", read = "CGRectValue", box = "[NSValue valueWithCGRect:%s]"},
    number = {ctype = "NSNumber *", class = "NSNumber", object = true, box = "%s"},
    string = {ctype = "NSString *", class = "NSString", object = true, box = "%s"},
    dictionary = {ctype = "NSDictionary *", class = "NSDictionary", object = true, box = "%s"},
    array = {ctype = "NSArray *", class = "NSArray", object = true, box = "%s"},
    object = {object = true, box = "%s"},
}

local RESERVED = {
    object = true, info = true, note = true, block = true, queue = true, payload = true, value = true,
    self = true, super = true, description = true, debugDescription = true, hash = true, class = true,
    superclass = true, isa = true, init = true, copy = true, alloc = true, new = true, retain = true,
    release = true, dealloc = true, faulted = true,
}

local FOUNDATION_CLASSES = {NSNumber = true, NSString = true, NSDictionary = true, NSArray = true, NSValue = true}

local function identifier(text)
    return type(text) == "string" and text:match("^[%a_][%w_]*$") ~= nil
end

local function sorted_keys(set)
    local list = {}
    for key in pairs(set) do list[#list + 1] = key end
    table.sort(list)
    return list
end

local function field_model(owner, field, problems)
    local where = owner .. "." .. tostring(field.name)
    local spec = TYPES[field.type]
    if not spec then
        problems[#problems + 1] = where .. ": unknown type " .. tostring(field.type)
        return nil
    end
    if not identifier(field.name) or RESERVED[field.name] then
        problems[#problems + 1] = where .. ": not a usable field name"
        return nil
    end
    local key = field.key or field.name
    if type(key) ~= "string" or not key:match("^[%w_]+$") then
        problems[#problems + 1] = where .. ": key " .. tostring(key) .. " is not a plain key"
        return nil
    end
    if field.optional and not spec.object then
        problems[#problems + 1] = where .. ": a scalar is always present; only object types can be optional"
        return nil
    end
    local class = spec.class
    if spec.object and not spec.class then
        if not identifier(field.class) or FOUNDATION_CLASSES[field.class] then
            problems[#problems + 1] = where .. ": type object needs class (a generated or TDLib class name)"
            return nil
        end
        if type(field.header) ~= "string" or field.header == "" then
            problems[#problems + 1] = where .. ": type object needs header (the file that declares " .. field.class .. ")"
            return nil
        end
        class = field.class
    end
    return {
        name = field.name,
        key = key,
        type = field.type,
        ctype = spec.ctype or (class .. " *"),
        class = class,
        read = spec.read,
        box = spec.box,
        optional = field.optional == true,
        object = spec.object == true,
        header = field.header,
    }
end

local function entry_model(entry, problems, declared)
    local name = entry.name
    if type(name) ~= "string" or not name:match("^%u%w*Notification$") then
        problems[#problems + 1] = tostring(name) .. ": a notification name is an identifier ending in Notification"
        return nil
    end
    if entry.unsupported then
        if type(entry.unsupported) ~= "string" or entry.unsupported == "" then
            problems[#problems + 1] = name .. ": unsupported needs a reason"
        elseif entry.fields or entry.system or entry.class then
            problems[#problems + 1] = name .. ": unsupported takes no fields, system or class"
        end
        return {name = name, unsupported = entry.unsupported}
    end
    local class = entry.class or (name:gsub("Notification$", ""))
    if not class:match("^TG%u[%w]*$") then
        problems[#problems + 1] = name .. ": class " .. class .. " must start with TG (give class for a system name)"
        return nil
    end
    if declared[class] then
        problems[#problems + 1] = name .. ": class " .. class .. " already exists in src"
        return nil
    end
    local fields, keys, seen = {}, {}, {}
    for _, field in ipairs(entry.fields or {}) do
        local model = field_model(name, field, problems)
        if model then
            if seen[model.name] then
                problems[#problems + 1] = name .. "." .. model.name .. ": field named twice"
            elseif keys[model.key] then
                problems[#problems + 1] = name .. "." .. model.key .. ": key used twice"
            else
                seen[model.name] = true
                keys[model.key] = true
                fields[#fields + 1] = model
            end
        end
    end
    local payload = #fields > 0 and (class .. "Payload") or nil
    if payload and declared[payload] then
        problems[#problems + 1] = name .. ": class " .. payload .. " already exists in src"
    end
    local framework = entry.framework
    if framework ~= nil and (entry.system ~= true or not identifier(framework)) then
        problems[#problems + 1] = name .. ": framework needs system = true and a framework name such as AVFoundation"
        return nil
    end
    return {
        name = name,
        class = class,
        payload = payload,
        system = entry.system == true,
        fields = fields,
        framework = framework,
        resolver = framework and (class .. "Name") or nil,
        constant = framework and (class .. "Name()") or (entry.system and name or (class .. "Name")),
    }
end

local function header_lines(models)
    local objects, forward = {}, {}
    for _, model in ipairs(models) do
        for _, field in ipairs(model.fields or {}) do
            if field.object and not FOUNDATION_CLASSES[field.class] then objects[field.class] = true end
        end
        if model.payload then forward[model.payload] = true end
        if not model.unsupported then forward[model.class] = true end
    end
    local out = {"#import <Foundation/Foundation.h>", "#import <UIKit/UIKit.h>", ""}
    for _, name in ipairs(sorted_keys(objects)) do out[#out + 1] = "@class " .. name .. ";" end
    for _, name in ipairs(sorted_keys(forward)) do out[#out + 1] = "@class " .. name .. ";" end
    out[#out + 1] = ""
    return out
end

local function payload_block(model)
    local out = {"@interface " .. model.payload .. " : NSObject", ""}
    for _, field in ipairs(model.fields) do
        out[#out + 1] = "@property (nonatomic, readonly) " .. field.ctype .. (field.ctype:sub(-1) == "*" and "" or " ") .. field.name .. ";"
    end
    out[#out + 1] = ""
    out[#out + 1] = "@end"
    out[#out + 1] = ""
    return out
end

local function block_type(model)
    if model.payload then return "void (^)(" .. model.payload .. " *payload)" end
    return "void (^)(void)"
end

local function signature(sign, ret, parts)
    local lines = {}
    for i, part in ipairs(parts) do
        local head = i == 1 and (sign .. " (" .. ret .. ")") or ""
        lines[i] = head .. part.kw .. ":(" .. part.type .. ")" .. part.name
    end
    return table.concat(lines, "\n\t")
end

local function class_methods(model)
    local out = {"@interface " .. model.class .. " : NSObject", ""}
    local block = block_type(model)
    if not model.system then
        local parts = {{kw = "postObject", type = "id", name = "object"}}
        for _, field in ipairs(model.fields) do
            parts[#parts + 1] = {kw = field.name, type = field.ctype, name = field.name}
        end
        out[#out + 1] = signature("+", "void", parts) .. ";"
        out[#out + 1] = ""
        out[#out + 1] = signature("+", "void", {{kw = "reportDecodeFault", type = "NSString *", name = "reason"}}) .. ";"
        out[#out + 1] = ""
    end
    out[#out + 1] = signature("+", "id<NSObject>", {{kw = "observe", type = block, name = "block"}}) .. ";"
    out[#out + 1] = ""
    out[#out + 1] = signature("+", "id<NSObject>", {{kw = "observeOnMainQueue", type = block, name = "block"}}) .. ";"
    out[#out + 1] = ""
    out[#out + 1] = signature("+", "id<NSObject>", {
        {kw = "observeObject", type = "id", name = "object"},
        {kw = "queue", type = "NSOperationQueue *", name = "queue"},
        {kw = "block", type = block, name = "block"},
    }) .. ";"
    out[#out + 1] = ""
    out[#out + 1] = "@end"
    out[#out + 1] = ""
    return out
end

local function header(models)
    local out = header_lines(models)
    out[#out + 1] = "typedef NS_ENUM(NSInteger, TGNotificationCatalogFaultKind) {"
    out[#out + 1] = "\tTGNotificationCatalogFaultPayload,"
    out[#out + 1] = "\tTGNotificationCatalogFaultDecode,"
    out[#out + 1] = "};"
    out[#out + 1] = ""
    out[#out + 1] = "typedef void (^TGNotificationCatalogFaultHandler)(TGNotificationCatalogFaultKind kind, NSString *notification, NSString *field, NSString *reason);"
    out[#out + 1] = "extern void TGNotificationCatalogSetFaultHandler(TGNotificationCatalogFaultHandler handler);"
    out[#out + 1] = ""
    for _, model in ipairs(models) do
        if not model.unsupported then
            if model.payload then
                for _, line in ipairs(payload_block(model)) do out[#out + 1] = line end
            end
            for _, line in ipairs(class_methods(model)) do out[#out + 1] = line end
        end
    end
    return table.concat(out, "\n") .. "\n"
end

local function implementation_imports(models)
    local headers, lazy = {}, false
    for _, model in ipairs(models) do
        lazy = lazy or model.framework ~= nil
        for _, field in ipairs(model.fields or {}) do
            if field.object and not FOUNDATION_CLASSES[field.class] and not field.class:match("^NS") then
                headers[field.header] = true
            end
        end
    end
    local out = {'#import "TGNotificationCatalog.h"'}
    if lazy then out[#out + 1] = '#import "TGLazyFramework.h"' end
    for _, name in ipairs(sorted_keys(headers)) do out[#out + 1] = '#import "' .. name .. '"' end
    return out
end

local function constants(models)
    local out = {}
    for _, model in ipairs(models) do
        if not model.unsupported and not model.system then
            out[#out + 1] = "static NSString *const " .. model.constant .. " = @\"" .. model.name .. "\";"
        end
    end
    return out
end

local CATALOG_VALUE = table.concat({
    "static TGNotificationCatalogFaultHandler TGNotificationCatalogFaults;",
    "",
    "void TGNotificationCatalogSetFaultHandler(TGNotificationCatalogFaultHandler handler) {",
    "\tTGNotificationCatalogFaults = [handler copy];",
    "}",
    "",
    "static void TGCatalogFault(TGNotificationCatalogFaultKind kind, NSString *notification, NSString *field, NSString *reason) {",
    "\tif (TGNotificationCatalogFaults) {",
    "\t\tTGNotificationCatalogFaults(kind, notification, field, reason);",
    "\t\treturn;",
    "\t}",
    "\tif (kind == TGNotificationCatalogFaultDecode) {",
    '\t\tNSLog(@"%@: update failed to decode: %@", notification, reason);',
    "\t\treturn;",
    "\t}",
    '\tNSLog(@"%@: payload field %@ is %@", notification, field, reason);',
    "}",
    "",
    "static id TGCatalogValue(NSString *notification, NSDictionary *info, NSString *key, Class kind, BOOL optional, BOOL *faulted) {",
    "\tid value = info[key];",
    "\tif (!value && optional)",
    "\t\treturn nil;",
    "\tif (![value isKindOfClass:kind]) {",
    "\t\t*faulted = YES;",
    '\t\tTGCatalogFault(TGNotificationCatalogFaultPayload, notification, key, value ? [NSString stringWithFormat:@"%@, expected %@", NSStringFromClass([value class]), NSStringFromClass(kind)] : @"missing");',
    "\t\treturn nil;",
    "\t}",
    "\treturn value;",
    "}",
}, "\n")

local function payload_implementation(model)
    local out = {"@interface " .. model.payload .. " ()", ""}
    out[#out + 1] = "+ (instancetype)catalogPayloadFromInfo:(NSDictionary *)info;"
    out[#out + 1] = ""
    out[#out + 1] = "@end"
    out[#out + 1] = ""
    out[#out + 1] = "@implementation " .. model.payload .. " {"
    for _, field in ipairs(model.fields) do
        out[#out + 1] = "\t" .. field.ctype .. (field.ctype:sub(-1) == "*" and "" or " ") .. "_" .. field.name .. ";"
    end
    out[#out + 1] = "}"
    out[#out + 1] = ""
    out[#out + 1] = "+ (instancetype)catalogPayloadFromInfo:(NSDictionary *)info {"
    out[#out + 1] = "\t" .. model.payload .. " *payload = [[self alloc] init];"
    out[#out + 1] = "\tBOOL faulted = NO;"
    for _, field in ipairs(model.fields) do
        local value = string.format('TGCatalogValue(%s, info, @"%s", %s.class, %s, &faulted)', model.constant, field.key,
            field.class, field.optional and "YES" or "NO")
        out[#out + 1] = "\tid " .. field.name .. " = " .. value .. ";"
        out[#out + 1] = "\tif (faulted)"
        out[#out + 1] = "\t\treturn nil;"
        local read = field.read and ("[" .. field.name .. " " .. field.read .. "]") or field.name
        out[#out + 1] = "\tpayload->_" .. field.name .. " = " .. read .. ";"
    end
    out[#out + 1] = "\treturn payload;"
    out[#out + 1] = "}"
    out[#out + 1] = ""
    out[#out + 1] = "@end"
    out[#out + 1] = ""
    return out
end

local function post_implementation(model)
    local out = {}
    local body = {}
    if #model.fields > 0 then
        body[#body + 1] = "\tNSMutableDictionary *info = [NSMutableDictionary dictionaryWithCapacity:" .. #model.fields .. "];"
        for _, field in ipairs(model.fields) do
            local boxed = string.format(field.box, field.name)
            if field.optional then
                body[#body + 1] = "\tif (" .. field.name .. ")"
                body[#body + 1] = '\t\tinfo[@"' .. field.key .. '"] = ' .. boxed .. ";"
            else
                body[#body + 1] = '\tinfo[@"' .. field.key .. '"] = ' .. boxed .. ";"
            end
        end
        body[#body + 1] = "\t[[NSNotificationCenter defaultCenter] postNotificationName:" .. model.constant .. " object:object userInfo:info];"
    else
        body[#body + 1] = "\t[[NSNotificationCenter defaultCenter] postNotificationName:" .. model.constant .. " object:object];"
    end
    local keywords = {}
    for _, field in ipairs(model.fields) do
        keywords[#keywords + 1] = field.name .. ":(" .. field.ctype .. ")" .. field.name
    end
    local head = signature("+", "void", {{kw = "postObject", type = "id", name = "object"}})
    for _, keyword in ipairs(keywords) do head = head .. "\n\t" .. keyword end
    out[#out + 1] = head .. " {"
    for _, line in ipairs(body) do out[#out + 1] = line end
    out[#out + 1] = "}"
    out[#out + 1] = ""
    return out
end

local function resolver_implementation(model)
    return {
        "static NSString *" .. model.resolver .. "(void) {",
        "\tstatic NSString *name;",
        "\tstatic dispatch_once_t once;",
        "\tdispatch_once(&once, ^{",
        '\t\tname = TGFrameworkString(@"' .. model.framework .. '", "' .. model.name .. '");',
        "\t});",
        "\treturn name;",
        "}",
        "",
    }
end

local function observer_implementation(model)
    local block = block_type(model)
    local target = model.constant
    local call = model.payload and {
        "\t\t" .. model.payload .. " *payload = [" .. model.payload .. " catalogPayloadFromInfo:note.userInfo];",
        "\t\tif (payload)",
        "\t\t\tblock(payload);",
    } or {"\t\tblock();"}
    local out = {}
    out[#out + 1] = signature("+", "id<NSObject>", {{kw = "observe", type = block, name = "block"}}) .. " {"
    out[#out + 1] = "\treturn [self observeObject:nil queue:nil block:block];"
    out[#out + 1] = "}"
    out[#out + 1] = ""
    out[#out + 1] = signature("+", "id<NSObject>", {{kw = "observeOnMainQueue", type = block, name = "block"}}) .. " {"
    out[#out + 1] = "\treturn [self observeObject:nil queue:[NSOperationQueue mainQueue] block:block];"
    out[#out + 1] = "}"
    out[#out + 1] = ""
    out[#out + 1] = signature("+", "id<NSObject>", {
        {kw = "observeObject", type = "id", name = "object"},
        {kw = "queue", type = "NSOperationQueue *", name = "queue"},
        {kw = "block", type = block, name = "block"},
    }) .. " {"
    if model.resolver then
        out[#out + 1] = "\tNSString *name = " .. model.constant .. ";"
        out[#out + 1] = "\tif (!name)"
        out[#out + 1] = "\t\treturn nil;"
        target = "name"
    end
    out[#out + 1] = "\treturn [[NSNotificationCenter defaultCenter] addObserverForName:" .. target .. " object:object queue:queue usingBlock:^(NSNotification *note) {"
    for _, line in ipairs(call) do out[#out + 1] = line end
    out[#out + 1] = "\t}];"
    out[#out + 1] = "}"
    out[#out + 1] = ""
    return out
end

local function decode_fault_implementation(model)
    return {
        signature("+", "void", {{kw = "reportDecodeFault", type = "NSString *", name = "reason"}}) .. " {",
        "\tTGCatalogFault(TGNotificationCatalogFaultDecode, " .. model.constant .. ', @"update", reason);',
        "}",
        "",
    }
end

local function class_implementation(model)
    local out = {"@implementation " .. model.class, ""}
    if not model.system then
        for _, line in ipairs(post_implementation(model)) do out[#out + 1] = line end
        for _, line in ipairs(decode_fault_implementation(model)) do out[#out + 1] = line end
    end
    for _, line in ipairs(observer_implementation(model)) do out[#out + 1] = line end
    out[#out + 1] = "@end"
    out[#out + 1] = ""
    return out
end

local function implementation(models)
    local out = implementation_imports(models)
    out[#out + 1] = ""
    for _, line in ipairs(constants(models)) do out[#out + 1] = line end
    out[#out + 1] = ""
    out[#out + 1] = CATALOG_VALUE
    out[#out + 1] = ""
    for _, model in ipairs(models) do
        if not model.unsupported then
            if model.resolver then
                for _, line in ipairs(resolver_implementation(model)) do out[#out + 1] = line end
            end
            if model.payload then
                for _, line in ipairs(payload_implementation(model)) do out[#out + 1] = line end
            end
            for _, line in ipairs(class_implementation(model)) do out[#out + 1] = line end
        end
    end
    return table.concat(out, "\n") .. "\n"
end

local function declared_classes(root)
    local set = {}
    for _, file in ipairs(os.files(path.join(root, "src", "**.h"))) do
        for name in io.readfile(file):gmatch("@interface%s+(%w+)") do set[name] = true end
        for name in io.readfile(file):gmatch("@protocol%s+(%w+)") do set[name] = true end
    end
    for _, file in ipairs(os.files(path.join(root, "src", "**.m"))) do
        for name in io.readfile(file):gmatch("@implementation%s+(%w+)") do set[name] = true end
    end
    return set
end

function outputs(entries, declared)
    local problems, models, seen = {}, {}, {}
    for _, entry in ipairs(entries) do
        if seen[entry.name] then
            problems[#problems + 1] = entry.name .. ": declared twice"
        else
            seen[entry.name] = true
            local model = entry_model(entry, problems, declared)
            if model then models[#models + 1] = model end
        end
    end
    local result = {
        ["TGNotificationCatalog.h"] = header(models),
        ["TGNotificationCatalog.m"] = implementation(models),
    }
    return result, problems, models
end

function build(root)
    local spec = import("spec", {rootdir = HERE})
    return outputs(spec.entries(), declared_classes(root))
end

local function write_if_changed(file, content)
    if os.isfile(file) and io.readfile(file) == content then
        return false
    end
    io.writefile(file, content)
    return true
end

function generate(root, out_dir)
    local result, problems = build(root)
    if #problems > 0 then
        raise("notification catalog: " .. table.concat(problems, "; "))
    end
    os.mkdir(out_dir)
    for _, name in ipairs(sorted_keys(result)) do
        write_if_changed(path.join(out_dir, name), result[name])
    end
    for _, existing in ipairs(os.files(path.join(out_dir, "*"))) do
        if not result[path.filename(existing)] then
            os.rm(existing)
        end
    end
end
