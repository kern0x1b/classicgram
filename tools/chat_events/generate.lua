import("tools.tdlib.model", {rootdir = os.projectdir()})
import("tools.tdlib.schema", {rootdir = os.projectdir()})
import("tools.strings.catalogue", {rootdir = os.projectdir()})
import("tools.strings.strings_file", {rootdir = os.projectdir()})
import("spec", {rootdir = os.scriptdir()})

local SCHEMA = path.join("tdlib", "td_api.tl")
local ENGLISH = path.join("src", "Resources", "Localization", "en.lproj", "Localizable.strings")
local OUT = path.join("build", "generated", "chat_events")
local CLASS = "ChatEventAction"
local PREFIX = "ChatEvents."
local UNKNOWN = "UnknownAction"
local UNRESOLVED = "UnknownMemberName"
local TEXT_SAMPLE = "Sample"
local NUMBER_SAMPLE = 30
local NUMBER_TYPES = {int32 = true, int53 = true, int64 = true}
local WIDTH = 120

local function write_if_changed(file, content)
    if os.isfile(file) and io.readfile(file) == content then
        return false
    end
    io.writefile(file, content)
    return true
end

local function sorted_keys(map)
    local keys = {}
    for key in pairs(map) do
        table.insert(keys, key)
    end
    table.sort(keys)
    return keys
end

local function key_problem(cat, key, count)
    local info = cat.by_key[PREFIX .. key]
    if not info then
        return PREFIX .. key .. " is not a key of en.lproj"
    end
    local takes = info.types and #info.types or 0
    if takes ~= count then
        return string.format("%s takes %d argument(s) where the spec passes %d", PREFIX .. key, takes, count)
    end
end

local function accessor(key)
    return catalogue.accessor_name(PREFIX .. key)
end

local function call(name, arguments)
    return string.format("%s(%s)", name, table.concat(arguments, ", "))
end

