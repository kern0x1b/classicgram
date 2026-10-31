import("model", {rootdir = os.scriptdir()})
import("route_spec", {rootdir = os.scriptdir()})

local UNKNOWN = "Unknown"
local IGNORED = "Ignored"
local SPEC = "tools/tdlib/route_spec.lua"

local function sorted_keys(map)
    local keys = {}
    for key in pairs(map) do
        table.insert(keys, key)
    end
    table.sort(keys)
    return keys
end

local function lower_first(text)
    return text:sub(1, 1):lower() .. text:sub(2)
end

local function update_items(m)
    local items = {}
    for _, item in ipairs(m.parsed.constructors) do
        if item.result == "Update" and m.decode[item.name] then
            items[model.capitalize(item.name)] = item
        end
    end
    return items
end

local function chat_id_field(item)
    for _, field in ipairs(item.fields) do
        if field.name == "chat_id" and field.type == "int53" then
            return field
        end
    end
    return nil
end

function group_map(spec)
    local map = {}
    for _, entry in ipairs(spec.groups) do
        for i = 2, #entry do
            map[entry[i]] = entry[1]
        end
    end
    return map
end

function check(m, spec)
    if spec.groups[1][1] ~= "None" then
        raise("feature-routes: the first group in " .. SPEC .. " must be None, which carries Unknown")
    end
    local items, routed, count = update_items(m), {}, 0
    for _, entry in ipairs(spec.groups) do
        for i = 2, #entry do
            local kind = entry[i]
            if routed[kind] then
                raise(string.format("feature-routes: %s is routed to both %s and %s in %s", kind, routed[kind], entry[1], SPEC))
            end
            if kind ~= UNKNOWN and not items[kind] then
                raise(string.format("feature-routes: %s is not an update the schema decodes; remove it from %s", kind, SPEC))
            end
            routed[kind] = entry[1]
            count = count + 1
        end
    end
    if not routed[UNKNOWN] then
        raise("feature-routes: Unknown is not routed; it belongs to the None group in " .. SPEC)
    end
    for _, label in ipairs(sorted_keys(items)) do
        if not routed[label] then
            raise(string.format("feature-routes: %s is not routed; add it to a group in %s (Ignored if no client code reads it)", label, SPEC))
        end
    end
    for _, kind in ipairs(spec.chat_ids) do
        if not items[kind] or not chat_id_field(items[kind]) then
            raise(string.format("feature-routes: %s is listed as a chat-id kind but carries no chat_id in the schema", kind))
        end
    end
    return {kinds = count, chat_ids = #spec.chat_ids}
end

local function group_enum(spec)
    local lines = {"#import <Foundation/Foundation.h>", "", "typedef NS_ENUM(NSInteger, TGUpdateGroup) {"}
    for index, entry in ipairs(spec.groups) do
        table.insert(lines, string.format("\tTGUpdateGroup%s%s,", entry[1], index == 1 and " = 0" or ""))
    end
    table.insert(lines, "};")
    return table.concat(lines, "\n") .. "\n"
end

local function routes_header()
    return table.concat({
        "#import <Foundation/Foundation.h>",
        '#import "TDUpdate.h"',
        '#import "TGUpdateGroup.h"',
        "",
        "TGUpdateGroup TGUpdateGroupForKind(TDUpdateKind kind);",
        "int64_t TGChatIdOfChatUpdate(TDUpdate *update);",
        "",
    }, "\n")
end

local function group_lines(spec)
    local lines = {"TGUpdateGroup TGUpdateGroupForKind(TDUpdateKind kind) {", "\tswitch (kind) {"}
    for _, entry in ipairs(spec.groups) do
        for i = 2, #entry do
            table.insert(lines, "\t\tcase TDUpdateKind" .. entry[i] .. ":")
        end
        table.insert(lines, "\t\t\treturn TGUpdateGroup" .. entry[1] .. ";")
    end
    table.insert(lines, "\t}")
    table.insert(lines, '\t[TGDecodeFault reportTypeName:@"TDUpdate" source:TGDecodeSourceUpdate reason:@"update kind is not routed"];')
    table.insert(lines, "\treturn TGUpdateGroupNone;")
    table.insert(lines, "}")
    return lines
end

local function chat_id_lines(m, spec, items)
    local chat = {}
    for _, kind in ipairs(spec.chat_ids) do
        chat[kind] = true
    end
    local lines = {"int64_t TGChatIdOfChatUpdate(TDUpdate *update) {", "\tswitch (update.kind) {"}
    local property = model.property_name("chat_id")
    for _, kind in ipairs(spec.chat_ids) do
        table.insert(lines, "\t\tcase TDUpdateKind" .. kind .. ":")
        table.insert(lines, string.format("\t\t\treturn ((%s *)update).%s;", m.ctor_class[items[kind].name], property))
    end
    local labels = {UNKNOWN}
    for label in pairs(items) do
        table.insert(labels, label)
    end
    table.sort(labels)
    for _, label in ipairs(labels) do
        if not chat[label] then
            table.insert(lines, "\t\tcase TDUpdateKind" .. label .. ":")
        end
    end
    table.insert(lines, "\t\t\tbreak;")
    table.insert(lines, "\t}")
    table.insert(lines, '\t[TGDecodeFault reportTypeName:@"TDUpdate" source:TGDecodeSourceUpdate reason:@"update carries no chat id"];')
    table.insert(lines, "\treturn 0;")
    table.insert(lines, "}")
    return lines
end

local function routes_implementation(m, spec)
    local items = update_items(m)
    local lines = {'#import "TGUpdateRoutes.h"', '#import "TDLib.h"', '#import "TGDecodeFault.h"', "", '#pragma clang diagnostic error "-Wswitch"', ""}
    for _, line in ipairs(group_lines(spec)) do
        table.insert(lines, line)
    end
    table.insert(lines, "")
    for _, line in ipairs(chat_id_lines(m, spec, items)) do
        table.insert(lines, line)
    end
    return table.concat(lines, "\n") .. "\n"
end

local function table_header(spec)
    local lines = {'#import "TGUpdateGroup.h"', "", "typedef struct {", "\tconst char *type;", "\tTGUpdateGroup group;", "} TGUpdateRouteEntry;", "",
        "static const TGUpdateRouteEntry TGUpdateRouteEntries[] = {"}
    for _, entry in ipairs(spec.groups) do
        if entry[1] ~= "None" and entry[1] ~= IGNORED then
            for i = 2, #entry do
                table.insert(lines, string.format('\t{"%s", TGUpdateGroup%s},', lower_first(entry[i]), entry[1]))
            end
        end
    end
    table.insert(lines, "};")
    table.insert(lines, "")
    table.insert(lines, "static const size_t TGUpdateRouteEntryCount = sizeof(TGUpdateRouteEntries) / sizeof(TGUpdateRouteEntries[0]);")
    return table.concat(lines, "\n") .. "\n"
end

function files(m, spec)
    check(m, spec)
    return {
        ["TGUpdateGroup.h"] = group_enum(spec),
        ["TGUpdateRoutes.h"] = routes_header(),
        ["TGUpdateRoutes.m"] = routes_implementation(m, spec),
        ["TGUpdateRouteTable.h"] = table_header(spec),
    }
end
