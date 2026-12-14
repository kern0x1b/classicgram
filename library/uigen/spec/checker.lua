local reader = import("reader", {rootdir = os.scriptdir()})
local styles = import("styles", {rootdir = os.scriptdir()})
local sorted_keys = reader.sorted_keys
local plain = reader.plain

local json = import("core.base.json")

local GRAMMAR = json.decode(io.readfile(path.join(os.scriptdir(), "..", "schema", "contract.json")))

local function set_of(list)
    local out = {}
    for _, item in ipairs(list) do
        out[item] = true
    end
    return out
end

local function keys_of(map)
    local out = {}
    for _, key in ipairs(table.keys(map)) do
        out[key] = true
    end
    return out
end

local CONTENT_TYPES = keys_of(GRAMMAR.content)
local NUMERIC = {int = true, int64 = true, double = true}
local CONTRACT_KEYS = set_of(GRAMMAR.keys)
local TARGET_KEYS = keys_of(GRAMMAR.sections.target)
local PENDING_KEYS = set_of(GRAMMAR.pending)
local LOAD_KEYS = keys_of(GRAMMAR.sections.load)
local SAVE_KEYS = keys_of(GRAMMAR.sections.save)
local DERIVED_KEYS = keys_of(GRAMMAR.sections.derived)
local SHEETS_KEYS = keys_of(GRAMMAR.sections.sheet)
local LIST_KEYS = keys_of(GRAMMAR.sections.list)
local GENERATED = GRAMMAR.generated
local PAYLOADS = {none = true, string = true, bool = true, number = true, point = true, move = true, link = true, image = true, interval = true, url = true}
local CHILDREN = {none = true, elements = true, text = true, template = true}
local PROP_KINDS = {text = true, bool = true, number = true, int64 = true, float = true, string = true, style = true, list = true, object = true, objects = true, path = true, status = true, binding = true, sheet = true}
local STATUS_KEYS = {loading = true, failed = true, empty = true}
local STATUS_FLAG_KEYS = {loadingWhen = true, failedWhen = true}
local EVENT_KEYS = keys_of(GRAMMAR.events)
local ITEM_RESERVED = set_of(GRAMMAR.item_reserved)
local REQUEST_KEYS = set_of({"call", "onSuccess", "onFailure", "alert", "resultTitle", "confirm", "prompt"})
local REQUEST_POLICIES = set_of({"reload", "pop", "alert"})
local CONFIRM_KEYS = set_of({"title", "message", "button"})
local PROMPT_KEYS = set_of({"title", "message", "placeholder", "button", "keyboard", "initial"})
local PROMPT_KEYBOARDS = set_of({"text", "number"})
local SHEET_KEYS = set_of({"title", "options", "onSelect"})
local TEXT_KEYS = set_of({"key", "args"})
local TEXT_ARGUMENT_KEYS = set_of({"format", "source", "missing"})
local TEXT_ARGUMENT_FORMATS = set_of({"text", "count", "date", "relative"})

function new_report(file)
    return {file = file, errors = {}, delegates = {}, bridges = {}, content = {}, item = {}, actions = {}, navigates = {}}
end

function complain(report, at, message)
    table.insert(report.errors, string.format("%s:%d:%d: %s", report.file, at.line or 1, at.col or 1, message))
end

function complain_plain(report, message)
    table.insert(report.errors, report.file .. ": " .. message)
end

function shown(value)
    if value.kind == "path" then
        return value.text
    end
    if type(value.value) == "string" then
        return value.value
    end
    return value.kind
end

function prop_type_valid(ptype)
    if PROP_KINDS[ptype] then
        return true
    end
    if type(ptype) ~= "string" then
        return false
    end
    if ptype:match("^enum:[%w%-]+[|%w%-]*$") or ptype:match("^choice:[%w%-]+[|%w%-]*$") then
        return true
    end
    if ptype:match("^object:%u[%w]*$") then
        return true
    end
    if ptype:match("^keyed:[%w%-]+[|%w%-]*$") then
        return true
    end
    local payload = ptype:match("^event:(%a+)$")
    return payload ~= nil and PAYLOADS[payload] == true
end

function check_catalog(catalog, report)
    for _, kind_name in ipairs(sorted_keys(catalog.kinds)) do
        local kind = catalog.kinds[kind_name]
        if not CHILDREN[kind.children] then
            complain_plain(report, kind_name .. " has children '" .. tostring(kind.children) .. "'; use none, elements, text or template")
        end
        for _, prop in ipairs(sorted_keys(kind.props or {})) do
            if not prop_type_valid(kind.props[prop]) then
                complain_plain(report, kind_name .. "." .. prop .. " has type '" .. tostring(kind.props[prop]) .. "'")
            end
        end
        for _, prop in ipairs(kind.required or {}) do
            if not (kind.props or {})[prop] then
                complain_plain(report, kind_name .. " requires prop '" .. prop .. "' that it does not declare")
            end
        end
    end
    for _, prop in ipairs(sorted_keys(catalog.common or {})) do
        if not prop_type_valid(catalog.common[prop]) then
            complain_plain(report, "common prop " .. prop .. " has type '" .. tostring(catalog.common[prop]) .. "'")
        end
    end
end

function entry_map(object)
    local map = {}
    for _, entry in ipairs(object.entries) do
        map[entry.key] = entry
    end
    return map
end

function object_of(entry, report)
    if entry.value.kind ~= "object" then
        complain(report, entry, "'" .. entry.key .. "' takes an object")
        return nil
    end
    return entry.value
end

function check_keys(object, allowed, report, what)
    for _, entry in ipairs(object.entries) do
        if not allowed[entry.key] then
            complain(report, entry, what .. " has no key '" .. entry.key .. "'")
        end
    end
end