local function append(list, items)
    table.move(items, 1, #items, #list + 1, list)
    return list
end

local function case_lines(member, expression)
    local head = "\t\tcase " .. member .. ":"
    local line = head .. " return " .. expression .. ";"
    if #(line:gsub("\t", "    ")) <= WIDTH then
        return {line}
    end
    return {head, "\t\t\treturn " .. expression .. ";"}
end

local function shape_problem(item, entry)
    local shapes = {}
    for _, name in ipairs({"helper", "choose", "key"}) do
        if entry[name] then
            table.insert(shapes, name)
        end
    end
    if #shapes ~= 1 then
        return item.name .. " needs exactly one of helper, choose or key in the spec, got " .. #shapes
    end
    if entry.text and shapes[1] ~= "key" then
        return item.name .. " takes a text field only with key"
    end
    if shapes[1] == "choose" and not (entry.yes and entry.no) then
        return item.name .. " chooses by " .. entry.choose .. " and needs both yes and no keys"
    end
end

local function row(name, present, key, actor, target, text)
    local json = {string.format('@"@type" : @"%s"', name)}
    if present then
        table.insert(json, string.format('@"%s" : %s', present.field, present.value))
    end
    local fields = {
        string.format('@"action" : @{%s}', table.concat(json, ", ")),
        string.format('@"key" : @"%s"', key),
        string.format('@"actor" : %s', actor and "@YES" or "@NO"),
        string.format('@"target" : %s', target and "@YES" or "@NO"),
    }
    if text then
        table.insert(fields, string.format('@"text" : @"%s"', text))
    end
    return string.format("\t\t@{%s},", table.concat(fields, ", "))
end

local function field_named(item, name)
    for _, field in ipairs(item.fields) do
        if field.name == name then
            return field
        end
    end
end

local function property(m, item, field)
    return string.format("((%s *)action).%s", m.ctor_class[item.name], model.property_name(field.name))
end

local function present_value(parsed, field)
    if field.type == "Bool" then
        return "@YES"
    end
    if NUMBER_TYPES[field.type] then
        return "@1"
    end
    if parsed.by_name[field.type] then
        return string.format('@{@"@type" : @"%s"}', field.type)
    end
end

local function text_argument(m, item, field)
    local value = property(m, item, field)
    if field.type == "string" then
        return value .. ' ?: @""', string.format('@"%s"', TEXT_SAMPLE), TEXT_SAMPLE
    end
    return string.format("[@(%s) stringValue]", value), "@" .. NUMBER_SAMPLE, tostring(NUMBER_SAMPLE)
end

local function covered_case(problem, m, parsed, cat, item, entry, rows)
    local name = item.name
    local member = m.class_class[CLASS] .. "Kind" .. model.capitalize(name)
    local targets = entry.target and {"targetName"} or {}
    local shape = shape_problem(item, entry)
    if shape then
        problem(shape)
        return {}
    end
    if entry.helper then
        local arguments = {"action", "who"}
        table.move(targets, 1, #targets, 3, arguments)
        return case_lines(member, call(entry.helper, arguments))
    end
    if entry.choose then
        local field = field_named(item, entry.choose)
        if not field then
            problem(name .. " has no field " .. entry.choose)
            return {}
        end
        local value = present_value(parsed, field)
        if not value then
            problem(name .. " field " .. entry.choose .. " has no sample value")
            return {}
        end
        local arguments = {"who"}
        table.move(targets, 1, #targets, 2, arguments)
        for _, key in ipairs({entry.yes, entry.no}) do
            local found = key_problem(cat, key, #arguments)
            if found then
                problem(name .. ": " .. found)
            end
        end
        table.insert(rows, row(name, {field = entry.choose, value = value}, entry.yes, true, entry.target, nil))
        table.insert(rows, row(name, nil, entry.no, true, entry.target, nil))
        local expression = string.format("%s ? %s : %s", property(m, item, field),
            call(accessor(entry.yes), arguments), call(accessor(entry.no), arguments))
        return case_lines(member, expression)
    end
    local arguments = {"who"}
    table.move(targets, 1, #targets, 2, arguments)
    local text_field, text_sample, text_expected
    if entry.text then
        text_field = field_named(item, entry.text)
        if not text_field or not (text_field.type == "string" or NUMBER_TYPES[text_field.type]) then
            problem(name .. " has no string or number field " .. entry.text)
            return {}
        end
        local expression
        expression, text_sample, text_expected = text_argument(m, item, text_field)
        table.insert(arguments, expression)
    end
    local found = key_problem(cat, entry.key, #arguments)
    if found then
        problem(name .. ": " .. found)
        return {}
    end
    if text_field then
        table.insert(rows, row(name, {field = text_field.name, value = text_sample}, entry.key, true, entry.target, text_expected))
    else
        table.insert(rows, row(name, nil, entry.key, true, entry.target, nil))
    end
    return case_lines(member, call(accessor(entry.key), arguments))
end

function plan(schema_text, covered, unsupported, english_text)
    local parsed = schema.parse(schema_text)
    local m = model.build(parsed)
    local cat = catalogue.build(strings_file.parse(english_text, ENGLISH))
    local problems = {}
    local function problem(text)
        table.insert(problems, text)
    end

    local items, by_name = {}, {}
    for _, item in ipairs(parsed.constructors) do
        if item.result == CLASS then
            table.insert(items, item)
            by_name[item.name] = item
        end
    end

    for _, item in ipairs(items) do
        local listed = covered[item.name] ~= nil or unsupported[item.name] ~= nil
        if not listed then
            problem(item.name .. " is neither covered nor listed as unsupported in tools/chat_events/spec.lua")
        elseif covered[item.name] ~= nil and unsupported[item.name] ~= nil then
            problem(item.name .. " is both covered and listed as unsupported")
        end
    end
    for _, name in ipairs(sorted_keys(covered)) do
        if not by_name[name] then
            problem(name .. " is covered but is not a ChatEventAction of the schema")
        end
    end
    for _, name in ipairs(sorted_keys(unsupported)) do
        if not by_name[name] then
            problem(name .. " is listed as unsupported but is not a ChatEventAction of the schema")
        elseif unsupported[name] == "" then
            problem(name .. " is listed as unsupported without a reason")
        end
    end
    local unknown = key_problem(cat, UNKNOWN, 0)
    if unknown then
        problem(unknown)
    end
    local unresolved = key_problem(cat, UNRESOLVED, 0)
    if unresolved then
        problem(unresolved)
    end

    local cases, rows = {}, {}
    local base = m.class_class[CLASS]
    for _, item in ipairs(items) do
        if covered[item.name] then
            append(cases, covered_case(problem, m, parsed, cat, item, covered[item.name], rows))
        elseif unsupported[item.name] then
            append(cases, case_lines(base .. "Kind" .. model.capitalize(item.name), accessor(UNKNOWN) .. "()"))
            table.insert(rows, row(item.name, nil, UNKNOWN, false, false, nil))
        end
    end
    append(cases, case_lines(base .. "KindUnknown", accessor(UNKNOWN) .. "()"))

    local implementation = {
        '#import "TGFlattenChatManagement.h"',
        '#import "TDLib.h"',
        '#import "TGStrings.h"',
        "",
        "NSString *TGCMEventText(TDChatEventAction *action, NSString *who, NSString *target) {",
        "\tNSString *targetName = target.length ? target : " .. accessor(UNRESOLVED) .. "();",
        "\tswitch (action.kind) {",
    }
    append(implementation, cases)
    table.insert(implementation, "\t}")
    table.insert(implementation, "}")

    local listing = {"static NSArray *TGChatEventCoverageRows(void) {", "\treturn @["}
    append(listing, rows)
    table.insert(listing, "\t];")
    table.insert(listing, "}")

    return {
        problems = problems,
        implementation = table.concat(implementation, "\n") .. "\n",
        rows = table.concat(listing, "\n") .. "\n",
        covered = #sorted_keys(covered),
        unsupported = #sorted_keys(unsupported),
    }
end

local function check(root)
    return plan(io.readfile(path.join(root, SCHEMA)), spec.covered(), spec.unsupported(), io.readfile(path.join(root, ENGLISH)))
end

function generate(root, out_dir)
    local result = check(root)
    if #result.problems > 0 then
        raise("%s", "the chat event spec does not agree with the schema:\n  " .. table.concat(result.problems, "\n  "))
    end
    os.mkdir(out_dir)
    local outputs = {["TGChatEventText.m"] = result.implementation, ["TGChatEventCoverageRows.inc"] = result.rows}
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
    return {written = written, unsupported = result.unsupported}
end

function main(mode)
    local root = os.projectdir()
    if mode == "--check" then
        local result = check(root)
        if #result.problems > 0 then
            raise("%s", "the chat event spec does not agree with the schema:\n  " .. table.concat(result.problems, "\n  "))
        end
        print("chat events: every ChatEventAction is covered or listed as unsupported")
        return
    end
    local result = generate(root, path.join(root, OUT))
    print(string.format("generated chat event text into %s (%d file(s) written, %d unsupported)", path.join(root, OUT), result.written, result.unsupported))
end
