local reader = import("spec.reader", {rootdir = path.join(os.scriptdir(), "..")})
local plain = reader.plain
local sorted_keys = reader.sorted_keys
local render = import("template_render", {rootdir = os.scriptdir()})
local swift_screen = import("screen_swift", {rootdir = os.scriptdir()})
render.configure(path.join(os.scriptdir(), "..", "templates", "objc", "screen"), nil)

local DEFAULT_TYPES = {text = "NSString *", bool = "BOOL", int = "NSInteger", int64 = "long long", double = "double", object = "id"}
local TYPES = DEFAULT_TYPES
local TABLE_STYLES = {grouped = "UGTableStyleGrouped", plain = "UGTableStylePlain"}
local FIDELITY_WORDS = {
    separator = {system = true, grouped = true, none = true},
    alignment = {system = true, leading = true},
    link_highlight = {system = true, white = true},
    appear = {keep = true, reload = true},
}
local SCREEN_PROPS = {title = true, fidelity = true, tableStyle = true, leftItem = true, rightItem = true, revealsChecked = true}
local SECTION_PROPS = {header = true, footer = true, status = true, when = true}
local STATUS_FOOTERS = {loading = "loadingFooter", failed = "loadFailedFooter", empty = "emptyFooter"}
local FLATLIST_PROPS = {data = true, keyExtractor = true}
local KEY_FORMATS = {text = "%@", int = "%lld", int64 = "%lld"}
local ROW_PROPS = {
    TextInput = {value = true, placeholder = true, maxLength = true, onChangeText = true, fill = true, returns = true, when = true},
    Cell = {title = true, subtitle = true, accessory = true, value = true, detail = true, userId = true, chatId = true, titleStyle = true, onValueChange = true, destructive = true, onPress = true, when = true},
    Map = {height = true, latitude = true, longitude = true, onPress = true, when = true},
}
local COMPLETION = {label = "completion", type = "void (^)(NSError *error)", name = "completion"}

local function fail(message)
    raise("screen emitter: " .. message)
end

local function cap(word)
    return word:sub(1, 1):upper() .. word:sub(2)
end

local function lower(word)
    return word:sub(1, 1):lower() .. word:sub(2)
end

local function type_of(ctype)
    return type(ctype) == "table" and "NSArray *" or TYPES[ctype]
end

local function declaration(ctype, name)
    local base = type_of(ctype)
    return base .. (base:sub(-1) == "*" and "" or " ") .. name
end

local function attribute_of(ctype)
    if ctype == "text" or type(ctype) == "table" then
        return "copy"
    end
    return ctype == "object" and "strong" or "assign"
end

local function entry(object, key)
    for _, item in ipairs(object.entries) do
        if item.key == key then
            return item.value
        end
    end
    return nil
end

local function key_expression(key)
    return "UGStr_" .. (key:gsub("%.", "_")) .. "()"
end

local function localized(node, what)
    local entries = node and node.kind == "object" and node.entries
    if not entries or #entries ~= 1 or entries[1].key ~= "key" or entries[1].value.kind ~= "string" then
        fail(what .. " takes {key: \"...\"}")
    end
    return key_expression(entries[1].value.value)
end

local function props_of(element, allowed)
    local props = {}
    for _, attribute in ipairs(element.attributes) do
        if not allowed[attribute.name] then
            fail("<" .. element.name .. "> takes no " .. attribute.name .. " in this slice of the emitter")
        end
        props[attribute.name] = attribute.value
    end
    return props
end

local function required(props, name, what)
    if not props[name] then
        fail("<" .. what .. "> needs " .. name)
    end
    return props[name]
end

local function chain(receiver, selector)
    return "[" .. receiver .. " " .. selector .. "]"
end