function field_type(entry, report, allow_list)
    local value = entry.value
    if value.kind == "string" and CONTENT_TYPES[value.value] then
        return value.value
    end
    if allow_list and value.kind == "object" and #value.entries == 1 and value.entries[1].key == "list" then
        local target = value.entries[1].value
        if target.kind == "string" and target.value == "item" then
            return {list = "item"}
        end
        complain(report, value.entries[1], "a list names the contract item: {list: \"item\"}")
        return nil
    end
    local allowed = allow_list and "text, bool, int, int64, double, object or {list: \"item\"}" or "text, bool, int, int64, double or object"
    complain(report, entry, "'" .. entry.key .. "' is " .. allowed)
    return nil
end

function read_identifier(value, report, at, what)
    if value.kind ~= "string" or not value.value:match("^[%a_][%w_]*$") then
        complain(report, at, what .. " names a method, written as a string")
        return nil
    end
    return value.value
end

function bridge_of(object, report, at, what)
    local entry = entry_map(object).bridge
    if not entry then
        complain(report, at, what .. " needs bridge: the method name")
        return nil
    end
    return read_identifier(entry.value, report, entry, what .. ".bridge"), entry
end

function read_args(object, contract, report, what)
    local args = {}
    local entry = entry_map(object).args
    if not entry then
        return args
    end
    if entry.value.kind ~= "array" then
        complain(report, entry, what .. ".args takes an array of content fields")
        return args
    end
    for _, arg in ipairs(entry.value.items) do
        if arg.kind ~= "string" or not contract.content[arg.value] then
            complain(report, arg, what .. ".args names content fields, and " .. shown(arg) .. " is not one")
        elseif type(contract.content[arg.value]) == "table" then
            complain(report, arg, what .. ".args cannot take the list " .. arg.value)
        else
            table.insert(args, arg.value)
        end
    end
    return args
end

local IDENTIFIER = "^[%a_][%w_]*$"

function check_list(entry, contract, report, forced_items)
    local object = object_of(entry, report)
    if not object then
        return
    end
    check_keys(object, LIST_KEYS, report, "list")
    local value = plain(object)
    local function name_of(key, wanted)
        local field = value[key]
        if field == nil then
            return nil
        end
        local ftype = type(field) == "string" and contract.content[field]
        if not ftype then
            complain(report, entry, "list." .. key .. " names a content field, and " .. tostring(field) .. " is not one")
            return nil
        end
        if wanted == "list" and type(ftype) ~= "table" then
            complain(report, entry, "list." .. key .. " names the list field, and " .. field .. " is not a list")
            return nil
        end
        if wanted == "bool" and ftype ~= "bool" then
            complain(report, entry, "list." .. key .. " names a bool content field, and " .. field .. " is not one")
            return nil
        end
        return field
    end
    local items = nil
    if forced_items then
        if value.items ~= nil then
            complain(report, entry, "a list in lists is named by its key, so it has no items")
        end
        if type(contract.content[forced_items]) ~= "table" then
            complain(report, entry, "lists." .. forced_items .. " names the list field, and " .. forced_items .. " is not a list")
        else
            items = forced_items
        end
    else
        items = name_of("items", "list")
        if not items and value.items == nil then
            complain(report, entry, "list needs items: the content list field")
        end
    end
    local loading = name_of("loading", "bool")
    local failed = name_of("failed", "bool")
    if loading and loading == failed then
        complain(report, entry, "list.loading and list.failed name the same content field " .. loading)
    end
    if type(value.model) ~= "string" or not value.model:match(IDENTIFIER) then
        complain(report, entry, "list.model names a model class, written as a string")
    end
    if value.access ~= "dictionary" and value.access ~= "object" then
        complain(report, entry, "list.access is dictionary or object")
    end
    if value.imports ~= nil then
        if type(value.imports) ~= "table" then
            complain(report, entry, "list.imports takes an array of header names")
        else
            for _, header in ipairs(value.imports) do
                if type(header) ~= "string" or not header:match("^[%w_%+%-]+%.h$") then
                    complain(report, entry, "list.imports names headers, and " .. tostring(header) .. " is not one")
                end
            end
        end
    end
    local mapped = type(value.fields) == "table" and value.fields or nil
    if not mapped then
        complain(report, entry, "list needs fields: how each item field is read from a model")
        return
    end
    for _, field in ipairs(sorted_keys(contract.item)) do
        if not mapped[field] then
            complain(report, entry, "item field '" .. field .. "' is not mapped in list.fields")
        end
    end
    for _, field in ipairs(sorted_keys(mapped)) do
        local source = mapped[field]
        if not contract.item[field] then
            complain(report, entry, "list.fields maps '" .. field .. "', which is not an item field")
        elseif type(source) ~= "table" then
            complain(report, entry, "list.fields." .. field .. " takes an object with from and via, or position")
        elseif source.position ~= nil then
            local ftype = contract.item[field]
            local extra = false
            for _, key in ipairs(table.keys(source)) do
                extra = extra or key ~= "position"
            end
            if source.position ~= true or extra then
                complain(report, entry, "list.fields." .. field .. " is position: true alone")
            elseif ftype ~= "int" and ftype ~= "int64" then
                complain(report, entry, "list.fields." .. field .. " is a position, so the item field is an int or int64")
            end
        else
            local from = type(source.from) == "string" and {source.from} or source.from
            if type(from) ~= "table" or #from == 0 then
                complain(report, entry, "list.fields." .. field .. ".from names one model key or an array of them")
                from = {}
            end
            for _, key in ipairs(from) do
                local good = type(key) == "string" and (key == "self" or value.access == "dictionary" and key:match("^[%w_%.%-]+$") or value.access ~= "dictionary" and key:match(IDENTIFIER))
                if not good then
                    complain(report, entry, "list.fields." .. field .. ".from names model keys, and " .. tostring(key) .. " is not one")
                end
            end
            if source.via ~= nil and (type(source.via) ~= "string" or not source.via:match(IDENTIFIER)) then
                complain(report, entry, "list.fields." .. field .. ".via names a converter function")
            end
            if source.via == nil and from[1] == "self" then
                complain(report, entry, "list.fields." .. field .. " reads the whole model, so it names the converter that takes it")
            elseif source.via == nil and value.access == "dictionary" then
                complain(report, entry, "list.fields." .. field .. " reads a dictionary, so it names the converter that decides what a missing value becomes")
            elseif source.via == nil and #from ~= 1 then
                complain(report, entry, "list.fields." .. field .. " takes several keys, so it names the converter that joins them")
            end
            for _, key in ipairs(sorted_keys(source)) do
                if key ~= "from" and key ~= "via" then
                    complain(report, entry, "list.fields." .. field .. " has no key '" .. key .. "'")
                end
            end
        end
    end
    return items, loading, failed
