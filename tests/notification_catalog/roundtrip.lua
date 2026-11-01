local SAMPLES = {
    int64 = {a = "1001", b = "2002", check = "%s == %s"},
    int32 = {a = "11", b = "22", check = "%s == %s"},
    bool = {a = "YES", b = "NO", check = "%s == %s"},
    double = {a = "0.5", b = "1.5", check = "%s == %s"},
    float = {a = "0.25", b = "2.5", check = "%s == %s"},
    number = {a = "@1001", b = "@2002", check = "[%s isEqualToNumber:%s]"},
    string = {a = "@\"a\"", b = "@\"b\"", check = "[%s isEqualToString:%s]"},
    dictionary = {a = "@{@\"k\": @1}", b = "@{@\"k\": @2}", check = "[%s isEqualToDictionary:%s]"},
    array = {a = "@[@1]", b = "@[@2]", check = "[%s isEqualToArray:%s]"},
}

local SCOPE_NAMES = {scope = true, stickerType = true}

local function is_scope(field)
    return field.name:match("Id$") ~= nil or SCOPE_NAMES[field.name] == true
end

local function class_of(entry)
    return entry.class or (entry.name:gsub("Notification$", ""))
end

local function post_call(class, fields, values)
    local parts = {"[" .. class .. " postObject:nil"}
    for _, field in ipairs(fields) do
        parts[#parts + 1] = field.name .. ":" .. values[field.name]
    end
    return table.concat(parts, " ") .. "];"
end

local function values_for(fields, which, override)
    local values = {}
    for _, field in ipairs(fields) do
        values[field.name] = SAMPLES[field.type][which]
    end
    if override then values[override.name] = SAMPLES[override.type].b end
    return values
end

local function check_line(field, expected)
    local expr = "received." .. field.name
    local check = string.format(SAMPLES[field.type].check, expr, expected)
    return check
end

local function entry_block(entry, lines)
    local class = class_of(entry)
    local fields = entry.fields
    lines[#lines + 1] = "    {"
    lines[#lines + 1] = "        __block " .. class .. "Payload *received = nil;"
    lines[#lines + 1] = "        id token = [" .. class .. " observe:^(" .. class .. "Payload *payload) {"
    lines[#lines + 1] = "            received = payload;"
    lines[#lines + 1] = "        }];"
    lines[#lines + 1] = "        received = nil;"
    lines[#lines + 1] = "        " .. post_call(class, fields, values_for(fields, "a"))
    lines[#lines + 1] = "        if (!received) {"
    lines[#lines + 1] = "            [failures addObject:@\"" .. class .. ": not delivered\"];"
    lines[#lines + 1] = "        } else {"
    for _, field in ipairs(fields) do
        lines[#lines + 1] = "            if (!(" .. check_line(field, SAMPLES[field.type].a) .. "))"
        lines[#lines + 1] = "                [failures addObject:@\"" .. class .. "." .. field.name .. ": not carried\"];"
    end
    lines[#lines + 1] = "        }"
    for _, field in ipairs(fields) do
        if is_scope(field) then
            lines[#lines + 1] = "        received = nil;"
            lines[#lines + 1] = "        " .. post_call(class, fields, values_for(fields, "a", field))
            lines[#lines + 1] = "        if (!received || !(" .. check_line(field, SAMPLES[field.type].b) .. "))"
            lines[#lines + 1] = "            [failures addObject:@\"" .. class .. "." .. field.name .. ": a non-matching id is not carried\"];"
        end
    end
    lines[#lines + 1] = "        [[NSNotificationCenter defaultCenter] removeObserver:token];"
    lines[#lines + 1] = "        checked += 1;"
    lines[#lines + 1] = "    }"
end

local function supported(entry)
    for _, field in ipairs(entry.fields) do
        if not SAMPLES[field.type] then return false, field.name .. " is a " .. field.type .. " field" end
    end
    return true
end

function generate(projectdir, outdir)
    local catalog = import("spec", {rootdir = path.join(projectdir, "tools", "notifications")})
    local lines = {
        "// This file was automatically generated. Do not edit.",
        "",
        "#import \"TGNotificationCatalog.h\"",
        "#import <Foundation/Foundation.h>",
        "",
        "NSArray<NSString *> *TGNotificationCatalogRoundTripRun(NSUInteger *checkedCount, NSArray<NSString *> **skippedNames) {",
        "    NSMutableArray<NSString *> *failures = [NSMutableArray array];",
        "    NSMutableArray<NSString *> *skipped = [NSMutableArray array];",
        "    NSUInteger checked = 0;",
    }
    for _, entry in ipairs(catalog.entries()) do
        if entry.fields and #entry.fields > 0 then
            local class = class_of(entry)
            if entry.system then
                lines[#lines + 1] = "    [skipped addObject:@\"" .. class .. ": a system name only observes\"];"
            else
                local ok, reason = supported(entry)
                if not ok then
                    lines[#lines + 1] = "    [skipped addObject:@\"" .. class .. ": " .. reason .. "\"];"
                else
                    entry_block(entry, lines)
                end
            end
        end
    end
    lines[#lines + 1] = "    *checkedCount = checked;"
    lines[#lines + 1] = "    *skippedNames = skipped;"
    lines[#lines + 1] = "    return failures;"
    lines[#lines + 1] = "}"
    lines[#lines + 1] = ""
    local content = table.concat(lines, "\n")
    os.mkdir(outdir)
    local file = path.join(outdir, "TGNotificationCatalogRoundTrip.m")
    if not (os.isfile(file) and io.readfile(file) == content) then
        io.writefile(file, content)
    end
end
