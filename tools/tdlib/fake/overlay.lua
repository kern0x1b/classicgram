import("core.base.json")
local schema = import("schema", {rootdir = path.join(os.scriptdir(), "..")})

local ROOT = path.join(os.scriptdir(), "..", "..", "..")
local failures = {}

local function fail(...)
    failures[#failures + 1] = string.format(...)
end

local function sorted_keys(tbl)
    local keys = {}
    for key in pairs(tbl or {}) do
        keys[#keys + 1] = key
    end
    table.sort(keys)
    return keys
end

local function is_null(value)
    return type(value) == "userdata"
end

local function describe(value)
    if is_null(value) then
        return "null"
    end
    if type(value) == "table" then
        return "an object"
    end
    return tostring(value)
end

local TL = schema.parse(io.readfile(path.join(ROOT, "tdlib", "td_api.tl")))
local CONSTRUCTORS = {}
local FUNCTIONS = {}
for _, item in ipairs(TL.constructors) do
    CONSTRUCTORS[item.name] = item
end
for _, item in ipairs(TL.functions) do
    FUNCTIONS[item.name] = item
end

local function field_of(item, name)
    for _, f in ipairs(item.fields) do
        if f.name == name then
            return f
        end
    end
    return nil
end

local function element_type(typ)
    return typ:match("^vector<(.+)>$")
end

local SCALARS = {int32 = true, int53 = true, int64 = true, string = true, bytes = true, Bool = true, double = true}
local INTS = {int32 = true, int53 = true, int64 = true}

local function is_required(typ)
    return SCALARS[typ] ~= nil or element_type(typ) ~= nil
end

local function check_value(value, typ, where, errors, request)
    if SCALARS[typ] then
        local ok
        if typ == "Bool" then
            ok = type(value) == "boolean"
        elseif typ == "string" or typ == "bytes" then
            ok = type(value) == "string"
        elseif typ == "double" then
            ok = type(value) == "number"
        elseif typ == "int64" then
            ok = type(value) == "string" and value:match("^%-?%d+$") ~= nil
        else
            ok = type(value) == "number" and value == math.floor(value)
        end
        if not ok then
            errors[#errors + 1] = string.format("%s: %s expected, got %s", where, typ, describe(value))
        end
        return
    end
    local element = element_type(typ)
    if element then
        if type(value) ~= "table" or value["@type"] ~= nil then
            errors[#errors + 1] = string.format("%s: a vector expected, got %s", where, describe(value))
            return
        end
        for index, item in ipairs(value) do
            check_value(item, element, string.format("%s[%d]", where, index), errors, request)
        end
        return
    end
    if is_null(value) then
        if request and (TL.classes[typ] or CONSTRUCTORS[typ]) then
            return
        end
        errors[#errors + 1] = string.format("%s: null is not a value of %s", where, typ)
        return
    end
    if type(value) ~= "table" then
        errors[#errors + 1] = string.format("%s: an object of %s expected, got %s", where, typ, describe(value))
        return
    end
    local ctor
    if TL.classes[typ] then
        local name = value["@type"]
        ctor = type(name) == "string" and CONSTRUCTORS[name] or nil
        if not ctor then
            errors[#errors + 1] = string.format("%s: @type %s is not a constructor", where, tostring(name))
            return
        end
        if ctor.result ~= typ then
            errors[#errors + 1] = string.format("%s: %s is a %s, not a %s", where, ctor.name, ctor.result, typ)
            return
        end
    else
        ctor = CONSTRUCTORS[typ]
        if not ctor then
            errors[#errors + 1] = string.format("%s: type %s is not in td_api.tl", where, typ)
            return
        end
        if value["@type"] ~= nil and value["@type"] ~= typ then
            errors[#errors + 1] = string.format("%s: @type %s, want %s", where, tostring(value["@type"]), typ)
            return
        end
    end
    local known = {}
    for _, f in ipairs(ctor.fields) do
        known[f.name] = true
        local inner = value[f.name]
        if inner == nil then
            if is_required(f.type) then
                errors[#errors + 1] = string.format("%s.%s: required field is missing", where, f.name)
            end
        else
            check_value(inner, f.type, where .. "." .. f.name, errors, request)
        end
    end
    for _, key in ipairs(sorted_keys(value)) do
        if key ~= "@type" and not known[key] then
            errors[#errors + 1] = string.format("%s: %s is not a field of %s", where, key, ctor.name)
        end
    end
end

local function emit(errors, label)
    for _, message in ipairs(errors) do
        fail("%s: %s", label, message)
    end
end

local overlay = json.decode(io.readfile(path.join(ROOT, "tdlib", "fake.json")))
if overlay.format ~= 1 then
    fail("tdlib/fake.json: format is %s, want 1", tostring(overlay.format))
end

local ENTITY = {}
for name, def in pairs(overlay.entities or {}) do
    ENTITY[name] = true
    local ctor = CONSTRUCTORS[name]
    if not ctor then
        fail("entity %s is not a constructor in td_api.tl", name)
    elseif #(def.key or {}) == 0 then
        fail("entity %s declares no key", name)
    else
        for _, key in ipairs(def.key) do
            local f = field_of(ctor, key)
            if not f then
                fail("entity %s: key %s is not a field of %s", name, key, name)
            elseif not INTS[f.type] then
                fail("entity %s: key %s is %s, want an integer", name, key, f.type)
            end
        end
    end
end

local function field_path_exists(path_)
    local type_name, field_name = path_:match("^([%w_]+)%.([%w_]+)$")
    local ctor = type_name and CONSTRUCTORS[type_name]
    return ctor and field_of(ctor, field_name) or nil
end

for _, path_ in ipairs(sorted_keys(overlay.refs)) do
    local target = overlay.refs[path_]
    local f = field_path_exists(path_)
    if not f then
        fail("ref %s is not a field of td_api.tl", path_)
    elseif not INTS[f.type] then
        fail("ref %s has type %s, want an integer id", path_, f.type)
    end
    if not ENTITY[target] then
        fail("ref %s targets %s, which is not an entity", path_, tostring(target))
    end
end

for _, path_ in ipairs(sorted_keys(overlay.inline)) do
    local target = overlay.inline[path_]
    local f = field_path_exists(path_)
    if not f then
        fail("inline %s is not a field of td_api.tl", path_)
    elseif (element_type(f.type) or f.type) ~= target then
        fail("inline %s has type %s, want the entity %s", path_, f.type, tostring(target))
    end
    if not ENTITY[target] then
        fail("inline %s targets %s, which is not an entity", path_, tostring(target))
    end
end

local INVARIANTS = {["inline-owner"] = true, ["unread-count"] = true, ["newest-is-last"] = true, ["sender-is-account"] = true}
for name in pairs(INVARIANTS) do
    if not overlay.invariants[name] then
        fail("invariant %s is not declared", name)
    end
end
for _, name in ipairs(sorted_keys(overlay.invariants)) do
    if not INVARIANTS[name] then
        fail("invariant %s is not one of the four named invariants", name)
    end
    for _, path_ in ipairs(overlay.invariants[name]) do
        if not field_path_exists(path_) then
            fail("invariant %s: %s is not a field of td_api.tl", name, path_)
        end
    end
end

for _, name in ipairs(sorted_keys(overlay.states)) do
    local def = overlay.states[name]
    if not TL.classes[def.class] then
        fail("state %s: class %s does not exist", name, def.class)
    elseif not CONSTRUCTORS[def.initial] or CONSTRUCTORS[def.initial].result ~= def.class then
        fail("state %s: initial %s is not a %s", name, def.initial, def.class)
    end
end

for _, name in ipairs(sorted_keys(overlay.tables)) do
    local answer = overlay.tables[name].answer
    if not TL.classes[answer] then
        fail("table %s: answer %s is not a class in td_api.tl", name, tostring(answer))
    end
end

local SORTS = {["id-desc"] = true, ["id-asc"] = true, position = true, date = true, ["current-first"] = true}
local PAGES = {from = true, offset = true, limit = true}
local OP_KEYS = {
    ["x-fake-effect"] = true, ["x-fake-after"] = true, ["x-fake-list"] = true, ["x-fake-literal"] = true,
    ["x-fake-world"] = true, ["x-fake-error"] = true, ["x-fake-reads"] = true, ["x-fake-sets"] = true,
    ["x-fake-account"] = true, ["x-fake-derive"] = true, ["x-fake-via"] = true,
}
local FIELD_KEYS = {
    ["x-fake-key"] = true, ["x-fake-within"] = true, ["x-fake-page"] = true, ["x-fake-filter"] = true,
    ["x-fake-literal"] = true, ["x-fake-table"] = true,
}
local SOURCE_KEYS = {"x-fake-key", "x-fake-page", "x-fake-filter", "x-fake-literal", "x-fake-table"}
local DERIVES = {["internal-link"] = true, ["user-link"] = true, administrators = true, ["active-stories"] = true}

local function check_field(op_name, f, ann, request_names, errors_out)
    for _, key in ipairs(sorted_keys(ann)) do
        if not FIELD_KEYS[key] then
            fail("%s.%s: unknown annotation %s", op_name, f.name, key)
        end
    end
    local sources = 0
    for _, key in ipairs(SOURCE_KEYS) do
        if ann[key] ~= nil then
            sources = sources + 1
        end
    end
    if sources ~= 1 then
        fail("%s.%s: want one source annotation, found %d", op_name, f.name, sources)
        return
    end
    if ann["x-fake-key"] ~= nil then
        local key = ann["x-fake-key"]
        local entity, field_name = key:match("^([%w_]+)%.([%w_]+)$")
        if key == "messageSender" then
            if f.type ~= "MessageSender" then
                fail("%s.%s: key messageSender needs a MessageSender field, got %s", op_name, f.name, f.type)
            end
        elseif entity then
            local ctor = ENTITY[entity] and CONSTRUCTORS[entity]
            local ff = ctor and field_of(ctor, field_name)
            if not ff or ff.type ~= "string" or f.type ~= "string" then
                fail("%s.%s: key %s is not a string field of an entity", op_name, f.name, key)
            end
        elseif not ENTITY[key] then
            fail("%s.%s: key %s is not an entity", op_name, f.name, key)
        elseif not INTS[element_type(f.type) or f.type] then
            fail("%s.%s: key %s needs an integer field, got %s", op_name, f.name, key, f.type)
        end
    end
    if ann["x-fake-within"] ~= nil then
        if ann["x-fake-key"] == nil or not request_names[ann["x-fake-within"]] then
            fail("%s.%s: x-fake-within %s must name a request field next to a key", op_name, f.name, tostring(ann["x-fake-within"]))
        end
    end
    if ann["x-fake-page"] ~= nil and not PAGES[ann["x-fake-page"]] then
        fail("%s.%s: x-fake-page %s is not from, offset or limit", op_name, f.name, tostring(ann["x-fake-page"]))
    end
    if ann["x-fake-filter"] ~= nil and (ann["x-fake-filter"] ~= "query" or f.type ~= "string") then
        fail("%s.%s: x-fake-filter %s needs a query string field", op_name, f.name, tostring(ann["x-fake-filter"]))
    end
    if ann["x-fake-literal"] ~= nil then
        check_value(ann["x-fake-literal"], f.type, op_name .. "." .. f.name, errors_out, true)
    end
    if ann["x-fake-table"] ~= nil then
        local table_def = overlay.tables[ann["x-fake-table"]]
        if not table_def then
            fail("%s.%s: table %s is not declared", op_name, f.name, tostring(ann["x-fake-table"]))
        end
    end
end

local function check_list(op_name, fn, list, request_names, errors_out)
    if type(list) ~= "table" or (list.entity == nil) == (list.inline == nil) then
        fail("%s: x-fake-list names one of entity or inline", op_name)
        return nil
    end
    local item = list.entity or list.inline
    if list.entity and not ENTITY[list.entity] then
        fail("%s: x-fake-list entity %s is not an entity", op_name, list.entity)
    end
    if list.inline and (ENTITY[list.inline] or not CONSTRUCTORS[list.inline]) then
        fail("%s: x-fake-list inline %s is not an inline constructor", op_name, list.inline)
    end
    if list.sort ~= nil and not SORTS[list.sort] then
        fail("%s: x-fake-list sort %s is not known", op_name, tostring(list.sort))
    end
    if list.scope ~= nil and not request_names[list.scope] then
        fail("%s: x-fake-list scope %s is not a request field", op_name, tostring(list.scope))
    end
    if list.filter ~= nil and list.filter ~= "pinned" and list.filter ~= "query" then
        fail("%s: x-fake-list filter %s is not known", op_name, tostring(list.filter))
    end
    local item_ctor = CONSTRUCTORS[list.entity or list.inline]
    for _, key in ipairs(sorted_keys(list.where)) do
        local f = item_ctor and field_of(item_ctor, key)
        if not f or f.type ~= "Bool" or type(list.where[key]) ~= "boolean" then
            fail("%s: x-fake-list where %s is not a Bool field of %s", op_name, key, item_ctor and item_ctor.name or "?")
        end
    end
    local result_ctors = TL.classes[fn.result] or {}
    if list.entity then
        for _, c in ipairs(result_ctors) do
            if c.name == list.entity then
                if list.sort == "date" then
                    return "nearest"
                end
                return "first"
            end
        end
    end
    if #result_ctors ~= 1 then
        fail("%s: a list answer needs a wrapper with one constructor, %s has %d", op_name, fn.result, #result_ctors)
        return nil
    end
    local wrapper = result_ctors[1]
    local found = false
    local has_count = false
    for _, f in ipairs(wrapper.fields) do
        local element = element_type(f.type)
        if element and (list.field == nil or list.field == f.name) then
            if element == item or (element == "int53" and list.entity and INTS[element]) then
                found = true
            end
        end
        if f.name == "count" or f.name == "total_count" then
            has_count = true
        end
    end
    if not found and not (has_count and list.field == nil) then
        fail("%s: wrapper %s has no vector of %s", op_name, wrapper.name, item)
    end
    for _, key in ipairs(sorted_keys(list.fields)) do
        local f = field_of(wrapper, key)
        if not f then
            fail("%s: x-fake-list field %s is not a field of %s", op_name, key, wrapper.name)
        else
            check_value(list.fields[key], f.type, op_name .. "." .. key, errors_out, false)
        end
    end
    return "list"
end

local function result_entity(result)
    for _, c in ipairs(TL.classes[result] or {}) do
        if ENTITY[c.name] then
            return c.name
        end
    end
    return nil
end

local KIND_COUNT = {}
local FIELD_COUNT = 0
local LITERAL_COUNT = 0

for _, name in ipairs(sorted_keys(overlay.operations)) do
    local op = overlay.operations[name]
    local fn = FUNCTIONS[name]
    if not fn then
        fail("operation %s is not a function in td_api.tl", name)
    else
        local request_names = {}
        for _, f in ipairs(fn.fields) do
            request_names[f.name] = f
        end
        for _, key in ipairs(sorted_keys(op)) do
            if key:sub(1, 6) == "x-fake" then
                if not OP_KEYS[key] then
                    fail("%s: unknown annotation %s", name, key)
                end
            elseif not request_names[key] then
                fail("%s: %s is not a request field", name, key)
            end
        end
        local errors = {}
        local has_key = false
        local table_kind = nil
        for _, f in ipairs(fn.fields) do
            FIELD_COUNT = FIELD_COUNT + 1
            local ann = op[f.name]
            if type(ann) ~= "table" then
                fail("%s.%s: request field has no source", name, f.name)
            else
                check_field(name, f, ann, request_names, errors)
                if ann["x-fake-key"] ~= nil then
                    has_key = true
                end
                if ann["x-fake-table"] ~= nil then
                    table_kind = ann["x-fake-table"]
                end
                if ann["x-fake-literal"] ~= nil then
                    LITERAL_COUNT = LITERAL_COUNT + 1
                end
            end
        end
        emit(errors, name)
        errors = {}

        local effect = op["x-fake-effect"]
        if effect ~= "read" and effect ~= "write" then
            fail("%s: x-fake-effect is %s, want read or write", name, tostring(effect))
        end
        for _, update in ipairs(op["x-fake-after"] or {}) do
            local found = false
            for _, c in ipairs(TL.classes.Update or {}) do
                if c.name == update then
                    found = true
                end
            end
            if not found then
                fail("%s: x-fake-after %s is not an update", name, update)
            end
        end
        for _, state in ipairs(sorted_keys(op["x-fake-sets"])) do
            local def = overlay.states[state]
            local ctor = CONSTRUCTORS[op["x-fake-sets"][state]]
            if not def then
                fail("%s: x-fake-sets names undeclared state %s", name, state)
            elseif not ctor or ctor.result ~= def.class then
                fail("%s: x-fake-sets %s is not a %s", name, tostring(op["x-fake-sets"][state]), def.class)
            end
        end

        local explicit = {}
        for _, key in ipairs({"x-fake-literal", "x-fake-world", "x-fake-error", "x-fake-reads", "x-fake-account", "x-fake-derive", "x-fake-list"}) do
            if op[key] ~= nil then
                explicit[#explicit + 1] = key
            end
        end
        local result = fn.result
        local kind
        if #explicit > 1 then
            fail("%s: more than one answer source: %s", name, table.concat(explicit, ", "))
        elseif effect == "write" then
            if #explicit > 0 then
                fail("%s: a write answers by policy, it takes no answer source", name)
            end
            kind = result == "Ok" and "write-ok" or "write-refused"
        elseif explicit[1] == "x-fake-literal" then
            check_value(op["x-fake-literal"], result, name, errors, false)
            kind = "literal"
        elseif explicit[1] == "x-fake-world" then
            local ctor = CONSTRUCTORS[op["x-fake-world"]]
            if not ctor or ctor.result ~= result then
                fail("%s: x-fake-world %s is not a %s", name, tostring(op["x-fake-world"]), result)
            end
            kind = "world"
        elseif explicit[1] == "x-fake-error" then
            local err = op["x-fake-error"]
            if type(err) ~= "table" or err.code ~= 404 or type(err.what) ~= "string" then
                fail("%s: x-fake-error needs {code: 404, what: <name>}", name)
            end
            kind = "error"
        elseif explicit[1] == "x-fake-reads" then
            local def = overlay.states[op["x-fake-reads"]]
            if not def or def.class ~= result then
                fail("%s: x-fake-reads %s does not answer %s", name, tostring(op["x-fake-reads"]), result)
            end
            kind = "state"
        elseif explicit[1] == "x-fake-account" then
            if op["x-fake-account"] ~= "user" or not result_entity(result) then
                fail("%s: x-fake-account needs the user entity as the answer", name)
            end
            kind = "account"
        elseif explicit[1] == "x-fake-derive" then
            if not DERIVES[op["x-fake-derive"]] then
                fail("%s: x-fake-derive %s is not a known rule", name, tostring(op["x-fake-derive"]))
            end
            kind = "derive"
        elseif explicit[1] == "x-fake-list" then
            kind = check_list(name, fn, op["x-fake-list"], request_names, errors)
        elseif table_kind ~= nil then
            if overlay.tables[table_kind] and overlay.tables[table_kind].answer ~= result then
                fail("%s: table %s answers %s, not %s", name, table_kind, overlay.tables[table_kind].answer, result)
            end
            kind = "table"
        elseif result == "Ok" then
            kind = "ok"
        elseif op["x-fake-via"] ~= nil then
            if op["x-fake-via"] ~= "private-chat" or not has_key or not result_entity(result) then
                fail("%s: x-fake-via %s is not a known path to the answer", name, tostring(op["x-fake-via"]))
            end
            kind = "entity"
        elseif result_entity(result) and has_key then
            kind = "entity"
        elseif has_key and TL.classes[result] then
            kind = "owned"
        end
        if not kind then
            fail("%s: no answer source for %s", name, result)
        else
            KIND_COUNT[kind] = (KIND_COUNT[kind] or 0) + 1
        end
        emit(errors, name)
    end
end

local mocked_path = path.join(ROOT, "tools", "demo", "mocked.lua")
local MOCKED_COUNT = 0
if os.isfile(mocked_path) then
    local mocked = import("mocked", {rootdir = path.join(ROOT, "tools", "demo")})
    local listed = {}
    for _, name in ipairs(mocked.names()) do
        listed[name] = true
    end
    for _, name in ipairs(sorted_keys(listed)) do
        MOCKED_COUNT = MOCKED_COUNT + 1
        if not overlay.operations[name] then
            fail("mocked %s has no operation in tdlib/fake.json", name)
        end
    end
    for _, name in ipairs(sorted_keys(overlay.operations)) do
        if not listed[name] then
            fail("operation %s in tdlib/fake.json is not mocked", name)
        end
    end
end

local APP_USED = {}
for _, pattern in ipairs({"src/**.m", "src/**.mm", "src/**.h"}) do
    for _, file in ipairs(os.files(path.join(ROOT, pattern))) do
        for token in io.readfile(file):gmatch("TD%u[%w_]*") do
            APP_USED[token] = true
        end
    end
end
local used_count, used_mocked, used_unbound = 0, 0, 0
for _, item in ipairs(TL.functions) do
    local class_name = "TD" .. item.name:sub(1, 1):upper() .. item.name:sub(2)
    if APP_USED[class_name] then
        used_count = used_count + 1
        if overlay.operations[item.name] then
            used_mocked = used_mocked + 1
        else
            used_unbound = used_unbound + 1
        end
    end
end

local planted = {}
check_value({["@type"] = "chatListMain", extra = true}, "ChatList", "planted", planted, true)
check_value("12", "int53", "planted", planted, true)
check_value({["@type"] = "messageSenders", total_count = 0}, "MessageSenders", "planted", planted, false)
check_value({["@type"] = "accountTtl", days = 1}, "ChatList", "planted", planted, true)
if #planted ~= 4 then
    fail("the literal self-test found %d of 4 planted faults", #planted)
end
local clean = {}
check_value({["@type"] = "accountTtl", days = 180}, "AccountTtl", "clean", clean, false)
if #clean ~= 0 then
    fail("the literal self-test flagged a valid AccountTtl: %s", clean[1])
end

if #failures > 0 then
    for _, message in ipairs(failures) do
        print("demo overlay check: " .. message)
    end
    os.exit(1)
end

local kinds = {}
for _, kind in ipairs(sorted_keys(KIND_COUNT)) do
    kinds[#kinds + 1] = string.format("%s %d", kind, KIND_COUNT[kind])
end
local entity_count = 0
for _ in pairs(ENTITY) do
    entity_count = entity_count + 1
end
print(string.format(
    "demo overlay check: %d entities, %d operations (%d request fields, %d literal values), answers: %s; %d functions used by src/ (%d mocked, %d unbound); mocked set %s",
    entity_count, MOCKED_COUNT, FIELD_COUNT, LITERAL_COUNT, table.concat(kinds, ", "),
    used_count, used_mocked, used_unbound, os.isfile(mocked_path) and "agrees" or "not compared"))