end

local function check_lists(map, contract, report)
    if map.list and map.lists then
        complain(report, map.lists, "a contract has list or lists, not both")
        return
    end
    local claimed = {}
    local function claim(entry, items, loading, failed)
        for _, name in ipairs({items or "", loading or "", failed or ""}) do
            if name ~= "" then
                if claimed[name] then
                    complain(report, entry, "content field '" .. name .. "' is named by two list entries")
                end
                claimed[name] = true
            end
        end
    end
    if map.list then
        claim(map.list, check_list(map.list, contract, report))
    end
    if map.lists then
        local lists = object_of(map.lists, report)
        if not lists then
            return
        end
        if #lists.entries < 2 then
            complain(report, map.lists, "lists names two lists or more; one list is written as list")
        end
        for _, entry in ipairs(lists.entries) do
            claim(entry, check_list(entry, contract, report, entry.key))
        end
    end
    local derived = {}
    for _, bridge in ipairs(report.bridges) do
        if bridge.kind == "derived" or bridge.kind == "sheet" then
            derived[bridge.field] = true
        end
    end
    for _, field in ipairs(sorted_keys(contract.content)) do
        if not claimed[field] and not derived[field] then
            complain(report, map.list or map.lists, "content field '" .. field .. "' has no source: a list maps only its items, loading and failed fields, and the rest are derived")
        end
    end
    for _, bridge in ipairs(report.bridges) do
        if bridge.kind == "load" and bridge.name ~= "loadWithCompletion" then
            complain(report, map.list or map.lists, "a list screen loads through loadWithCompletion, and its load bridge is " .. bridge.name)
        end
    end
end

