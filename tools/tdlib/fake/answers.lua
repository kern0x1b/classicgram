import("core.base.json")
import("schema", {rootdir = path.join(os.scriptdir(), "..")})

local ESCAPES = {['"'] = '\\"', ["\\"] = "\\\\", ["\n"] = "\\n", ["\r"] = "\\r", ["\t"] = "\\t"}
local CONNECTION_UPDATES = {
    updateConnectionState = {["@type"] = "updateConnectionState", state = {["@type"] = "connectionStateReady"}},
}
local PAGE_SAMPLE = {from = 0, offset = 0, limit = 10}
local PAGED = {updateNewChat = "Chat list", updateSavedMessagesTopic = "Saved Messages topic"}
local ELEMENT_TYPE = "^vector<(.+)>$"

local function sorted_keys(tbl)
    local keys = {}
    for key in pairs(tbl) do
        keys[#keys + 1] = key
    end
    table.sort(keys, function(a, b)
        return tostring(a) < tostring(b)
    end)
    return keys
end

local function is_array(value)
    for key in pairs(value) do
        if type(key) ~= "number" then
            return false
        end
    end
    return true
end

local function objc_string(text)
    return '@"' .. (text:gsub('[\\"\n\r\t]', ESCAPES)) .. '"'
end

local function objc_value(value, as_dict)
    local kind = type(value)
    if kind == "string" then
        return objc_string(value)
    elseif kind == "boolean" then
        return value and "@YES" or "@NO"
    elseif kind == "userdata" then
        return "[NSNull null]"
    elseif kind == "number" then
        if math.floor(value) == value then
            return string.format("@(%d)", value)
        end
        return string.format("@(%.17g)", value)
    end
    local items = {}
    if not as_dict and is_array(value) then
        for index = 1, #value do
            items[index] = objc_value(value[index])
        end
        return "@[" .. table.concat(items, ", ") .. "]"
    end
    for _, key in ipairs(sorted_keys(value)) do
        items[#items + 1] = objc_string(key) .. ": " .. objc_value(value[key])
    end
    return "@{" .. table.concat(items, ", ") .. "}"
end

local function lower_first(text)
    return text:sub(1, 1):lower() .. text:sub(2)
end

local function humanise(text)
    local spaced = text:gsub("(%u)", " %1"):lower():gsub("^%s+", "")
    return spaced:sub(1, 1):upper() .. spaced:sub(2)
end

local function snake(text)
    return (text:gsub("(%u)", function(letter)
        return "_" .. letter:lower()
    end))
end

local function field_named(fn_or_ctor, name)
    for _, f in ipairs(fn_or_ctor.fields) do
        if f.name == name then
            return f
        end
    end
    return nil
end

local function find_field(fn, op, predicate)
    for _, f in ipairs(fn.fields) do
        if predicate(op[f.name], f) then
            return f.name
        end
    end
    return nil
end

local function children(node)
    local out = {}
    if is_array(node) then
        for index = 1, #node do
            out[#out + 1] = node[index]
        end
    else
        for _, key in ipairs(sorted_keys(node)) do
            out[#out + 1] = node[key]
        end
    end
    return out
end

local function find_deep(node, match)
    if type(node) ~= "table" then
        return nil
    end
    if match(node) then
        return node
    end
    for _, child in ipairs(children(node)) do
        local found = find_deep(child, match)
        if found then
            return found
        end
    end
    return nil
end

local function of_type(name)
    return function(node)
        return node["@type"] == name
    end
end

local function load_world(projectdir)
    local world = {objects = {}, messages = {}, groups = {}}
    local files = os.files(path.join(projectdir, "demo", "scenario", "*.jsonl"))
    table.sort(files)
    for _, file in ipairs(files) do
        local name = path.filename(file)
        for line in io.readfile(file):gmatch("[^\n]+") do
            local object = json.decode(line)
            world.objects[#world.objects + 1] = object
            if name == "messages.jsonl" then
                world.messages[#world.messages + 1] = object
            end
        end
        if name:find("^group_") then
            local first = io.readfile(file):match("[^\n]+")
            world.groups[#world.groups + 1] = {chat_id = -tonumber(name:match("%d+")), member = json.decode(first)}
        end
    end
    return world
end

local function world_find(world, match)
    for _, object in ipairs(world.objects) do
        local found = find_deep(object, match)
        if found then
            return found
        end
    end
    return nil
end

local function require_value(value, what)
    if value == nil then
        raise("demo answers: the world has no " .. what)
    end
    return value
end

local function element_type(typ)
    return typ:match(ELEMENT_TYPE)
end

local function entity_of_result(tl, overlay, result)
    for _, ctor in ipairs(tl.classes[result] or {}) do
        if overlay.entities[ctor.name] then
            return ctor.name
        end
    end
    return nil
end

local function plan(name, fn, op, tl, overlay)
    local result = fn.result
    if op["x-fake-effect"] == "write" then
        return {kind = result == "Ok" and "write-ok" or "write-refused"}
    end
    if op["x-fake-literal"] ~= nil then
        return {kind = "literal", literal = op["x-fake-literal"]}
    elseif op["x-fake-world"] then
        return {kind = "world", ctor = op["x-fake-world"]}
    elseif op["x-fake-error"] then
        return {kind = "error", what = op["x-fake-error"].what}
    elseif op["x-fake-reads"] then
        return {kind = "state"}
    elseif op["x-fake-account"] then
        return {kind = "account"}
    elseif op["x-fake-derive"] then
        return {kind = "derive", rule = op["x-fake-derive"]}
    elseif op["x-fake-list"] then
        local list = op["x-fake-list"]
        local item = list.entity or list.inline
        if list.entity and list.sort == "date" then
            return {kind = "nearest"}
        elseif list.entity and tl.classes[result] then
            for _, ctor in ipairs(tl.classes[result]) do
                if ctor.name == list.entity then
                    return {kind = "first"}
                end
            end
        end
        return {kind = "list"}
    end
    for _, f in ipairs(fn.fields) do
        local table_name = op[f.name]["x-fake-table"]
        if table_name then
            return {kind = "table", table = table_name, field = f.name}
        end
    end
    if result == "Ok" then
        return {kind = "ok"}
    end
    if op["x-fake-via"] then
        return {kind = "entity"}
    end
    local has_key = find_field(fn, op, function(ann) return ann["x-fake-key"] ~= nil end) ~= nil
    if has_key and entity_of_result(tl, overlay, result) then
        return {kind = "entity"}
    end
    return {kind = "owned"}
end

local function describe_list(name, fn, op, tl, overlay, kind)
    local list = op["x-fake-list"]
    local item = list.entity or list.inline
    local d = {}
    for _, f in ipairs(fn.fields) do
        local ann = op[f.name]
        if ann["x-fake-page"] then
            d[ann["x-fake-page"]] = f.name
        end
        if ann["x-fake-filter"] then
            d.query = f.name
        end
    end
    if d.query and d.from then
        d.paging = "search"
    elseif d.from then
        d.paging = "history"
    elseif d.offset and d.limit then
        d.paging = "slice"
    elseif d.limit then
        d.paging = "limit"
    end
    if d.paging == "search" then
        d.filterField = find_field(fn, op, function(_, f) return f.name == "filter" end)
    end
    if list.scope then
        d.scope = list.scope
    end
    local scope_key = list.scope and op[list.scope]["x-fake-key"]
    if list.inline then
        if not list.scope then
            d.base = "worldObjects"
            d.type = item
            local ctor = nil
            for _, c in ipairs(tl.constructors) do
                if c.name == item then
                    ctor = c
                end
            end
            d.match = find_field(fn, op, function(ann, f)
                local literal = ann["x-fake-literal"]
                return type(literal) == "table" and literal["@type"] ~= nil and field_named(ctor, f.name) ~= nil
            end)
        elseif scope_key == "supergroup" then
            d.base = "supergroupMembers"
            d.type = item
        else
            d.base = "none"
        end
    elseif item == "message" then
        if not list.scope then
            d.base = "allMessages"
        elseif scope_key == "chat" then
            d.base = "chatMessages"
        else
            d.base = "savedTopicMessages"
        end
    elseif item == "chat" then
        d.base = "chatsInList"
        d.chatList = find_field(fn, op, function(_, f) return f.type == "ChatList" end)
    else
        d.base = "entities"
        d.type = item
    end
    if list.where then
        d.where = list.where
    end
    if list.filter == "pinned" then
        d.pinned = true
    end
    if list.sort == "id-desc" or list.sort == "id-asc" or list.sort == "current-first" then
        d.sort = list.sort
    end
    if kind == "nearest" or kind == "first" then
        d.notFound = overlay.entities[item].display
        if kind == "first" then
            d.first = true
        else
            d.nearest = find_field(fn, op, function(_, f) return f.name == "date" end)
        end
        return d
    end
    local wrapper = require_value(tl.classes[fn.result] and tl.classes[fn.result][1], "wrapper of " .. name)
    d.wrapper = wrapper.name
    local constants = {}
    for _, f in ipairs(wrapper.fields) do
        local element = element_type(f.type)
        if element and (list.field == nil or list.field == f.name) and (element == item or element == "int53") then
            d.list = f.name
            if element == "int53" then
                d.ids = true
            end
        end
        if f.name == "count" or f.name == "total_count" then
            d.count = f.name
        end
        if f.name == "next_from_message_id" or f.name == "next_offset" then
            d.next = f.name
        end
        if list.fields and list.fields[f.name] ~= nil then
            constants[f.name] = list.fields[f.name]
        end
    end
    for _ in pairs(constants) do
        d.constants = constants
        break
    end
    return d
end

local function request_value(name, fn, op, ctx)
    local values = {}
    for _, f in ipairs(fn.fields) do
        local ann = op[f.name]
        local value = nil
        if ann["x-fake-literal"] ~= nil then
            value = ann["x-fake-literal"]
        elseif ann["x-fake-page"] then
            value = PAGE_SAMPLE[ann["x-fake-page"]]
        elseif ann["x-fake-filter"] then
            value = "a"
        elseif ann["x-fake-table"] then
            value = ctx.table_sample(ann["x-fake-table"])
        elseif ann["x-fake-key"] then
            value = ctx.key_sample(ann["x-fake-key"], f.name, ann, op)
        end
        values[f.name] = value
    end
    return values
end

local function sample_context(world, op, tl, result)
    local pinned_only = op["x-fake-list"] and op["x-fake-list"].filter == "pinned"
    local message = nil
    for _, candidate in ipairs(world.messages) do
        if not pinned_only or candidate.is_pinned then
            message = candidate
            break
        end
    end
    message = require_value(message, "message to sample")
    local ctx = {}
    ctx.chat_id = message.chat_id
    ctx.message = message
    if result == "ChatMember" then
        local group = require_value(world.groups[1], "group file to sample a member")
        ctx.chat_id = group.chat_id
        ctx.member = group.member
    end
    ctx.table_sample = function(table_name)
        if table_name == "option" then
            return require_value(world_find(world, of_type("updateOption")), "option").name
        elseif table_name == "scopeNotificationSettings" then
            local update = require_value(world_find(world, of_type("updateScopeNotificationSettings")), "scope settings")
            return {["@type"] = update.scope["@type"]}
        elseif table_name == "privacySetting" then
            local update = require_value(world_find(world, of_type("updateUserPrivacySettingRules")), "privacy rules")
            return {["@type"] = update.setting["@type"]}
        end
        return require_value(world_find(world, of_type("chatFolder")), "chat folder").id
    end
    ctx.key_sample = function(key, field, ann, operation)
        if key == "chat" then
            return ctx.chat_id
        elseif key == "message" then
            return message.id
        elseif key == "messageSender" then
            return ctx.member.member_id
        elseif key == "user" and operation["x-fake-via"] == "private-chat" then
            return require_value(world_find(world, function(node)
                return node["@type"] == "chat" and node.type ~= nil and node.type["@type"] == "chatTypePrivate"
            end), "private chat").type.user_id
        elseif key:find(".", 1, true) then
            local entity, sub = key:match("^([%w_]+)%.([%w_]+)$")
            return require_value(world_find(world, of_type(entity)), entity)[sub]
        end
        local update = world_find(world, of_type("update" .. result))
        if update and update[snake(key) .. "_id"] ~= nil then
            return update[snake(key) .. "_id"]
        end
        return require_value(world_find(world, of_type(key)), key).id
    end
    return ctx
end

local function responder_clause(name, op, fn, tl, overlay, p)
    local lines = {}
    local function add(text)
        lines[#lines + 1] = text
    end
    local sets = op["x-fake-sets"]
    if sets and sets.authorization then
        add(string.format("session.authorizationState = %s;", objc_string(sets.authorization)))
    end
    for _, update in ipairs(op["x-fake-after"] or {}) do
        if PAGED[update] then
            add(string.format("NSArray<NSDictionary *> *page = [session.index loadPageOf:%s request:request announced:session.announced];", objc_string(update)))
            add(string.format("if (!page) return TGDemoTD_error(404, %s);", objc_string(PAGED[update] .. " not found")))
            add("for (NSDictionary *update in page) [session enqueueAfterAnswer:update];")
        elseif update == "updateAuthorizationState" then
            if not sets then
                raise("demo answers: " .. name .. " enqueues an authorization update without a state")
            end
            add(string.format("[session enqueueAfterAnswer:%s];", objc_value({["@type"] = update, authorization_state = {["@type"] = sets.authorization}})))
        elseif CONNECTION_UPDATES[update] then
            add(string.format("[session enqueueAfterAnswer:%s];", objc_value(CONNECTION_UPDATES[update])))
        else
            add(string.format("for (NSDictionary *update in [session.index updatesAfter:%s request:request]) [session enqueueAfterAnswer:update];", objc_string(update)))
        end
    end
    local kind = p.kind
    local expression
    if kind == "write-ok" or kind == "ok" then
        expression = "TGDemoTD_ok()"
    elseif kind == "write-refused" then
        expression = 'TGDemoTD_error(403, @"demo: read-only")'
    elseif kind == "literal" then
        expression = objc_value(p.literal)
    elseif kind == "world" then
        expression = string.format("[session.index answerSingleton:%s what:%s]", objc_string(p.ctor), objc_string(humanise(p.ctor)))
    elseif kind == "error" then
        expression = string.format("TGDemoTD_error(404, %s)", objc_string(p.what .. " not found"))
    elseif kind == "state" then
        expression = "@{@\"@type\": session.authorizationState}"
    elseif kind == "account" then
        expression = string.format("[session.index answerEntity:[session.index entityOfType:@\"user\" key:[session.index accountID]] what:@\"User\"]")
    elseif kind == "derive" then
        expression = string.format("[session.index answerForDerivation:%s request:request]", objc_string(p.rule))
    elseif kind == "list" or kind == "first" or kind == "nearest" then
        expression = string.format("[session.index answerForList:%s request:request]", objc_value(describe_list(name, fn, op, tl, overlay, kind)))
    elseif kind == "table" then
        expression = string.format("[session.index answerTable:%s key:request[%s] what:%s]", objc_string(p.table), objc_string(p.field), objc_string(overlay.tables[p.table].display))
    elseif kind == "owned" then
        local key_field = find_field(fn, op, function(ann) return ann["x-fake-key"] ~= nil and ann["x-fake-key"] ~= "messageSender" end)
        local member_field = find_field(fn, op, function(ann) return ann["x-fake-key"] == "messageSender" end)
        expression = string.format("[session.index answerOwned:%s key:request[%s] member:%s what:%s]", objc_string(lower_first(fn.result)), objc_string(key_field), member_field and string.format("request[%s]", objc_string(member_field)) or "nil", objc_string(humanise(fn.result)))
    elseif kind == "entity" then
        local entity = entity_of_result(tl, overlay, fn.result)
        if op["x-fake-via"] == "private-chat" then
            local user_field = find_field(fn, op, function(ann) return ann["x-fake-key"] == "user" end)
            expression = string.format("[session.index answerEntity:[session.index privateChatWithUserID:request[%s]] what:@\"Chat\"]", objc_string(user_field))
        else
            local field, key = nil, nil
            for _, f in ipairs(fn.fields) do
                local value = op[f.name]["x-fake-key"]
                if value and (value == entity or value:find(entity .. ".", 1, true) == 1) then
                    field, key = f.name, value
                    break
                end
            end
            local found
            if key:find(".", 1, true) then
                found = string.format("[session.index entityOfType:%s field:%s value:request[%s]]", objc_string(entity), objc_string(key:match("%.([%w_]+)$")), objc_string(field))
            elseif entity == "message" then
                local within = op[field]["x-fake-within"]
                if not within then
                    raise("demo answers: " .. name .. " reads a message without a chat")
                end
                found = string.format("[session.index messageWithID:request[%s] inChat:request[%s]]", objc_string(field), objc_string(within))
            else
                found = string.format("[session.index entityOfType:%s key:request[%s]]", objc_string(entity), objc_string(field))
            end
            expression = string.format("[session.index answerEntity:%s what:%s]", found, objc_string(overlay.entities[entity].display))
        end
    else
        raise("demo answers: no answer kind for " .. name)
    end
    local body = {}
    for _, line in ipairs(lines) do
        body[#body + 1] = "        " .. line
    end
    body[#body + 1] = "        return " .. expression .. ";"
    return string.format("    if ([type isEqualToString:%s]) {\n%s\n    }\n", objc_string(name), table.concat(body, "\n"))
end

local function responder_source(projectdir, tl, overlay)
    local names = {}
    for name in pairs(overlay.operations) do
        names[#names + 1] = name
    end
    table.sort(names)
    local fns = {}
    for _, f in ipairs(tl.functions) do
        fns[f.name] = f
    end
    local out = {
        '#import "tg_demo_session.h"',
        '#import "tg_demo_index.h"',
        '#import "tg_demo_typed.h"',
        "",
        "NSDictionary *TGDemoRespond(TGDemoSession *session, NSString *type, NSDictionary *request) {",
    }
    local plans = {}
    for _, name in ipairs(names) do
        local fn = fns[name]
        local op = overlay.operations[name]
        local p = plan(name, fn, op, tl, overlay)
        plans[name] = p
        out[#out + 1] = responder_clause(name, op, fn, tl, overlay, p)
    end
    out[#out + 1] = '    return TGDemoTD_error(501, [NSString stringWithFormat:@"demo: %@ is not mocked", type]);'
    out[#out + 1] = "}"
    out[#out + 1] = ""
    local mocked = {}
    for _, name in ipairs(names) do
        mocked[#mocked + 1] = objc_string(name)
    end
    local all = {}
    for _, f in ipairs(tl.functions) do
        all[#all + 1] = objc_string(f.name)
    end
    local entities = {}
    for entity in pairs(overlay.entities) do
        if entity ~= "message" then
            entities[#entities + 1] = entity
        end
    end
    table.sort(entities)
    local entity_objc = {}
    for _, entity in ipairs(entities) do
        entity_objc[#entity_objc + 1] = objc_string(entity)
    end
    out[#out + 1] = "NSArray<NSString *> *TGDemoMockedFunctionNames(void) {"
    out[#out + 1] = "    return @[" .. table.concat(mocked, ", ") .. "];"
    out[#out + 1] = "}"
    out[#out + 1] = ""
    out[#out + 1] = "NSArray<NSString *> *TGDemoFunctionNames(void) {"
    out[#out + 1] = "    return @[" .. table.concat(all, ", ") .. "];"
    out[#out + 1] = "}"
    out[#out + 1] = ""
    out[#out + 1] = "NSArray<NSString *> *TGDemoEntityTypeNames(void) {"
    out[#out + 1] = "    return @[" .. table.concat(entity_objc, ", ") .. "];"
    out[#out + 1] = "}"
    out[#out + 1] = ""
    out[#out + 1] = "NSString *TGDemoInitialAuthorizationStateName(void) {"
    out[#out + 1] = "    return " .. objc_string(overlay.states.authorization.initial) .. ";"
    out[#out + 1] = "}"
    return table.concat(out, "\n") .. "\n", plans
end

local function contract_source(projectdir, tl, overlay, plans, world)
    local fns = {}
    for _, f in ipairs(tl.functions) do
        fns[f.name] = f
    end
    local names = {}
    for name in pairs(overlay.operations) do
        names[#names + 1] = name
    end
    table.sort(names)
    local cases = {}
    for _, name in ipairs(names) do
        local fn = fns[name]
        local op = overlay.operations[name]
        local p = plans[name]
        local ctx = sample_context(world, op, tl, fn.result)
        local request = request_value(name, fn, op, ctx)
        local expect = "decodes"
        if p.kind == "error" or p.kind == "write-refused" then
            expect = "error"
        end
        cases[#cases + 1] = {["function"] = name, expect = expect, request = request}
    end
    local out = {
        "#import <Foundation/Foundation.h>",
        "",
        "NSArray<NSDictionary *> *TGDemoContractCaseList(void) {",
        "    return @[",
    }
    for _, case in ipairs(cases) do
        out[#out + 1] = string.format("        @{@\"function\": %s, @\"expect\": %s, @\"request\": %s},", objc_string(case["function"]), objc_string(case.expect), objc_value(case.request, true))
    end
    out[#out + 1] = "    ];"
    out[#out + 1] = "}"
    return table.concat(out, "\n") .. "\n"
end

function outputs(projectdir)
    local tl = schema.parse(io.readfile(path.join(projectdir, "tdlib", "td_api.tl")))
    local overlay = json.decode(io.readfile(path.join(projectdir, "tdlib", "fake.json")))
    local responder, plans = responder_source(projectdir, tl, overlay)
    local world = load_world(projectdir)
    return {
        ["tg_demo_responder.m"] = responder,
        ["tg_demo_contract_cases.m"] = contract_source(projectdir, tl, overlay, plans, world),
    }
end
