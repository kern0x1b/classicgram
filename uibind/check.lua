local reader = import("spec.reader", {rootdir = path.join(os.scriptdir(), "..", "uigen")})
local sorted_keys = reader.sorted_keys

local ROOTS = {session = true, args = true, state = true, content = true}
local CONTENT = {text = "string", bool = "bool", int = "int64", int64 = "int64", double = "double", object = "object"}
local ARG = {["NSString *"] = "string", BOOL = "bool", double = "double", ["long long"] = "int64", NSInteger = "int64"}
local PRIMITIVE = {string = true, bool = true, double = true, int64 = true, object = true, list = true, row = true}
local METHOD_KEYS = {steps = true, map = true, assign = true, toggle = true, hook = true, unbound = true}
local STEP_KEYS = {call = true, id = true, input = true, each = true, cache = true, escape = true, output = true}
local MAP_KEYS = {from = true, via = true, to = true, each = true}
local TOGGLE_KEYS = {list = true, key = true, arg = true, field = true}

local function cap(name)
    return name:sub(1, 1):upper() .. name:sub(2)
end

local function listed(t)
    return t:sub(-2) == "[]"
end

local function base(t)
    return (t:gsub("%?$", ""):gsub("%[%]$", ""))
end

local function compatible(from, to)
    if to == "list" then
        return listed(from) or from == "list"
    end
    if from == "list" then
        return listed(to)
    end
    return base(from) == base(to) and listed(from) == listed(to)
end

local function arg_type(ctype)
    if ctype:match("^id") then
        return "object"
    end
    return ARG[ctype] or "object"
end

local function literal_fits(value, to)
    if type(value) == "number" then
        return to == "int64" or to == "double"
    end
    if type(value) == "boolean" then
        return to == "bool"
    end
    return type(value) == "string" and to == "string"
end

local function fits(ref, to)
    if ref.literal ~= nil then
        return literal_fits(ref.literal, to)
    end
    return compatible(ref.type, to)
end

local function value_expr(ref)
    if ref.literal == nil then
        return ref.expr
    end
    if type(ref.literal) == "boolean" then
        return ref.literal and "YES" or "NO"
    end
    if type(ref.literal) == "number" then
        return tostring(ref.literal)
    end
    return "@\"" .. ref.literal:gsub("\\", "\\\\"):gsub("\"", "\\\"") .. "\""
end