function check_contract(node, report)
    local contract = {content = {}, item = {}, actions = {}}
    for _, entry in ipairs(node.entries) do
        if PENDING_KEYS[entry.key] then
            complain(report, entry, "the contract key '" .. entry.key .. "' is not in this checker yet")
        elseif not CONTRACT_KEYS[entry.key] then
            complain(report, entry, "the contract has no key '" .. entry.key .. "'")
        end
    end
    local map = entry_map(node)
    if map.item then
        local fields = object_of(map.item, report)
        for _, field in ipairs(fields and fields.entries or {}) do
            if ITEM_RESERVED[field.key] then
                complain(report, field, "'" .. field.key .. "' is reserved in an item, and an item cannot use it")
            end
            contract.item[field.key] = field_type(field, report, false)
        end
    end
    if map.content then
        local fields = object_of(map.content, report)
        for _, field in ipairs(fields and fields.entries or {}) do
            local ftype = field_type(field, report, true)
            if type(ftype) == "table" and not map.item then
                complain(report, field, "'" .. field.key .. "' is a list, and the contract declares no item")
            end
            contract.content[field.key] = ftype
        end
    end
    if map.load then
        local fields = object_of(map.load, report)
        if fields then
            check_keys(fields, LOAD_KEYS, report, "load")
            local name, entry = bridge_of(fields, report, map.load, "load")
            if name then
                table.insert(report.bridges, {name = name, kind = "load", line = entry.line, col = entry.col})
            end
        end
    end
    if map.save then
        local fields = object_of(map.save, report)
        if fields then
            check_keys(fields, SAVE_KEYS, report, "save")
            local name, entry = bridge_of(fields, report, map.save, "save")
            local args = read_args(fields, contract, report, "save")
            if name then
                table.insert(report.bridges, {name = name, kind = "save", args = args, line = entry.line, col = entry.col})
            end
            contract.actions.save = true
        end
    end
    if map.derived then
        local fields = object_of(map.derived, report)
        for _, field in ipairs(fields and fields.entries or {}) do
            local what = "derived '" .. field.key .. "'"
            local ftype = contract.content[field.key]
            if not ftype then
                complain(report, field, what .. " is not in the contract content")
            elseif type(ftype) == "table" then
                complain(report, field, what .. " returns text, bool or a number, not a list")
            end
            local bridge_fields = object_of(field, report)
            if bridge_fields then
                check_keys(bridge_fields, DERIVED_KEYS, report, what)
                local name, entry = bridge_of(bridge_fields, report, field, what)
                local args = read_args(bridge_fields, contract, report, what)
                if name then
                    table.insert(report.bridges, {name = name, kind = "derived", field = field.key, args = args, line = entry.line, col = entry.col})
                end
            end
        end
    end
    if map.sheets then
        local fields = object_of(map.sheets, report)
        for _, field in ipairs(fields and fields.entries or {}) do
            local what = "sheet '" .. field.key .. "'"
            local ftype = contract.content[field.key]
            if not ftype then
                complain(report, field, what .. " is not in the contract content")
            elseif ftype ~= "texts" then
                complain(report, field, what .. " must be a texts content field")
            end
            local bridge_fields = object_of(field, report)
            if bridge_fields then
                check_keys(bridge_fields, SHEETS_KEYS, report, what)
                local name, entry = bridge_of(bridge_fields, report, field, what)
                local args = read_args(bridge_fields, contract, report, what)
                if name then
                    table.insert(report.bridges, {name = name, kind = "sheet", field = field.key, args = args, line = entry.line, col = entry.col})
                end
            end
        end
    end
    if map.list or map.lists then
        check_lists(map, contract, report)
    end
    if map.choices then
        local choices = object_of(map.choices, report)
        for _, choice in ipairs(choices and choices.entries or {}) do
            contract.actions[choice.key] = true
        end
    end
    contract.targets = {}
    if map.targets then
        local targets = object_of(map.targets, report)
        for _, target in ipairs(targets and targets.entries or {}) do
            local fields = object_of(target, report)
            if fields then
                check_keys(fields, TARGET_KEYS, report, "target " .. target.key)
                local value = plain(fields)
                if type(value.class) ~= "string" or type(value.init) ~= "table" or type(value.params) ~= "table" or type(value.result) ~= "table" then
                    complain(report, target, "target " .. target.key .. " needs class, init, params and result")
                elseif #value.init ~= #value.params then
                    complain(report, target, "target " .. target.key .. " has " .. #value.init .. " init keywords and " .. #value.params .. " params")
                elseif type(value.result.selector) ~= "string" or type(value.result.args) ~= "table" then
                    complain(report, target, "target " .. target.key .. " result needs selector and args")
                else
                    for _, arg in ipairs(value.result.args) do
                        if not contract.content[arg] then
                            complain(report, target, "target " .. target.key .. " result arg " .. arg .. " is not in the contract content")
                        elseif type(contract.content[arg]) == "table" then
                            complain(report, target, "target " .. target.key .. " result arg " .. arg .. " is a list")
                        end
                    end
                end
                contract.targets[target.key] = value
            end
        end
    end
    return contract
end

function resolve(path, ctx)
    local parts = path.parts
    local root = parts[1]
    local report = ctx.report
    if root == "dto" then
        if #parts ~= 2 then
            complain(report, path, "dto is read one field at a time, as dto.<field>")
            return nil
        end
        if GENERATED[parts[2]] then
            return GENERATED[parts[2]]
        end
        local ftype = ctx.contract.content[parts[2]]
        if not ftype then
            complain(report, path, path.text .. " is not in the contract content")
            return nil
        end
        if type(ftype) == "table" then
            return "list", ftype.list
        end
        return ftype
    elseif root == "item" then
        if not ctx.in_item then
            complain(report, path, "item is only bound inside a list template")
            return nil
        end
        if #parts ~= 2 then
            complain(report, path, "item is read one field at a time, as item.<field>")
            return nil
        end
        if parts[2] == "selected" then
            return "bool"
        end
        local ftype = ctx.contract.item[parts[2]]
        if not ftype then
            complain(report, path, path.text .. " is not in the contract item")
            return nil
        end
        return ftype
    elseif root == "delegate" then
        if #parts ~= 2 then
            complain(report, path, "delegate members are referenced as delegate.<name>")
            return nil
        end
        return "delegate", parts[2]
    elseif root == "actions" then
        if #parts ~= 2 then
            complain(report, path, "actions are referenced as actions.<name>")
            return nil
        end
        if not ctx.contract.actions[parts[2]] then
            complain(report, path, path.text .. " is not declared by the contract")
            return nil
        end
        return "action", parts[2]
    end
    return root == "styles" and "style" or "token"
end

function record_delegate(ctx, name, payload, at, args, request)
    args = args or {}
    request = request or false
    local signature = (request == "result" and "request result " or request and "request " or "") .. payload .. ":" .. table.concat(args, ",")
    local known = ctx.report.delegates[name]
    if known and known.signature ~= signature then
        local detail = "different result fields"
        if known.payload ~= payload then
            detail = "payloads " .. known.payload .. " and " .. payload
        elseif known.request ~= request then
            detail = "a request and a plain call"
        end
        complain(ctx.report, at, "delegate." .. name .. " is used with " .. detail)
        return
    end
    if not known then
        ctx.report.delegates[name] = {payload = payload, args = args, signature = signature, line = at.line, col = at.col, request = request}
    end
end

function check_any(value, ctx, key)
    if value.kind == "array" then
        for _, item in ipairs(value.items) do
            check_any(item, ctx, nil)
        end
    elseif value.kind == "object" then
        for _, entry in ipairs(value.entries) do
            check_any(entry.value, ctx, entry.key)
        end
    elseif value.kind == "path" then
        local kind, detail = resolve(value, ctx)
        if kind == "delegate" then
            record_delegate(ctx, detail, "none", value)
        end
    end
end

function check_policies(entry, report)
    if entry == nil then
        return {}
    end
    if entry.value.kind ~= "array" then
        complain(report, entry, entry.key .. " takes a list of reload, pop or alert")
        return {}
    end
    local words = {}
    local seen = {}
    for _, item in ipairs(entry.value.items) do
        if item.kind ~= "string" or not REQUEST_POLICIES[item.value] then
            complain(report, item, "a request policy is reload, pop or alert")
        elseif seen[item.value] then
            complain(report, item, "the request policy " .. item.value .. " is listed once")
        else
            seen[item.value] = true
            table.insert(words, item.value)
        end
    end
    return words
end

function check_confirm(entry, payload, ctx)
    local report = ctx.report
    if payload == "bool" then
        complain(report, entry, "a switch cannot confirm, a confirmation is asked before a press")
        return
    end
    if entry.value.kind ~= "object" then
        complain(report, entry, "confirm takes an object with title, message and button")
        return
    end
    check_keys(entry.value, CONFIRM_KEYS, report, "confirm")
    local fields = entry_map(entry.value)
    if not fields.button then
        complain(report, entry, "confirm needs button, a localized text")
    end
    for _, key in ipairs({"title", "message", "button"}) do
        if fields[key] then
            check_prop(fields[key].value, "text", ctx, fields[key])
        end
    end
end

function check_prompt(entry, payload, ctx)
    local report = ctx.report
    if payload == "bool" then
        complain(report, entry, "a switch cannot prompt, a prompt asks for text before a press")
        return
    end
    if entry.value.kind ~= "object" then
        complain(report, entry, "prompt takes an object with message, button and the optional fields")
        return
    end
    check_keys(entry.value, PROMPT_KEYS, report, "prompt")
    local fields = entry_map(entry.value)
    if not fields.message or not fields.button then
        complain(report, entry, "prompt needs message and button, both text")
    end
    for _, key in ipairs({"title", "message", "placeholder", "button"}) do
        if fields[key] then
            check_prop(fields[key].value, "text", ctx, fields[key])
        end
    end
    if fields.keyboard then
        check_prop(fields.keyboard.value, "enum:text|number", ctx, fields.keyboard)
    end
    if fields.initial then
        if fields.initial.value.kind ~= "path" then
            complain(report, fields.initial, "initial takes a text binding: dto.<field>")
        else
            check_prop(fields.initial.value, "text", ctx, fields.initial)
        end
    end
end

function check_request(request, ctx, payload)
    local report = ctx.report
    if request.kind ~= "object" then
        complain(report, request, "request takes an object with call and the optional fields")
        return
    end
    check_keys(request, REQUEST_KEYS, report, "request")
    local fields = entry_map(request)
    if not fields.call then
        complain(report, request, "request needs call: delegate.<name>")
        return
    end
    local kind, name = nil, nil
    if fields.call.value.kind == "path" then
        kind, name = resolve(fields.call.value, ctx)
    end
    if kind ~= "delegate" then
        complain(report, fields.call, "call names a delegate method")
        return
    end
    local alerting = false
    for _, key in ipairs({"onSuccess", "onFailure"}) do
        for _, word in ipairs(check_policies(fields[key], report)) do
            alerting = alerting or word == "alert"
        end
    end
    if fields.alert then
        check_prop(fields.alert.value, "text", ctx, fields.alert)
    end
    if fields.resultTitle then
        check_prop(fields.resultTitle.value, "text", ctx, fields.resultTitle)
    end
    if alerting ~= (fields.alert ~= nil) then
        complain(report, request, alerting and "an alert policy needs alert: the text" or "alert is given but no policy shows an alert")
    end
    if fields.confirm and fields.prompt then
        complain(report, request, "a request confirms or prompts, not both")
    end
    if fields.confirm then
        check_confirm(fields.confirm, payload, ctx)
    end
    if fields.prompt then
        check_prompt(fields.prompt, payload, ctx)
    end
    local shape
    if payload == "bool" then
        shape = "bool"
    elseif payload == "none" then
        shape = fields.prompt and "string" or "none"
    else
        complain(report, request, "a request goes on a switch (onValueChange) or a press (onPress)")
        return
    end
    record_delegate(ctx, name, shape, fields.call.value, nil, fields.resultTitle and "result" or true)
end

function check_event_object(value, ctx)
    local report = ctx.report
    if #value.entries ~= 1 then
        complain(report, value, "an event object has exactly one of select, choose, navigate or alert")
        return
    end
    local entry = value.entries[1]
    if not EVENT_KEYS[entry.key] then
        complain(report, entry, "an event object has no key '" .. entry.key .. "'; use select, pick, toggle, accessory, longPress, display, endDisplay, change, mark, focus, dismiss, remove, choose, navigate or alert")
        return
    end
    if entry.key == "select" or entry.key == "pick" or entry.key == "toggle" or entry.key == "accessory" or entry.key == "longPress" or entry.key == "display" or entry.key == "endDisplay" or entry.key == "change" or entry.key == "mark" or entry.key == "focus" or entry.key == "dismiss" or entry.key == "remove" then
        if entry.value.kind ~= "bool" or entry.value.value ~= true then
            complain(report, entry, entry.key .. " takes true")
        elseif not ctx.in_item then
            complain(report, entry, entry.key .. " is only in a FlatList row")
        end
    elseif entry.key == "choose" then
        if entry.value.kind ~= "string" or not ctx.contract.actions[entry.value.value] then
            complain(report, entry, "choose names a contract choice")
        end
    elseif entry.key == "navigate" then
        if entry.value.kind ~= "object" then
            complain(report, entry, "navigate takes an object with to, params and onResult")
            return
        end
        local fields = entry_map(entry.value)
        if not fields.to or fields.to.value.kind ~= "string" then
            complain(report, entry, "navigate needs to: the screen name")
        end
        local target = fields.to and fields.to.value.kind == "string" and ctx.contract.targets[fields.to.value.value]
        if fields.to and fields.to.value.kind == "string" and not target then
            complain(report, fields.to.value, "navigate to '" .. fields.to.value.value .. "' is not a declared target")
        end
        local destination = fields.to and fields.to.value.kind == "string" and fields.to.value.value or nil
        local navigate = {to = destination, target = target, delegate = nil}
        for _, field in ipairs(entry.value.entries) do
            if field.key == "onResult" then
                local kind, name = nil, nil
                if field.value.kind == "path" then
                    kind, name = resolve(field.value, ctx)
                end
                if kind ~= "delegate" then
                    complain(report, field, "onResult names a delegate method")
                elseif target then
                    navigate.delegate = name
                    record_delegate(ctx, name, "result", field.value, target.result.args)
                end
            elseif field.key ~= "to" and field.key ~= "params" then
                complain(report, field, "navigate has no key '" .. field.key .. "'")
            end
        end
        if fields.params then
            check_any(fields.params.value, ctx, "params")
            if fields.params.value.kind ~= "object" then
                complain(report, fields.params, "params takes an object of the target's params")
            elseif target then
                local given = {}
                for _, param in ipairs(fields.params.value.entries) do
                    given[param.key] = true
                end
                for _, name in ipairs(target.params) do
                    if not given[name] then
                        complain(report, fields.params, "navigate to '" .. fields.to.value.value .. "' needs param " .. name)
                    end
                end
                if #fields.params.value.entries ~= #target.params then
                    complain(report, fields.params, "navigate to '" .. fields.to.value.value .. "' takes " .. #target.params .. " params")
                end
            end
        end
        if target then
            navigate.params = {}
            if fields.params and fields.params.value.kind == "object" then
                for _, param in ipairs(fields.params.value.entries) do
                    table.insert(navigate.params, param.key)
                end
            end
            table.insert(report.navigates, navigate)
        end
    else
        check_any(entry.value, ctx, "alert")
    end
end

function check_off(entry, ctx)
    local kind, name = nil, nil
    if entry.value.kind == "path" then
        kind, name = resolve(entry.value, ctx)
    end
    if kind ~= "delegate" then
        complain(ctx.report, entry, "off names a delegate method")
    else
        record_delegate(ctx, name, "none", entry.value)
    end
end

function check_text_argument(item, ctx)
    local report = ctx.report
    if item.kind ~= "object" then
        complain(report, item, "a text argument is {format: \"text\", source: dto.<field>}")
        return
    end
    local fields = entry_map(item)
    for _, entry in ipairs(item.entries) do
        if not TEXT_ARGUMENT_KEYS[entry.key] then
            complain(report, entry, "a text argument has no key '" .. entry.key .. "'; use format and source")
        end
    end
    local format = "text"
    if not fields.format or fields.format.value.kind ~= "string" or not TEXT_ARGUMENT_FORMATS[fields.format.value.value] then
        complain(report, item, "a text argument takes format: \"text\", \"count\", \"date\" or \"relative\"")
    else
        format = fields.format.value.value
    end
    if format == "date" or format == "relative" then
        if not fields.missing then
            complain(report, item, "a " .. format .. " argument needs missing: {key: \"...\"}, the text for an unreadable value")
        elseif fields.missing.value.kind ~= "object" then
            complain(report, fields.missing, "missing is {key: \"...\"}")
        end
    elseif fields.missing then
        complain(report, fields.missing, "missing is for a date or relative argument")
    end
    if not fields.source or fields.source.value.kind ~= "path" then
        complain(report, item, "a text argument takes source: dto.<field>")
        return
    end
    local source = fields.source.value
    if source.parts[1] ~= "dto" then
        complain(report, source, "a text argument reads dto.<field>")
        return
    end
    local kind = resolve(source, ctx)
    if format == "text" then
        if kind and kind ~= "text" then
            complain(report, source, source.text .. " is " .. kind .. ", expected text")
        end
    elseif kind and kind ~= "int" and kind ~= "int64" then
        complain(report, source, source.text .. " is " .. kind .. ", expected int or int64 for a " .. format .. " argument")
    end
end

function check_localized_text(value, ctx)
    local report = ctx.report
    local fields = entry_map(value)
    for _, entry in ipairs(value.entries) do
        if not TEXT_KEYS[entry.key] then
            complain(report, entry, "a localized text has no key '" .. entry.key .. "'; use key, and args when the text takes them")
        end
    end
    if not fields.key or fields.key.value.kind ~= "string" then
        complain(report, value, "a localized text needs a key: {key: \"Section.Name\"}")
        return
    end
    if not fields.args then
        return
    end
    if fields.args.value.kind ~= "array" then
        complain(report, fields.args, "args expects a list of {format: \"text\", source: dto.<field>}")
        return
    end
    for _, item in ipairs(fields.args.value.items) do
        check_text_argument(item, ctx)
    end
end

function check_sheet(value, ctx, at)
    local report = ctx.report
    if value.kind ~= "object" then
        complain(report, at, "sheet takes {title, options, onSelect}")
        return
    end
    check_keys(value, SHEET_KEYS, report, "sheet")
    local fields = entry_map(value)
    for _, key in ipairs({"title", "options", "onSelect"}) do
        if not fields[key] then
            complain(report, at, "sheet needs " .. key)
        end
    end
    if fields.title then
        check_prop(fields.title.value, "text", ctx, fields.title)
    end
    if fields.options then
        local options = fields.options
        if options.value.kind ~= "path" then
            complain(report, options.value, "sheet options is a binding: dto.<field>")
        else
            local kind = resolve(options.value, ctx)
            if kind and kind ~= "texts" then
                complain(report, options.value, options.value.text .. " is " .. kind .. ", expected the texts of a sheet options getter")
            end
        end
    end
    if fields.onSelect then
        check_prop(fields.onSelect.value, "event:number", ctx, fields.onSelect)
    end
end

function check_prop(value, ptype, ctx, at)
    local report = ctx.report
    local base = ptype:match("^enum") and "enum" or ptype:match("^choice") and "choice" or ptype:match("^keyed:") and "keyed" or ptype:match("^event") and "event" or ptype:match("^object:") and "view" or ptype
    if base == "float" then
        base = "number"
    end
    if base == "bool" then
        if value.kind == "bool" then
            return
        end
        if value.kind == "path" then
            local kind = resolve(value, ctx)
            if kind and kind ~= "bool" then
                complain(report, value, value.text .. " is " .. kind .. ", expected bool")
            end
            return
        end
        complain(report, value, "expects true, false or a bool binding")
    elseif base == "text" then
        if value.kind == "string" then
            return
        end
        if value.kind == "object" then
            check_localized_text(value, ctx)
            return
        end
        if value.kind == "path" then
            local kind = resolve(value, ctx)
            if kind and kind ~= "text" then
                complain(report, value, value.text .. " is " .. kind .. ", expected text")
            end
            return
        end
        complain(report, value, "expects a string, {key: \"...\"} or a text binding")
    elseif base == "number" then
        if value.kind == "number" then
            return
        end
        if value.kind == "path" then
            local kind = resolve(value, ctx)
            if kind and not NUMERIC[kind] then
                complain(report, value, value.text .. " is " .. kind .. ", expected a number")
            end
            return
        end
        complain(report, value, "expects a number or a number binding")
    elseif base == "int64" then
        if value.kind ~= "path" then
            complain(report, value, "expects a binding: dto.<field> of kind int64")
            return
        end
        local kind = resolve(value, ctx)
        if kind and kind ~= "int64" then
            complain(report, value, value.text .. " is " .. kind .. ", expected an int64 field")
        end
    elseif base == "string" then
        if value.kind ~= "string" then
            complain(report, value, "expects a string")
        end
    elseif base == "enum" then
        local options = ptype:sub(6)
        if value.kind ~= "string" or not ("|" .. options .. "|"):find("|" .. value.value .. "|", 1, true) then
            complain(report, value, "expects one of " .. options:gsub("|", ", "))
        end
    elseif base == "choice" then
        local options = ptype:sub(8)
        if value.kind == "string" then
            if not ("|" .. options .. "|"):find("|" .. value.value .. "|", 1, true) then
                complain(report, value, "expects one of " .. options:gsub("|", ", "))
            end
        elseif value.kind ~= "path" then
            complain(report, value, "expects one of " .. options:gsub("|", ", ") .. ", or a binding")
        end
    elseif base == "keyed" then
        if value.kind ~= "object" then
            complain(report, value, "expects a list of " .. ptype:sub(7):gsub("|", " and ") .. " titles, as {key: {key: \"...\"}}")
            return
        end
        local options = ptype:sub(7)
        for _, item in ipairs(value.entries) do
            if not ("|" .. options .. "|"):find("|" .. item.key .. "|", 1, true) then
                complain(report, value, "has no option " .. tostring(item.key) .. "; use " .. options:gsub("|", ", "))
            else
                check_prop(item.value, "text", ctx, at)
            end
        end
    elseif base == "view" then
        if value.kind ~= "path" then
            complain(report, value, "expects a binding: dto.<field>")
            return
        end
        local kind = resolve(value, ctx)
        if kind and kind ~= "object" then
            complain(report, value, value.text .. " is " .. kind .. ", expected an object holding " .. ptype:sub(8))
        end
    elseif base == "style" then
        if value.kind == "path" then
            local kind = resolve(value, ctx)
            if kind and kind ~= "style" and kind ~= "token" then
                complain(report, value, "expects a style: styles.<name>")
            end
            return
        end
        complain(report, value, "expects a style: styles.<name>")
    elseif base == "status" then
        if value.kind ~= "object" then
            complain(report, value, "expects {loading, failed, empty, loadingWhen, failedWhen}")
        end
        for _, entry in ipairs(value.kind == "object" and value.entries or {}) do
            local text = entry.value
            if STATUS_FLAG_KEYS[entry.key] then
                check_prop(text, "bool", ctx, entry)
            elseif not STATUS_KEYS[entry.key] then
                complain(report, entry, "status has no key '" .. entry.key .. "'; use loading, failed, empty, loadingWhen or failedWhen")
            elseif text.kind == "path" then
                check_prop(text, "text", ctx, entry)
            elseif text.kind == "object" then
                check_localized_text(text, ctx)
            else
                complain(report, entry, "status " .. entry.key .. " takes {key: \"...\"} or a text binding")
            end
        end
    elseif base == "sheet" then
        check_sheet(value, ctx, at)
    elseif base == "binding" then
        if value.kind ~= "path" then
            complain(report, value, "expects a binding: dto.<field>")
            return
        end
        local kind = resolve(value, ctx)
        if kind == "delegate" or kind == "action" then
            complain(report, value, value.text .. " is not a value")
        end
    elseif base == "list" then
        if value.kind == "path" then
            local kind = resolve(value, ctx)
            if kind and kind ~= "list" then
                complain(report, value, value.text .. " is " .. kind .. ", expected a list")
            end
            return
        end
        complain(report, value, "expects a list binding: dto.<list>")
    elseif base == "path" then
        if value.kind ~= "string" then
            complain(report, value, "expects a path string: M, L, C, Z, H and V commands")
        else
            local ops, message = styles.parse_path(value.value)
            if not ops then
                complain(report, value, message)
            end
        end
    elseif base == "object" then
        if value.kind ~= "object" then
            complain(report, value, "expects an object literal")
            return
        end
        check_any(value, ctx, nil)
    elseif base == "objects" then
        if value.kind ~= "array" then
            complain(report, value, "expects a list of object literals")
            return
        end
        for _, item in ipairs(value.items) do
            if item.kind ~= "object" then
                complain(report, item, "expects an object literal")
            end
        end
        check_any(value, ctx, nil)
    elseif base == "event" then
        local payload = ptype:sub(7)
        if value.kind == "path" then
            local kind, detail = resolve(value, ctx)
            if kind == "delegate" then
                record_delegate(ctx, detail, payload, value)
            elseif kind ~= "action" and kind ~= nil then
                complain(report, value, "expects an event: delegate.<name>, actions.<name> or an event object")
            end
        elseif value.kind == "object" then
            local fields = entry_map(value)
            if fields.request then
                if #value.entries ~= 1 then
                    complain(report, fields.request, "a request event has only the request key")
                else
                    check_request(fields.request.value, ctx, payload)
                end
            elseif not fields.off then
                check_event_object(value, ctx)
            elseif payload ~= "bool" or not fields.navigate or #value.entries ~= 2 then
                complain(report, fields.off, "off goes with navigate on a bool event, as its second key")
            else
                check_off(fields.off, ctx)
                check_event_object({kind = "object", entries = {fields.navigate}}, ctx)
            end
        else
            complain(report, value, "expects an event: delegate.<name>, actions.<name> or an event object")
        end
    end
end

function check_text_child(child, ctx)
    if child.kind == "text" then
        return
    end
    local value = child.value
    if value.kind == "path" then
        local kind = resolve(value, ctx)
        if kind and kind ~= "text" and not NUMERIC[kind] then
            complain(ctx.report, child, value.text .. " is " .. kind .. "; text shows text or a number")
        end
    elseif value.kind ~= "string" and value.kind ~= "number" then
        complain(ctx.report, child, "a child expression is text, a number or a binding")
    end
end

function check_children(element, kind, ctx)
    local report = ctx.report
    local rule = kind.children
    if rule == "none" then
        if #element.children > 0 then
            complain(report, element.children[1], "<" .. element.name .. "> takes no children")
        end
    elseif rule == "elements" then
        for _, child in ipairs(element.children) do
            if child.kind == "element" then
                if kind.childElement and child.name ~= kind.childElement then
                    complain(report, child, "<" .. element.name .. "> takes <" .. kind.childElement .. "> children, not <" .. child.name .. ">")
                end
                check_element(child, {report = report, catalog = ctx.catalog, contract = ctx.contract, in_item = ctx.in_item, parent = element.name})
            else
                complain(report, child, "text and values are only allowed inside <Text>")
            end
        end
    elseif rule == "text" then
        for _, child in ipairs(element.children) do
            if child.kind == "element" then
                complain(report, child, "<" .. element.name .. "> takes text and bindings, not elements")
            else
                check_text_child(child, ctx)
            end
        end
    elseif rule == "template" then
        local rows = {}
        for _, child in ipairs(element.children) do
            if child.kind == "element" then
                table.insert(rows, child)
            else
                complain(report, child, "<" .. element.name .. "> takes one element as its row template")
            end
        end
        if #rows == 0 then
            complain(report, element, "<" .. element.name .. "> takes an element as its row template")
            return
        end
        if #rows > 1 then
            for _, row in ipairs(rows) do
                local has_when = false
                for _, attribute in ipairs(row.attributes) do
                    has_when = has_when or attribute.name == "when"
                end
                if not has_when then
                    complain(report, row, "<" .. element.name .. "> with several row templates needs a when on each, the item field that picks it")
                end
            end
        end
        for _, attribute in ipairs(element.attributes) do
            if (attribute.name == "keyExtractor" or attribute.name == "sectionExtractor") and attribute.value.kind == "string" then
                if not ctx.contract.item[attribute.value.value] then
                    complain(report, attribute.value, attribute.name .. " names an item field, and " .. attribute.value.value .. " is not one")
                elseif attribute.name == "sectionExtractor" and ctx.contract.item[attribute.value.value] ~= "text" then
                    complain(report, attribute.value, "sectionExtractor names a text item field")
                end
            end
        end
        for _, row in ipairs(rows) do
            check_element(row, {report = report, catalog = ctx.catalog, contract = ctx.contract, in_item = true})
        end
    end
end

function check_element(element, ctx)
    local report = ctx.report
    local catalog = ctx.catalog
    local kind = catalog.kinds[element.name]
    if not kind then
        local reason = (catalog.unsupported or {})[element.name]
        if reason then
            complain(report, element, "<" .. element.name .. "> is not supported: " .. reason)
        else
            complain(report, element, "<" .. element.name .. "> is not a catalog component")
        end
        return
    end
    local seen = {}
    for _, attribute in ipairs(element.attributes) do
        seen[attribute.name] = true
        local ptype = (kind.props or {})[attribute.name] or (catalog.common or {})[attribute.name]
        if not ptype then
            complain(report, attribute, "<" .. element.name .. "> has no prop '" .. attribute.name .. "'")
        else
            local scope = ctx
            if element.name == "SectionList" and attribute.name == "headerSlot" then
                scope = {report = ctx.report, catalog = ctx.catalog, contract = ctx.contract, in_item = true}
            end
            check_prop(attribute.value, ptype, scope, attribute)
        end
    end
    for _, name in ipairs(kind.required or {}) do
        if not seen[name] then
            complain(report, element, "<" .. element.name .. "> requires prop '" .. name .. "'")
        end
    end
    if element.name == "AvatarPicker" and ctx.parent ~= "Screen" then
        complain(report, element, "an AvatarPicker fills a Screen's table header slot; it is a direct child of Screen")
    end
    if element.name == "TextInput" and seen.multiline then
        local refused = {"title", "prefill", "fill", "prefix", "titleColumn", "secure", "numeric", "email", "maxLength", "exact",
            "sanitize", "returns", "focus", "onFocus", "onSubmit", "onPress", "debounce", "onDebounce", "tone",
            "removable", "removeTitle", "onRemove", "removeControl", "marked", "onMark"}
        for _, name in ipairs(refused) do
            if seen[name] then
                complain(report, element, "a multiline TextInput takes no '" .. name .. "'; it is a text view with no title, options or debounce")
            end
        end
    end
    if element.name == "ProfileHeader" and ctx.parent ~= "Screen" then
        complain(report, element, "a ProfileHeader fills a Screen's table header slot; it is a direct child of Screen")
    end
    if element.name == "ProfileHeader" then
        for _, attribute in ipairs(element.attributes) do
            local wanted = BADGE_VIEW_KINDS[attribute.name]
            if wanted and attribute.value.kind == "path" then
                local kind = resolve(attribute.value, ctx)
                if kind and kind ~= "object" then
                    complain(report, attribute.value, attribute.value.text .. " is " .. kind .. ", expected an object holding " .. wanted)
                end
            end
        end
    end
    if element.name == "PhotoViewer" and ctx.parent ~= "Screen" then
        complain(report, element, "a PhotoViewer is a Screen-wide presentation; it is a direct child of Screen")

    end
    check_children(element, kind, ctx)
end

function check_module(module, catalog, file)
    local report = new_report(file)
    check_catalog(catalog, report)
    local contract = check_contract(module.contract, report)
    report.content = contract.content
    report.item = contract.item
    report.actions = contract.actions
    report.targets = contract.targets
    local bridges = {}
    for _, bridge in ipairs(report.bridges) do
        if bridges[bridge.name] then
            complain(report, bridge, "bridge '" .. bridge.name .. "' is used twice")
        end
        bridges[bridge.name] = bridge
    end
    check_element(module.root, {report = report, catalog = catalog, contract = contract, in_item = false})
    for _, name in ipairs(sorted_keys(report.delegates)) do
        if bridges[name] then
            complain(report, report.delegates[name], "delegate." .. name .. " is also a contract bridge method")
        end
    end
    return report
end

function check_source(text, file, catalog)
    return check_module(reader.parse_module(text, file), catalog, file)
end

function load_catalog(file)
    return reader.plain(reader.read_literal_file(file))
end