local function signature(node)
    if node.kind == "path" then
        return "path:" .. node.text
    elseif node.kind == "object" then
        local keys = {}
        for _, item in ipairs(node.entries) do
            keys[#keys + 1] = item.key .. "=" .. signature(item.value)
        end
        table.sort(keys)
        return "{" .. table.concat(keys, ",") .. "}"
    end
    return tostring(node.kind) .. ":" .. tostring(node.value)
end

local function path_expression(node, ctx)
    local parts = node.parts
    if parts[1] == "item" and #parts == 2 and ctx.item_scope then
        ctx.item_selected = ctx.item_selected or parts[2] == "selected"
        return "item." .. parts[2]
    end
    if parts[1] ~= "dto" or #parts ~= 2 then
        fail(node.text .. " is not in this slice of the emitter")
    end
    local field = parts[2]
    if field == "canSave" then
        return "[self canSave]"
    end
    if ctx.derived[field] then
        if ctx.scope ~= "build" then
            fail(node.text .. " is derived, and only the screen build reads derived values")
        end
        ctx.used_derived[field] = true
        return field
    end
    if ctx.content[field] then
        return "content." .. field
    end
    fail(node.text .. " is not in the contract content")
end

local function expression(node, ctx)
    if node.kind == "string" then
        return '@"' .. node.value .. '"'
    elseif node.kind == "number" then
        return string.format("%.10g", node.value)
    elseif node.kind == "bool" then
        return node.value and "YES" or "NO"
    elseif node.kind == "path" then
        return path_expression(node, ctx)
    end
    fail("this value is not in this slice of the emitter")
end

local function delegate_info(node, ctx)
    local name = node.kind == "path" and node.parts[1] == "delegate" and #node.parts == 2 and node.parts[2]
    local delegate = name and ctx.report.delegates[name]
    if not delegate then
        fail("expects delegate.<name>")
    end
    return name, delegate.payload
end

local function delegate_block(node, ctx)
    local name, payload = delegate_info(node, ctx)
    local call = "[weakSelf.bridge " .. name
    if payload == "string" then
        return "^(NSString *text) { " .. call .. ":text]; }"
    elseif payload == "bool" then
        return "^(BOOL on) { " .. call .. ":on]; [weakSelf refreshScreen]; }"
    elseif payload == "none" then
        return "^{ " .. call .. "]; [weakSelf refreshScreen]; }"
    end
    fail("delegate." .. name .. " takes an " .. payload .. " payload, which no row in this slice sends")
end

local function navigate_of(node)
    local navigate = node.kind == "object" and entry(node, "navigate")
    if not navigate or navigate.kind ~= "object" then
        fail("expects {navigate: {to, params, onResult}}")
    end
    return navigate
end

local function navigate_call(node, ctx)
    local navigate = navigate_of(node)
    local to = entry(navigate, "to")
    if not to or to.kind ~= "string" or not ctx.contract.targets[to.value] then
        fail("navigate names a declared target in to")
    end
    local sig = signature(navigate)
    local known = ctx.navigations[to.value]
    if known and known.signature ~= sig then
        fail("navigate to '" .. to.value .. "' is written two ways")
    end
    if not known then
        ctx.navigations[to.value] = {node = navigate, signature = sig}
    end
    return "[weakSelf open" .. cap(to.value) .. "]"
end

local function navigate_block(node, ctx)
    if #node.entries ~= 1 then
        fail("an event with navigate has only navigate")
    end
    return "^{ " .. navigate_call(node, ctx) .. "; }"
end

local function event_block(node, ctx)
    if node.kind == "object" and entry(node, "select") then
        ctx.selects = true
        return "^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }"
    end
    if node.kind == "object" and entry(node, "pick") then
        ctx.picks = true
        return "^{ [weakSelf pickItem:item]; }"
    end
    return node.kind == "object" and navigate_block(node, ctx) or delegate_block(node, ctx)
end

local function switch_block(node, ctx)
    if node.kind ~= "object" or not entry(node, "off") then
        return delegate_block(node, ctx)
    end
    if #node.entries ~= 2 then
        fail("a switch with navigate takes navigate and off, and nothing else")
    end
    local name, payload = delegate_info(entry(node, "off"), ctx)
    if payload ~= "none" then
        fail("off names a delegate that takes no payload")
    end
    return "^(BOOL on) { if (on) { " .. navigate_call(node, ctx) .. "; } else { [weakSelf.bridge " .. name .. "]; [weakSelf refreshScreen]; } }"
end

local function action_block(node, ctx)
    local name = node.kind == "path" and node.parts[1] == "actions" and #node.parts == 2 and node.parts[2]
    if not name or not ctx.report.actions[name] then
        fail("expects actions.<name>")
    end
    if name ~= "save" then
        fail("actions." .. name .. " is not in this slice of the emitter; only actions.save")
    end
    return "^{ [weakSelf save]; }"
end

local function fidelity_expression(node, ctx)
    if node.kind ~= "string" then
        fail("fidelity is a preset name in quotes")
    end
    local preset = ctx.options.fidelity and ctx.options.fidelity[node.value]
    if not preset then
        fail("fidelity '" .. node.value .. "' is not a preset of the fidelity argument")
    end
    for word, allowed in pairs(FIDELITY_WORDS) do
        if not allowed[preset[word]] then
            fail("fidelity '" .. node.value .. "' has " .. word .. " '" .. tostring(preset[word]) .. "'")
        end
    end
    return string.format("UGTableFidelityMake(UGTableSeparator%s, UGTableAlignment%s, UGTableLinkHighlight%s, UGTableAppear%s, %d, %d, %d)",
        cap(preset.separator), cap(preset.alignment), cap(preset.link_highlight), cap(preset.appear),
        preset.untitled_header, preset.untitled_footer, preset.row_height)
end

local function text_row(ctx, id, props)
    local row = "[UGTableRow textRowWithIdentifier:" .. id .. " title:nil text:" .. expression(required(props, "value", "TextInput"), ctx)
    local placeholder = props.placeholder and localized(props.placeholder, "placeholder") or "nil"
    row = row .. " placeholder:" .. placeholder .. " numeric:NO secure:NO changed:" .. delegate_block(required(props, "onChangeText", "TextInput"), ctx) .. "]"
    if props.maxLength then
        row = chain(row, "limitedToLength:" .. expression(props.maxLength, ctx))
    end
    if props.fill then
        if props.fill.kind ~= "bool" or props.fill.value ~= true then
            fail("fill is true or not given")
        end
        row = chain(row, "fillingRow")
    end
    if props.returns then
        if props.returns.kind ~= "string" or (props.returns.value ~= "next" and props.returns.value ~= "done") then
            fail("returns is next or done")
        end
        if props.returns.value == "next" then
            row = chain(row, "returningToNext")
        end
    end
    return row
end

local function text_value(node, ctx, what)
    if node.kind == "path" then
        return expression(node, ctx)
    end
    return localized(node, what)
end

local function cell_row(ctx, id, props)
    local avatar = props.accessory and props.accessory.kind == "string" and props.accessory.value == "avatar"
    if not avatar and (props.subtitle or props.userId or props.chatId) then
        fail("subtitle, userId and chatId are for an avatar Cell")
    end
    local checkmark = props.accessory and props.accessory.kind == "string" and props.accessory.value == "checkmark"
    local disclosure = props.accessory and props.accessory.kind == "string" and props.accessory.value == "disclosure"
    if props.detail and not checkmark and not disclosure then
        fail("detail is for a disclosure or a checkmark Cell")
    end
    if props.titleStyle and not checkmark then
        fail("titleStyle is for a checkmark Cell")
    end
    local title = text_value(required(props, "title", "Cell"), ctx, "Cell title")
    if props.accessory and props.accessory.kind == "string" and props.accessory.value == "switch" then
        local value = required(props, "value", "Cell")
        local changed = switch_block(required(props, "onValueChange", "Cell"), ctx)
        return "[UGTableRow switchRowWithIdentifier:" .. id .. " title:" .. title .. " on:" .. expression(value, ctx) .. " changed:" .. changed .. "]"
    end
    if props.destructive and props.destructive.kind == "bool" and props.destructive.value == true then
        return "[UGTableRow destructiveRowWithIdentifier:" .. id .. " title:" .. title .. " enabled:YES action:" .. delegate_block(required(props, "onPress", "Cell"), ctx) .. "]"
    end
    if props.accessory and props.accessory.kind == "string" and props.accessory.value == "disclosure" then
        local detail = props.detail and expression(props.detail, ctx) or "nil"
        local action = event_block(required(props, "onPress", "Cell"), ctx)
        return "[UGTableRow disclosureRowWithIdentifier:" .. id .. " title:" .. title .. " detail:" .. detail .. " action:" .. action .. "]"
    end
    if avatar then
        local subtitle = props.subtitle and text_value(props.subtitle, ctx, "Cell subtitle") or "nil"
        local action = event_block(required(props, "onPress", "Cell"), ctx)
        if props.userId and not props.chatId then
            return "[UGTableRow avatarRowWithIdentifier:" .. id .. " title:" .. title .. " subtitle:" .. subtitle .. " userId:" .. expression(props.userId, ctx) .. " action:" .. action .. "]"
        end
        if props.chatId and not props.userId then
            return "[UGTableRow chatAvatarRowWithIdentifier:" .. id .. " title:" .. title .. " subtitle:" .. subtitle .. " chatId:" .. expression(props.chatId, ctx) .. " action:" .. action .. "]"
        end
        fail("an avatar Cell takes exactly one of userId and chatId")
    end
    if checkmark then
        local checked = expression(required(props, "value", "Cell"), ctx)
        local detail = props.detail and expression(props.detail, ctx) or "nil"
        local action = event_block(required(props, "onPress", "Cell"), ctx)
        local row = chain("[UGTableRow valueRowWithIdentifier:" .. id .. " title:" .. title .. " detail:" .. detail .. " copyable:NO]", "tappedWith:" .. action)
        if props.titleStyle then
            row = chain(row, "styledWithTitleStyle:UGTableTextStyleBold17 detailStyle:UGTableTextStyleSystem detailLines:1 disclosed:NO")
        end
        return chain(row, "checkedWhen:" .. checked)
    end
    fail("this Cell form is not in this slice of the emitter")
end

local function map_row(ctx, id, props)
    ctx.uses_map = true
    local data = "[UGTableLocationMapData dataWithLatitude:" .. expression(required(props, "latitude", "Map"), ctx)
        .. " longitude:" .. expression(required(props, "longitude", "Map"), ctx) .. "]"
    local row = "[UGTableRow componentRowWithIdentifier:" .. id .. " height:" .. expression(required(props, "height", "Map"), ctx) .. " data:" .. data .. "]"
    return chain(row, "tappedWith:" .. navigate_block(required(props, "onPress", "Map"), ctx))
end

local function row_statement(ctx, section, id, child)
    local allowed = ROW_PROPS[child.name]
    if not allowed then
        fail("<" .. child.name .. "> is not in this slice of the emitter")
    end
    local props = props_of(child, allowed)
    local row
    if child.name == "TextInput" then
        row = text_row(ctx, id, props)
    elseif child.name == "Cell" then
        row = cell_row(ctx, id, props)
    else
        row = map_row(ctx, id, props)
    end
    local statement = "[" .. section .. " addRow:" .. row .. "];"
    if props.when then
        statement = "if (" .. expression(props.when, ctx) .. ") " .. statement
    end
    return statement
end

local function flatlist_lines(ctx, section, node, body)
    local props = props_of(node, FLATLIST_PROPS)
    local data = required(props, "data", "FlatList")
    if data.kind ~= "path" or data.parts[1] ~= "dto" or #data.parts ~= 2 or type(ctx.content[data.parts[2]]) ~= "table" then
        fail("FlatList data is a list of the contract, dto.<list>")
    end
    local key = required(props, "keyExtractor", "FlatList")
    local ktype = key.kind == "string" and ctx.report.item[key.value]
    if not ktype or not KEY_FORMATS[ktype] then
        fail("keyExtractor names a text, int or int64 item field")
    end
    local cast = ktype == "text" and "" or "(long long)"
    local identifier = '[NSString stringWithFormat:@"' .. section .. "_" .. KEY_FORMATS[ktype] .. '", ' .. cast .. "item." .. key.value .. "]"
    body[#body + 1] = "for (id<" .. ctx.name .. "Item> item in content." .. data.parts[2] .. ") {"
    ctx.item_scope = true
    body[#body + 1] = "    " .. row_statement(ctx, section, identifier, node.children[1])
    ctx.item_scope = false
    body[#body + 1] = "}"
end

local function status_lines(ctx, section, node, body)
    if not ctx.load then
        fail("a status needs a load in the contract")
    end
    body[#body + 1] = section .. ".loading = !self.loaded && !self.loadFailed;"
    body[#body + 1] = section .. ".loadFailed = self.loadFailed;"
    for _, item in ipairs(node.entries) do
        local footer = STATUS_FOOTERS[item.key] or fail("status has no key '" .. item.key .. "'")
        body[#body + 1] = section .. "." .. footer .. " = " .. localized(item.value, "status " .. item.key) .. ";"
    end
end

local function section_lines(ctx, node, index, body)
    if node.name ~= "Section" then
        fail("<" .. node.name .. "> is not in this slice of the emitter; a Screen holds Section elements")
    end
    local props = props_of(node, SECTION_PROPS)
    local var = "section" .. index
    local header = props.header and text_value(props.header, ctx, "header") or "nil"
    local footer = props.footer and text_value(props.footer, ctx, "footer") or "nil"
    body[#body + 1] = "UGTableSection *" .. var .. " = [UGTableSection sectionWithIdentifier:@\"" .. var .. "\" header:" .. header .. " footer:" .. footer .. "];"
    if props.status then
        status_lines(ctx, var, props.status, body)
    end
    for rowIndex, child in ipairs(node.children) do
        if child.name == "FlatList" then
            flatlist_lines(ctx, var, child, body)
        else
            body[#body + 1] = row_statement(ctx, var, '@"' .. var .. "_row" .. rowIndex .. '"', child)
        end
    end
    local add = "[screen addSection:" .. var .. "];"
    if props.when then
        add = "if (" .. expression(props.when, ctx) .. ") " .. add
    end
    body[#body + 1] = add
end

local function bar_action_block(node, ctx)
    if node.kind == "object" and entry(node, "dismiss") then
        return "^{ [weakSelf.navigationController.presentingViewController dismissViewControllerAnimated:YES completion:nil]; }"
    end
    if node.kind == "path" and node.parts[1] == "delegate" then
        return delegate_block(node, ctx)
    end
    return action_block(node, ctx)
end

local function right_item_lines(ctx, node, body)
    if node.kind ~= "object" or #node.entries ~= 3 then
        fail("rightItem takes title, onPress and enabled")
    end
    body[#body + 1] = "UGTableBarItem *rightBarItem = [UGTableBarItem barItem];"
    body[#body + 1] = "rightBarItem.title = " .. localized(entry(node, "title"), "rightItem title") .. ";"
    body[#body + 1] = "rightBarItem.action = " .. bar_action_block(entry(node, "onPress") or fail("rightItem needs onPress"), ctx) .. ";"
    body[#body + 1] = "rightBarItem.enabled = " .. expression(entry(node, "enabled") or fail("rightItem needs enabled"), ctx) .. ";"
    body[#body + 1] = "rightBarItem.bold = YES;"
    body[#body + 1] = "screen.rightBarItems = @[ rightBarItem ];"
end

local function left_item_lines(ctx, node, body)
    if node.kind ~= "object" or #node.entries ~= 2 then
        fail("leftItem takes title and onPress")
    end
    body[#body + 1] = "UGTableBarItem *leftBarItem = [UGTableBarItem barItem];"
    body[#body + 1] = "leftBarItem.title = " .. localized(entry(node, "title"), "leftItem title") .. ";"
    body[#body + 1] = "leftBarItem.action = " .. bar_action_block(entry(node, "onPress") or fail("leftItem needs onPress"), ctx) .. ";"
    body[#body + 1] = "screen.leftBarItems = @[ leftBarItem ];"
end

local function build_method(ctx)
    local root = ctx.root
    if root.name ~= "Screen" then
        fail("the root element is a Screen")
    end
    local props = props_of(root, SCREEN_PROPS)
    local title = text_value(required(props, "title", "Screen"), ctx, "Screen title")
    local fidelity = fidelity_expression(required(props, "fidelity", "Screen"), ctx)
    local body = {}
    body[#body + 1] = "UGTableScreen *screen = [UGTableScreen screenWithTitle:" .. title .. " copiedText:nil fidelity:" .. fidelity .. "];"
    if props.revealsChecked then
        if props.revealsChecked.kind ~= "bool" or props.revealsChecked.value ~= true then
            fail("revealsChecked is true or not given")
        end
        body[#body + 1] = "screen.revealsChecked = YES;"
    end
    if props.leftItem then
        left_item_lines(ctx, props.leftItem, body)
    end
    if props.rightItem then
        right_item_lines(ctx, props.rightItem, body)
    end
    for index, section in ipairs(root.children) do
        section_lines(ctx, section, index, body)
    end
    local derived = {}
    for _, field in ipairs(sorted_keys(ctx.used_derived)) do
        local bridge = ctx.derived_bridge[field]
        local values = {}
        for index, arg in ipairs(bridge.args) do
            values[index] = "content." .. arg
        end
        derived[#derived + 1] = declaration(ctx.content[field], field) .. " = [self.bridge " .. ctx.message(bridge, values) .. "];"
    end
    return render.fragment("method_build", {name = ctx.name, derived = derived, body = body})
end

local function save_method(ctx)
    local save = ctx.contract.save
    local success = save.success
    if type(success) == "string" then
        if success ~= "pop" then
            fail("save success is \"pop\" or {pop: true, toast: {key}}")
        end
        success = {pop = true}
    end
    if type(success) ~= "table" or success.pop ~= true or (success.toast and not success.toast.key) then
        fail("save success is \"pop\" or {pop: true, toast: {key}}")
    end
    if type(save.failure) ~= "table" or not save.failure.toast or not save.failure.toast.key then
        fail("save failure is {toast: {key}}")
    end
    local policies = {"UGTableRequestPolicyPop"}
    if success.toast then
        policies[#policies + 1] = "UGTableRequestPolicyToast"
    end
    local success_policy = "(" .. table.concat(policies, " | ") .. ")"
    local failure_policy = "(UGTableRequestPolicyReload | UGTableRequestPolicyToast)"
    local success_text = success.toast and key_expression(success.toast.key) or "nil"
    local failure_text = key_expression(save.failure.toast.key)
    local trimmed = nil
    local guard = {has_guard = false}
    if save.guard then
        local blank = save.guard.blankWhen
        if not blank or ctx.content[blank.text] ~= "text" or ctx.content[blank.flag] ~= "bool" then
            fail("save guard blankWhen names a text field and a bool field")
        end
        if not save.guard.alert or not save.guard.alert.key then
            fail("save guard alert is {key: \"...\"}")
        end
        trimmed = blank.text
        guard = {
            has_guard = true,
            guard_variable = "trimmed" .. cap(trimmed),
            guard_text = trimmed,
            guard_flag = blank.flag,
            guard_alert = key_expression(save.guard.alert.key),
        }
    end
    local values = {}
    for index, arg in ipairs(ctx.save.args) do
        values[index] = arg == trimmed and ("trimmed" .. cap(arg)) or ("content." .. arg)
    end
    values[#values + 1] = render.fragment("method_save_completion", {
        name = ctx.name,
        success_policy = success_policy,
        failure_policy = failure_policy,
        success_text = success_text,
        failure_text = failure_text,
    })
    local model = {name = ctx.name, save_message = ctx.message(ctx.save, values, COMPLETION)}
    for key, value in pairs(guard) do
        model[key] = value
    end
    return render.fragment("method_save", model)
end

local function load_method(ctx)
    local load = ctx.contract.load or {}
    local model = {name = ctx.name, load_name = ctx.load.name, has_failed_toast = false, failed_toast = "nil"}
    if load.failed then
        if not load.failed.toast or not load.failed.toast.key then
            fail("load failed is {toast: {key}}")
        end
        model.has_failed_toast = true
        model.failed_toast = key_expression(load.failed.toast.key)
    end
    return render.fragment("method_load", model)
end

local function result_message(name, args)
    local parts = {}
    for index, arg in ipairs(args) do
        parts[index] = (index == 1 and name or arg) .. ":" .. arg
    end
    return "[weakSelf.bridge " .. (#parts > 0 and table.concat(parts, " ") or name) .. "]"
end

local function open_method(ctx, name, navigate)
    local target = ctx.contract.targets[name]
    local given = {}
    local params = entry(navigate, "params")
    if params then
        if params.kind ~= "object" then
            fail("navigate params is an object of the target's params")
        end
        for _, item in ipairs(params.entries) do
            given[item.key] = item.value
        end
    end
    local keywords = {}
    for index, keyword in ipairs(target.init) do
        local param = target.params[index]
        if not given[param] then
            fail("navigate to '" .. name .. "' needs param " .. param)
        end
        keywords[#keywords + 1] = keyword .. ":" .. expression(given[param], ctx)
    end
    local onResult = entry(navigate, "onResult")
    if not onResult then
        fail("navigate to '" .. name .. "' needs onResult: delegate.<name>")
    end
    local bridge_name, payload = delegate_info(onResult, ctx)
    if payload ~= "result" then
        fail("onResult names a bridge method for a target's result")
    end
    local block_params = {}
    for _, arg in ipairs(target.result.args) do
        local ctype = ctx.content[arg]
        if not ctype then
            fail("result arg " .. arg .. " is not in the contract content")
        end
        block_params[#block_params + 1] = declaration(ctype, arg)
    end
    return render.fragment("method_open", {
        name = ctx.name,
        cap_name = cap(name),
        has_keywords = #keywords > 0,
        target_class = target.class,
        variable = lower(name),
        init_call = #keywords > 0 and table.concat(keywords, " ") or "init",
        result_selector = target.result.selector,
        block_params = table.concat(block_params, ", "),
        result_message = result_message(bridge_name, target.result.args),
    })
end

local function content_fields(ctx)
    local fields = {}
    for _, name in ipairs(sorted_keys(ctx.content)) do
        if not ctx.derived[name] then
            fields[#fields + 1] = name
        end
    end
    return fields
end

local function content_header(ctx)
    local properties = {}
    for _, field in ipairs(content_fields(ctx)) do
        local ctype = ctx.content[field]
        properties[#properties + 1] = {attribute = attribute_of(ctype), declaration = declaration(ctype, field)}
    end
    return render.file("content.h", {name = ctx.name, properties = properties})
end

local function content_source(ctx)
    return render.file("content.m", {name = ctx.name})
end

local function selector(parts)
    local out = {}
    for index, part in ipairs(parts) do
        local separator = index > 1 and " " or ""
        if part.type then
            out[#out + 1] = separator .. part.label .. ":(" .. part.type .. ")" .. part.name
        else
            out[#out + 1] = separator .. part.label
        end
    end
    return table.concat(out)
end

local function message(bridge, values, extra)
    local parts = {}
    for index, arg in ipairs(bridge.args or {}) do
        parts[index] = {label = index == 1 and bridge.name or arg, typed = true}
    end
    if #parts == 0 and extra then
        parts[1] = {label = bridge.name, typed = true}
        extra = nil
    elseif #parts == 0 then
        parts[1] = {label = bridge.name}
    end
    if extra then
        parts[#parts + 1] = {label = extra.label, typed = true}
    end
    local out = {}
    for index, part in ipairs(parts) do
        local separator = index > 1 and " " or ""
        if part.typed then
            out[#out + 1] = separator .. part.label .. ":" .. (values[index] or "")
        else
            out[#out + 1] = separator .. part.label
        end
    end
    return table.concat(out)
end

local function result_parts(ctx, name, args)
    local parts = {}
    for index, arg in ipairs(args) do
        parts[index] = {label = index == 1 and name or arg, type = TYPES[ctx.content[arg]], name = arg}
    end
    if #parts == 0 then
        parts[1] = {label = name}
    end
    return parts
end

local function bridge_members(ctx)
    local members = {"- (" .. ctx.name .. "Content *)content;"}
    for _, bridge in ipairs(ctx.report.bridges) do
        if bridge.kind == "load" then
            members[#members + 1] = "- (void)" .. selector({{label = bridge.name, type = COMPLETION.type, name = COMPLETION.name}}) .. ";"
        elseif bridge.kind == "save" then
            members[#members + 1] = "- (void)" .. selector(ctx.parts(bridge.name, bridge.args, COMPLETION)) .. ";"
        elseif bridge.kind == "derived" then
            members[#members + 1] = "- (" .. TYPES[ctx.content[bridge.field]] .. ")" .. selector(ctx.parts(bridge.name, bridge.args)) .. ";"
        end
    end
    for _, name in ipairs(sorted_keys(ctx.report.delegates)) do
        local delegate = ctx.report.delegates[name]
        local payload = delegate.payload
        if payload == "none" then
            members[#members + 1] = "- (void)" .. name .. ";"
        elseif payload == "string" or payload == "bool" then
            local ptype = payload == "string" and "NSString *" or "BOOL"
            members[#members + 1] = "- (void)" .. selector({{label = name, type = ptype, name = "value"}}) .. ";"
        elseif payload == "result" then
            members[#members + 1] = "- (void)" .. selector(result_parts(ctx, name, delegate.args)) .. ";"
        else
            fail("delegate." .. name .. " takes a " .. payload .. " payload, which the bridge does not carry")
        end
    end
    if ctx.selects then
        members[#members + 1] = "- (void)" .. selector({{label = "selectItem", type = "id<" .. ctx.name .. "Item>", name = "item"}}) .. ";"
    end
    return members
end

local function bridge_file(ctx)
    local item_properties = {}
    for _, field in ipairs(sorted_keys(ctx.report.item)) do
        local ctype = ctx.report.item[field]
        item_properties[#item_properties + 1] = {attribute = attribute_of(ctype), declaration = declaration(ctype, field)}
    end
    return render.file("bridge.h", {
        name = ctx.name,
        has_items = #item_properties > 0,
        item_properties = item_properties,
        item_selected = ctx.item_selected == true,
        members = bridge_members(ctx),
    })
end

local function controller_header(ctx)
    return render.file("controller.h", {name = ctx.name, has_picks = ctx.picks == true})
end

local function pick_method(ctx)
    return render.fragment("method_pick", {name = ctx.name})
end

local function controller_source(ctx)
    local names = sorted_keys(ctx.navigations)
    local classes = {}
    local open_names = {}
    for _, name in ipairs(names) do
        classes[#classes + 1] = ctx.contract.targets[name].class
        open_names[#open_names + 1] = cap(name)
    end
    local methods = {load_method(ctx)}
    if ctx.save then
        methods[#methods + 1] = save_method(ctx)
    end
    methods[#methods + 1] = ctx.build
    for _, name in ipairs(names) do
        methods[#methods + 1] = open_method(ctx, name, ctx.navigations[name].node)
    end
    if ctx.picks then
        methods[#methods + 1] = pick_method(ctx)
    end
    return render.file("controller.m", {
        name = ctx.name,
        has_map = ctx.uses_map == true,
        navigation_classes = classes,
        has_save = ctx.save ~= nil,
        open_names = open_names,
        has_picks = ctx.picks == true,
        table_style = TABLE_STYLES[ctx.table_style],
        methods = methods,
    })
end

function emit_screen(module, report, name, options)
    if #report.errors > 0 then
        fail("the spec has checker errors: " .. table.concat(report.errors, "; "))
    end
    local ctx = {
        name = "UG" .. name,
        root = module.root,
        report = report,
        content = report.content,
        contract = plain(module.contract),
        options = options or {},
        derived = {},
        derived_bridge = {},
        used_derived = {},
        navigations = {},
        scope = "build",
        uses_map = false,
    }
    for _, bridge in ipairs(report.bridges) do
        if bridge.kind == "load" then
            ctx.load = bridge
        elseif bridge.kind == "save" then
            ctx.save = bridge
        elseif bridge.kind == "derived" then
            ctx.derived[bridge.field] = true
            ctx.derived_bridge[bridge.field] = bridge
        end
    end
    if not ctx.load then
        fail("a screen needs load in its contract")
    end
    local style = required(props_of(module.root, SCREEN_PROPS), "tableStyle", "Screen")
    if style.kind ~= "string" or not TABLE_STYLES[style.value] then
        fail("tableStyle is grouped or plain")
    end
    ctx.table_style = style.value
    ctx.parts = function (first, args, extra)
        local parts = {}
        for index, arg in ipairs(args) do
            parts[index] = {label = index == 1 and first or arg, type = TYPES[ctx.content[arg]], name = arg}
        end
        if #parts == 0 and extra then
            return {{label = first, type = extra.type, name = extra.name}}
        end
        if #parts == 0 then
            parts[1] = {label = first}
        end
        if extra then
            parts[#parts + 1] = extra
        end
        return parts
    end
    ctx.message = message
    ctx.build = build_method(ctx)
    local files = {}
    files[ctx.name .. "Content.h"] = content_header(ctx)
    files[ctx.name .. "Content.m"] = content_source(ctx)
    files[ctx.name .. "Bridge.h"] = bridge_file(ctx)
    files[ctx.name .. "Controller.h"] = controller_header(ctx)
    files[ctx.name .. "Controller.m"] = controller_source(ctx)
    return files
end

local copy = import("copy", {rootdir = os.scriptdir()})
local checker = import("spec.checker", {rootdir = path.join(os.scriptdir(), "..")})
local catalog_path = path.join(os.scriptdir(), "..", "schema", "catalog.json")

local function camel(stem)
    local out = {}
    for word in stem:gmatch("[^_]+") do
        out[#out + 1] = cap(word)
    end
    return table.concat(out)
end

local function write_if_changed(file, text)
    if os.isfile(file) and io.readfile(file, {encoding = "binary"}) == text then
        return
    end
    io.writefile(file, text, {encoding = "binary"})
end

local function type_table(mappings)
    local merged = {}
    for key, value in pairs(DEFAULT_TYPES) do
        merged[key] = value
    end
    for key, value in pairs(mappings) do
        if DEFAULT_TYPES[key] == nil then
            fail("typeMappings has no spec type '" .. key .. "'")
        end
        merged[key] = value
    end
    return merged
end

function screen_name(stem, mappings)
    return mappings[stem] or camel(stem)
end

function generate_specs(settings)
    local catalog = checker.load_catalog(catalog_path)
    local options = {fidelity = settings.fidelity}
    local emit = emit_screen
    if settings.generator == "swift" then
        swift_screen.set_swift_types(swift_screen.swift_types(settings.typeMappings))
        emit = swift_screen.emit_swift_screen
    else
        TYPES = type_table(settings.typeMappings)
    end
    os.mkdir(settings.output_dir)
    local specs = settings.specs or os.files(path.join(settings.screens_dir, "*", "*.tsx"))
    table.sort(specs)
    for _, spec in ipairs(specs) do
        local stem = (path.basename(spec):gsub("%.tsx$", ""))
        local module = reader.parse_module(io.readfile(spec), spec)
        local report = checker.check_module(module, catalog, spec)
        local name = screen_name(stem, settings.nameMappings)
        local files = emit(module, report, name, options)
        for file_name, content in pairs(files) do
            write_if_changed(path.join(settings.output_dir, copy.rewrite_name(file_name, settings.prefix)), copy.rewrite_text(content, settings.prefix))
        end
    end
end