local function split(text)
    local parts = {}
    for part in text:gmatch("[^%.]+") do
        parts[#parts + 1] = part
    end
    return parts
end

local function is_reference(value, env)
    if type(value) ~= "string" then
        return false
    end
    local root = split(value)[1]
    return root ~= nil and value:find("%.") ~= nil and (ROOTS[root] or env.steps[root] ~= nil)
end

local function resolve_path(text, env, complain, at)
    local parts = split(text)
    local root, name = parts[1], parts[2]
    if root == "session" then
        if #parts ~= 2 or not env.session[name] then
            complain(at .. ": " .. text .. " is not a declared session value")
            return nil
        end
        env.shared.used_sessions[name] = true
        return {expr = "[@SELF@ session" .. cap(name) .. "]", type = env.session[name]}
    elseif root == "args" then
        if #parts ~= 2 or not env.args[name] then
            complain(at .. ": " .. text .. " is not an argument of this method")
            return nil
        end
        return {expr = name, type = env.args[name]}
    elseif root == "state" then
        if #parts ~= 2 or not env.state[name] then
            complain(at .. ": " .. text .. " is not a declared state field")
            return nil
        end
        return {expr = "@SELF@." .. name, type = env.state[name]}
    elseif root == "content" then
        if #parts ~= 2 or not env.content[name] then
            complain(at .. ": " .. text .. " is not a content field")
            return nil
        end
        return {expr = "@SELF@.content." .. name, type = env.content[name]}
    elseif root and env.steps[root] then
        local current = env.steps[root].type
        local expr, optional = root, false
        for index = 2, #parts do
            local owner = env.seam.types[base(current)] or {}
            local field = (owner.fields or {})[parts[index]]
            if not field or listed(current) then
                complain(at .. ": " .. text .. " has no field " .. parts[index])
                return nil
            end
            optional = optional or field:sub(-1) == "?"
            expr = expr .. "." .. parts[index]
            current = field
        end
        return {expr = expr, type = current, optional = optional}
    end
    complain(at .. ": " .. tostring(text) .. " is not a reference")
    return nil
end

local function resolve_operand(value, env, complain, at)
    if is_reference(value, env) or (type(value) == "string" and env.steps[value]) then
        return resolve_path(value, env, complain, at)
    end
    if type(value) == "number" or type(value) == "boolean" or type(value) == "string" then
        return {literal = value}
    end
    complain(at .. ": a value is a reference or a literal")
    return nil
end

local function resolve_converter(name, sources, env, complain, at)
    local decl = env.converters[name]
    if not decl then
        complain(at .. ": no converter " .. tostring(name))
        return nil
    end
    env.shared.used_converters[name] = true
    if #sources ~= #decl["in"] then
        complain(at .. ": " .. name .. " takes " .. #decl["in"] .. " inputs, the binding gives " .. #sources)
        return nil
    end
    local args = {}
    for index, source in ipairs(sources) do
        local ref = resolve_operand(source, env, complain, at)
        if not ref then
            return nil
        end
        if not fits(ref, decl["in"][index]) then
            complain(at .. ": input " .. index .. " of " .. name .. " does not fit " .. decl["in"][index])
            return nil
        end
        args[index] = value_expr(ref)
    end
    return {name = name, args = args, outs = decl.out, expr = name .. "(" .. table.concat(args, ", ") .. ")"}
end

local function resolve_input(value, env, complain, at, expected)
    if type(value) == "table" then
        if type(value.via) ~= "string" or value.from == nil then
            complain(at .. ": a converter needs via and from")
            return nil
        end
        local sources = type(value.from) == "table" and value.from or {value.from}
        local call = resolve_converter(value.via, sources, env, complain, at)
        if not call then
            return nil
        end
        if #call.outs ~= 1 or not compatible(call.outs[1], expected) then
            complain(at .. ": " .. value.via .. " must give one " .. expected)
            return nil
        end
        return {expr = call.expr}
    end
    local ref = resolve_operand(value, env, complain, at)
    if not ref then
        return nil
    end
    if ref.optional then
        complain(at .. ": " .. tostring(value) .. " is optional, so it needs a converter (via)")
        return nil
    end
    if not fits(ref, expected) then
        complain(at .. ": " .. tostring(value) .. " does not fit " .. expected)
        return nil
    end
    return {expr = value_expr(ref)}
end

local function resolve_target(text, env, complain, at)
    local root, name = tostring(text):match("^(%w+)%.([%w_]+)$")
    if root == "content" and env.writable[name] then
        return {expr = "@SELF@.content." .. name, type = env.content[name], key = text}
    elseif root == "state" and env.state[name] then
        return {expr = "@SELF@." .. name, type = env.state[name], key = text}
    end
    complain(at .. ": " .. tostring(text) .. " is not a writable content or state field")
    return nil
end

local function check_escape(step, env, complain, here, plan)
    if step.call ~= nil or step.input ~= nil or step.each ~= nil or step.cache ~= nil then
        complain(here .. ": escape takes no call, input, each or cache")
    end
    if type(step.id) ~= "string" or not step.id:match("^[%a_][%w_]*$") or ROOTS[step.id] or env.steps[step.id] then
        complain(here .. ": id must be a new identifier")
        return
    end
    if type(step.output) ~= "string" or not env.seam.types[base(step.output)] then
        complain(here .. ": output is a seam type, optionally a list")
        return
    end
    env.steps[step.id] = {type = step.output}
    plan.steps[#plan.steps + 1] = {escape = true, id = step.id, output = step.output, hook = "call" .. cap(step.id)}
end

local function check_steps(steps, env, complain, at, plan)
    for index, step in ipairs(steps) do
        local here = at .. ".steps[" .. index .. "]"
        for key in pairs(step) do
            if not STEP_KEYS[key] then
                complain(here .. ": unknown key " .. key)
            end
        end
        local op = env.seam.operations[step.call]
        if step.escape ~= nil then
            check_escape(step, env, complain, here, plan)
        elseif not op then
            complain(here .. ": no operation " .. tostring(step.call) .. " in the seam")
        else
            local inputs = op.input or {}
            local keys = sorted_keys(inputs)
            local given = step.input or {}
            local sender = op.sender or {}
            local sender_inputs = sender.inputs or {}
            for key in pairs(given) do
                if inputs[key] == nil then
                    complain(here .. ": " .. key .. " is not an input of " .. step.call)
                end
            end
            if type(step.id) ~= "string" or not step.id:match("^[%a_][%w_]*$") or ROOTS[step.id] or env.steps[step.id] then
                complain(here .. ": id must be a new identifier")
            end
            local source = nil
            if step.each ~= nil then
                if type(step.each) ~= "string" then
                    complain(here .. ": each is a path to a list")
                else
                    source = resolve_path(step.each, env, complain, here)
                    if source and not listed(source.type) then
                        complain(here .. ": each needs a list, " .. step.each .. " is " .. source.type)
                        source = nil
                    end
                end
                if #keys ~= 1 or given[keys[1]] ~= "element" then
                    complain(here .. ": each calls once per element, so its one input is element")
                end
                if step.cache ~= nil then
                    if type(step.cache) ~= "string" then
                        complain(here .. ": cache is a hook name")
                    else
                        env.shared.caches[step.cache] = true
                    end
                end
            else
                if step.cache ~= nil then
                    complain(here .. ": cache belongs to each")
                end
                for _, key in ipairs(keys) do
                    if given[key] == nil then
                        complain(here .. ": missing input " .. key)
                    end
                end
            end
            if #sender_inputs > 1 then
                complain(here .. ": a sender takes one input in this version")
            end
            local arg = nil
            local key = sender_inputs[1]
            if key ~= nil then
                if step.each ~= nil then
                    if key ~= keys[1] or not inputs[key] or not compatible(base(source and source.type or "list"), inputs[key]) then
                        complain(here .. ": the element does not fit " .. key)
                    end
                    arg = "elementId"
                elseif given[key] ~= nil then
                    local resolved = resolve_input(given[key], env, complain, here .. "." .. key, inputs[key])
                    arg = resolved and resolved.expr
                end
            end
            if type(step.id) == "string" and step.id:match("^[%a_][%w_]*$") and not env.steps[step.id] then
                env.steps[step.id] = {type = op.output .. (step.each ~= nil and "[]" or "")}
            end
            plan.steps[#plan.steps + 1] = {
                each = step.each ~= nil,
                id = step.id,
                call = step.call,
                sender = sender,
                arg = arg,
                source = source and source.expr,
                element = source and base(source.type),
                cache = step.cache,
                output = op.output,
            }
        end
    end
end

local function check_map(entry, env, complain, at, plan)
    for key in pairs(entry) do
        if not MAP_KEYS[key] then
            complain(at .. ": unknown key " .. key)
        end
    end
    if type(entry.to) ~= "table" or #entry.to == 0 then
        complain(at .. ": to lists the targets")
        return
    end
    local targets = {}
    for index, text in ipairs(entry.to) do
        targets[index] = resolve_target(text, env, complain, at)
        if not targets[index] then
            return
        end
        env.shared.writes[text] = true
    end
    local sources = type(entry.from) == "table" and entry.from or {entry.from}
    if entry.each == true then
        local source = resolve_operand(entry.from, env, complain, at)
        if not source or source.literal ~= nil or not listed(source.type) then
            complain(at .. ": each maps a list")
            return
        end
        local decl = env.converters[entry.via]
        if type(entry.via) ~= "string" or not decl or #targets ~= 1 or not listed(targets[1].type) then
            complain(at .. ": each needs a converter via and one list target")
            return
        end
        env.shared.used_converters[entry.via] = true
        local element = base(source.type)
        if #decl["in"] ~= 1 or not compatible(element, decl["in"][1]) or #decl.out ~= 1 or not compatible(decl.out[1], base(targets[1].type)) then
            complain(at .. ": " .. entry.via .. " does not fit each " .. element .. " into the target")
            return
        end
        plan.maps[#plan.maps + 1] = {each = true, source = source.expr, element = element, via = entry.via, target = targets[1]}
    elseif type(entry.via) == "string" then
        local call = resolve_converter(entry.via, sources, env, complain, at)
        if not call then
            return
        end
        if #call.outs ~= #targets then
            complain(at .. ": " .. entry.via .. " gives " .. #call.outs .. " outputs for " .. #targets .. " targets")
            return
        end
        for index, target in ipairs(targets) do
            if not compatible(call.outs[index], target.type) then
                complain(at .. ": output " .. index .. " of " .. entry.via .. " does not fit " .. target.key)
                return
            end
        end
        plan.maps[#plan.maps + 1] = {via = entry.via, args = call.args, outs = call.outs, targets = targets}
    else
        if #sources ~= 1 or #targets ~= 1 then
            complain(at .. ": a plain path maps to one target")
            return
        end
        local source = resolve_operand(sources[1], env, complain, at)
        if not source or source.literal ~= nil then
            complain(at .. ": a plain map copies a path")
            return
        end
        if source.optional then
            complain(at .. ": " .. tostring(sources[1]) .. " is optional, so it needs a converter (via)")
            return
        end
        if not fits(source, targets[1].type) then
            complain(at .. ": " .. tostring(sources[1]) .. " does not fit " .. targets[1].key)
            return
        end
        plan.maps[#plan.maps + 1] = {expr = source.expr, target = targets[1]}
    end
end

local function check_assign(entry, env, complain, at, plan)
    for _, field in ipairs(sorted_keys(entry)) do
        local here = at .. "." .. field
        local target = resolve_target(field, env, complain, here)
        local ref = resolve_operand(entry[field], env, complain, here)
        if target and ref then
            if ref.optional or not fits(ref, target.type) then
                complain(here .. ": value does not fit " .. field)
            else
                env.shared.writes[field] = true
                plan.assigns[#plan.assigns + 1] = {target = target.expr, value = value_expr(ref)}
            end
        end
    end
end

local function check_toggle(entry, env, complain, at, plan)
    for key in pairs(entry) do
        if not TOGGLE_KEYS[key] then
            complain(at .. ": unknown key " .. key)
        end
    end
    local list = tostring(entry.list):match("^content%.([%w_]+)$")
    if not list or env.content[list] ~= "row[]" then
        complain(at .. ": toggle needs a content list")
        return
    end
    if not env.item[entry.key] then
        complain(at .. ": " .. tostring(entry.key) .. " is not an item field")
    end
    local field_type = env.item[entry.field] or (entry.field == "selected" and "bool" or nil)
    if field_type ~= "bool" then
        complain(at .. ": " .. tostring(entry.field) .. " is not a boolean item field")
    end
    if env.args[entry.arg] ~= "object" then
        complain(at .. ": " .. tostring(entry.arg) .. " is not an item argument")
    end
    plan.toggle = {list = "@SELF@.content." .. list, key = entry.key, arg = entry.arg, field = entry.field}
end

function check_binding(binding, seam, screen, root)
    local errors = {}
    local function complain(message)
        errors[#errors + 1] = message
    end

    local derived, record_of, contract = {}, {}, {}
    for _, method in ipairs(screen.shape.methods) do
        if method.kind == "derived" then
            derived[method.field] = true
        end
        if method.kind ~= "content" then
            record_of[method.name] = method
            contract[#contract + 1] = method.name
        end
    end

    local content, writable = {}, {}
    for _, name in ipairs(sorted_keys(screen.report.content or {})) do
        local ctype = screen.report.content[name]
        content[name] = type(ctype) == "table" and "row[]" or CONTENT[ctype]
        writable[name] = not derived[name]
    end
    local item = {}
    for _, field in ipairs(sorted_keys(screen.report.item or {})) do
        item[field] = CONTENT[screen.report.item[field]]
    end
    for _, property in ipairs(screen.shape.items or {}) do
        if property.declaration == "BOOL selected" then
            item.selected = "bool"
        end
    end

    local shared = {writes = {}, caches = {}, used_converters = {}, used_sessions = {}}
    local converters = binding.converters or {}
    for _, name in ipairs(sorted_keys(converters)) do
        local decl = converters[name]
        if type(decl) ~= "table" or type(decl["in"]) ~= "table" or type(decl.out) ~= "table" or #decl.out == 0 then
            complain("converter " .. name .. " needs in and out lists, with at least one out")
        else
            for _, t in ipairs(decl["in"]) do
                if not PRIMITIVE[base(t)] and not seam.types[base(t)] then
                    complain("converter " .. name .. ": unknown input type " .. t)
                end
            end
            for _, t in ipairs(decl.out) do
                if not PRIMITIVE[base(t)] and not seam.types[base(t)] then
                    complain("converter " .. name .. ": unknown output type " .. t)
                end
            end
            local file = path.join(root, tostring(decl.header))
            if type(decl.header) ~= "string" or not os.isfile(file) then
                complain("converter " .. name .. ": header " .. tostring(decl.header) .. " does not exist")
            else
                local _, _, params = io.readfile(file):find(name .. "%s*%(([^%);]*)%)")
                if not params then
                    complain("converter " .. name .. ": " .. decl.header .. " does not declare it")
                else
                    local count = 0
                    if params:match("%S") and not params:match("^%s*void%s*$") then
                        local _, commas = params:gsub(",", "")
                        count = commas + 1
                    end
                    local expected = #decl["in"] + (#decl.out == 1 and 0 or #decl.out)
                    if count ~= expected then
                        complain("converter " .. name .. ": " .. decl.header .. " declares " .. count .. " parameters, the binding needs " .. expected)
                    end
                end
            end
        end
    end

    local methods = binding.methods or {}
    for _, name in ipairs(sorted_keys(methods)) do
        if not record_of[name] then
            complain("binding names " .. name .. ", which the contract does not declare")
        end
    end

    local plans = {}
    for _, name in ipairs(contract) do
        local entry = methods[name]
        local record = record_of[name]
        if entry == nil then
            complain("delegate method " .. name .. " has no binding: add steps, assign, toggle or hook, or declare it unbound")
        elseif type(entry) ~= "table" then
            complain(name .. " must be an object")
        else
            local env = {
                seam = seam,
                shared = shared,
                args = {},
                steps = {},
                session = binding.session or {},
                state = binding.state or {},
                content = content,
                writable = writable,
                item = item,
                converters = converters,
            }
            for _, part in ipairs(record.parts or {}) do
                if part.name and part.name ~= "completion" and part.type then
                    env.args[part.name] = arg_type(part.type)
                end
            end
            local plan = {name = name, record = record, steps = {}, maps = {}, assigns = {}}
            local modes = {}
            for key in pairs(entry) do
                if not METHOD_KEYS[key] then
                    complain(name .. ": unknown key " .. key)
                end
                if key ~= "map" then
                    modes[#modes + 1] = key
                end
            end
            if #modes ~= 1 then
                complain(name .. ": declare exactly one of steps, assign, toggle, hook or unbound")
            end
            local mode = modes[1]
            plan.mode = mode
            if mode == "steps" then
                if record.kind ~= "load" and record.kind ~= "save" then
                    complain(name .. ": steps need a load or save method")
                end
                check_steps(entry.steps or {}, env, complain, name, plan)
                for index, map in ipairs(entry.map or {}) do
                    check_map(map, env, complain, name .. ".map[" .. index .. "]", plan)
                end
            elseif entry.map ~= nil then
                complain(name .. ": map needs steps")
            elseif mode == "assign" then
                if record.kind ~= "delegate" then
                    complain(name .. ": assign needs a method without a result")
                end
                check_assign(entry.assign, env, complain, name, plan)
            elseif mode == "toggle" then
                if record.kind ~= "select" then
                    complain(name .. ": toggle needs the item selection")
                end
                check_toggle(entry.toggle, env, complain, name, plan)
            elseif mode == "hook" or mode == "unbound" then
                if entry[mode] ~= true then
                    complain(name .. ": " .. mode .. " must be true")
                end
            end
            plans[#plans + 1] = plan
        end
    end

    for _, name in ipairs(sorted_keys(writable)) do
        if writable[name] and not shared.writes["content." .. name] then
            complain("content field " .. name .. " is written by no map or assign and has no hook")
        end
    end
    for _, name in ipairs(sorted_keys(converters)) do
        if not shared.used_converters[name] then
            complain("converter " .. name .. " is declared but no binding uses it")
        end
    end
    for _, name in ipairs(sorted_keys(binding.session or {})) do
        if not shared.used_sessions[name] then
            complain("session " .. name .. " is declared but no binding uses it")
        end
    end
    if #errors > 0 then
        raise("uibind: " .. screen.spec .. ": " .. table.concat(errors, "; "))
    end
    return {methods = plans, session = binding.session or {}, state = binding.state or {}, converters = converters, caches = sorted_keys(shared.caches), item = item}
end
