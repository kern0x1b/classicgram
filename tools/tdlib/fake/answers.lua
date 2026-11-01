import("core.base.json")
import("schema", {rootdir = path.join(os.scriptdir(), "..")})
import("runtime", {rootdir = os.scriptdir()})

local ESCAPES = {['"'] = '\\"', ["\\"] = "\\\\", ["\n"] = "\\n", ["\r"] = "\\r", ["\t"] = "\\t"}
local PAGE_SAMPLE = {from = 0, offset = 0, limit = 10}
local ELEMENT_TYPE = "^vector<(.+)>$"

local function is_empty(tbl)
    for _ in pairs(tbl) do
        return false
    end
    return true
end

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
        return {kind = "error", what = op["x-fake-error"].what, code = op["x-fake-error"].code}
    elseif op["x-fake-reads"] then
        return {kind = "state"}
    elseif op["x-fake-account"] then
        return {kind = "account"}
    elseif op["x-fake-derive"] then
        return {kind = "derive", rule = op["x-fake-derive"]}
    elseif op["x-fake-list"] then
        local list = op["x-fake-list"]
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

local function list_descriptor(name, fn, op, tl, overlay, kind)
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
    local where = {}
    if list.where then
        for field, value in pairs(list.where) do
            where[field] = value
        end
    end
    if list.filter == "pinned" then
        where.is_pinned = true
    end
    local same = {}
    if list.same then
        for field, value in pairs(list.same) do
            same[field] = value
        end
    end
    local scope_key = list.scope and op[list.scope]["x-fake-key"]
    if list.inline then
        if list.scope and scope_key == "supergroup" then
            d.base = "members"
            d.chat = list.scope
            d.chatBase = overlay.chat_ids.supergroup_base
        elseif not list.scope then
            d.base = "worldObjects"
            d.type = item
            local ctor = nil
            for _, c in ipairs(tl.constructors) do
                if c.name == item then
                    ctor = c
                end
            end
            local match = find_field(fn, op, function(ann, f)
                local literal = ann["x-fake-literal"]
                return type(literal) == "table" and literal["@type"] ~= nil and field_named(ctor, f.name) ~= nil
            end)
            if match then
                same[match .. ".@type"] = match .. ".@type"
            end
        else
            d.base = "none"
        end
    elseif item == "message" then
        if not list.scope then
            d.base = "worldObjects"
            d.type = "message"
        else
            d.base = "messages"
            d.chat = list.account and overlay.account.key or list.scope
        end
    elseif item == "chat" then
        d.base = "chatsInList"
        d.chatList = find_field(fn, op, function(_, f) return f.type == "ChatList" end)
    else
        d.base = "entities"
        d.type = item
    end
    if scope_key == "chat" then
        d.requires = {entity = "chat", keys = {[overlay.entities.chat.key[1]] = list.scope}, missing = overlay.entities.chat.display .. " not found"}
    end
    d.emptyQueryMatches = not (d.base == "worldObjects" and d.type == "message")
    local filter_field = find_field(fn, op, function(_, f) return f.name == "filter" end)
    if d.paging == "search" and filter_field then
        d.pinnedFilter = {path = filter_field .. ".@type", value = overlay.filters.pinned, where = {is_pinned = true}}
    end
    if not is_empty(where) then
        d.where = where
    end
    if not is_empty(same) then
        d.same = same
    end
    if list.sort and overlay.sorts[list.sort] then
        d.sort = overlay.sorts[list.sort]
    end
    d.text = overlay.text_of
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
    if not is_empty(constants) then
        d.constants = constants
    end
    return d
end

local function entity_spec(name, fn, op, overlay, entity)
    local via = op["x-fake-via"]
    if via then
        local rule = overlay.via[via]
        return {entity = rule.entity, where = rule.where, same = rule.same}
    end
    local field, key = nil, nil
    for _, f in ipairs(fn.fields) do
        local value = op[f.name]["x-fake-key"]
        if value and (value == entity or value:find(entity .. ".", 1, true) == 1) then
            field, key = f.name, value
            break
        end
    end
    require_value(field, "key field of " .. name)
    if key:find(".", 1, true) then
        return {entity = entity, same = {[key:match("%.([%w_]+)$")] = field}}
    end
    local key_fields = overlay.entities[entity].key
    local keys = {}
    if entity == "message" then
        local within = require_value(op[field]["x-fake-within"], "chat of " .. name)
        keys[key_fields[1]] = within
        keys[key_fields[2]] = field
    else
        keys[key_fields[1]] = field
    end
    return {entity = entity, keys = keys}
end

local function account_spec(overlay)
    local account = overlay.account
    return {entity = account.entity, keys = {[overlay.entities[account.entity].key[1]] = account.key}}
end

local function owned_spec(fn, op, overlay)
    if fn.result == "ChatMember" then
        local chat = find_field(fn, op, function(ann) return ann["x-fake-key"] == "chat" end)
        local match = overlay.members.match
        return {members = chat, same = {[match] = match}}
    end
    local key = find_field(fn, op, function(ann) return ann["x-fake-key"] ~= nil end)
    return {table = lower_first(fn.result), key = key}
end

local function derive_rule(name, overlay)
    local rule = overlay.derives[name]
    if not rule then
        raise("demo answers: no derive rule for " .. name)
    end
    local out = {name = name}
    for field, value in pairs(rule) do
        out[field] = value
    end
    if rule.link then
        out.links = overlay.links
    end
    if rule.account then
        out.entity = overlay.account.entity
        out.keys = account_spec(overlay).keys
    end
    return out
end

local function announce_rule(name, overlay)
    local rule = overlay.announce[name]
    if not rule then
        raise("demo answers: no announce rule for " .. name)
    end
    local out = {}
    for field, value in pairs(rule) do
        out[field] = value
    end
    if rule.groups then
        out.groups = overlay.chat_groups
    end
    return out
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
        if update == "updateAuthorizationState" then
            if not sets then
                raise("demo answers: " .. name .. " enqueues an authorization update without a state")
            end
            add(string.format("[session enqueueAfterAnswer:%s];", objc_value({["@type"] = update, authorization_state = {["@type"] = sets.authorization}})))
        else
            local rule = announce_rule(update, overlay)
            if rule.literal then
                add(string.format("[session enqueueAfterAnswer:%s];", objc_value(rule.literal)))
            elseif rule.missing then
                add("{")
                add(string.format("    NSArray<NSDictionary *> *page = TGDemoAnnounce(session.index, %s, request, session.announced);", objc_value(rule)))
                add(string.format("    if (!page) return TGDemoTD_error(404, %s);", objc_string(rule.missing)))
                add("    for (NSDictionary *update in page) [session enqueueAfterAnswer:update];")
                add("}")
            else
                add(string.format("for (NSDictionary *update in TGDemoAnnounce(session.index, %s, request, session.announced)) [session enqueueAfterAnswer:update];", objc_value(rule)))
            end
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
        expression = string.format("TGDemoFound([session.index objectsOfType:%s].firstObject, %s)", objc_string(p.ctor), objc_string(humanise(p.ctor)))
    elseif kind == "error" then
        expression = string.format("TGDemoTD_error(%d, %s)", p.code, objc_string(p.what .. " not found"))
    elseif kind == "state" then
        expression = '@{@"@type": session.authorizationState}'
    elseif kind == "account" then
        expression = string.format("TGDemoFound(TGDemoEntity(session.index, %s, request), %s)", objc_value(account_spec(overlay)), objc_string(overlay.entities[overlay.account.entity].display))
    elseif kind == "derive" then
        expression = string.format("TGDemoDerive(session.index, %s, request)", objc_value(derive_rule(p.rule, overlay)))
    elseif kind == "list" or kind == "first" or kind == "nearest" then
        expression = string.format("TGDemoAnswerList(session.index, %s, request)", objc_value(list_descriptor(name, fn, op, tl, overlay, kind)))
    elseif kind == "table" then
        local table_def = overlay.tables[p.table]
        if table_def.singleton then
            expression = string.format("TGDemoFound([session.index objectsOfType:%s].firstObject, %s)", objc_string(p.table), objc_string(table_def.display))
        else
            local key_path = p.field .. (table_def.key and ("." .. table_def.key) or "")
            expression = string.format("TGDemoTable(session.index, %s, TGDemoPath(request, %s), %s, %s)", objc_string(p.table), objc_string(key_path), objc_string(table_def.display), table_def.unmocked and "YES" or "NO")
        end
    elseif kind == "owned" then
        expression = string.format("TGDemoFound(TGDemoOwned(session.index, %s, request), %s)", objc_value(owned_spec(fn, op, overlay)), objc_string(humanise(fn.result)))
    elseif kind == "entity" then
        local entity = op["x-fake-via"] and overlay.via[op["x-fake-via"]].entity or entity_of_result(tl, overlay, fn.result)
        expression = string.format("TGDemoFound(TGDemoEntity(session.index, %s, request), %s)", objc_value(entity_spec(name, fn, op, overlay, entity)), objc_string(overlay.entities[entity].display))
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

local function catalog_source(overlay)
    local keys = {}
    for entity, def in pairs(overlay.entities) do
        keys[entity] = def.key
    end
    return table.concat({
        "NSDictionary<NSString *, NSArray<NSString *> *> *TGDemoEntityKeys(void) {",
        "    return " .. objc_value(keys) .. ";",
        "}",
        "",
        "NSDictionary *TGDemoStoreRules(void) {",
        "    return " .. objc_value(overlay.stores) .. ";",
        "}",
        "",
        "NSArray<NSString *> *TGDemoWorldFileNames(void) {",
        "    return " .. objc_value(overlay.files) .. ";",
        "}",
        "",
        "NSArray<NSString *> *TGDemoDigitFields(void) {",
        "    return " .. objc_value(overlay.digits) .. ";",
        "}",
        "",
        "NSString *TGDemoMembersFileName(id chatID) {",
        "    return [NSString stringWithFormat:@\"%@%lld\", " .. objc_string(overlay.members.file) .. ", llabs([chatID longLongValue])];",
        "}",
        "",
    }, "\n")
end

local function responder_source(tl, overlay)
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
        '#import "tg_demo_query.h"',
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
    out[#out + 1] = "NSArray<NSString *> *TGDemoMockedFunctionNames(void) {"
    out[#out + 1] = "    return @[" .. table.concat(mocked, ", ") .. "];"
    out[#out + 1] = "}"
    out[#out + 1] = ""
    out[#out + 1] = "NSArray<NSString *> *TGDemoFunctionNames(void) {"
    out[#out + 1] = "    return @[" .. table.concat(all, ", ") .. "];"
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
    local responder, plans = responder_source(tl, overlay)
    local world = load_world(projectdir)
    return {
        ["tg_demo_responder.m"] = responder,
        ["tg_demo_contract_cases.m"] = contract_source(projectdir, tl, overlay, plans, world),
        ["tg_demo_query.h"] = runtime.header(),
        ["tg_demo_query.m"] = runtime.source() .. catalog_source(overlay),
    }
end
