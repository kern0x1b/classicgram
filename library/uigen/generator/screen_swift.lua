local reader = import("spec.reader", {rootdir = path.join(os.scriptdir(), "..")})
local plain = reader.plain
local sorted_keys = reader.sorted_keys
local render = import("template_render", {rootdir = os.scriptdir()})

local DEFAULT_TYPES = {text = "String", bool = "Bool", int = "Int", int64 = "Int64", double = "Double", object = "AnyObject?"}
local INITIALS = {text = "\"\"", bool = "false", int = "0", int64 = "0", double = "0.0", object = "nil"}
local TYPES = DEFAULT_TYPES
local TABLE_STYLES = {grouped = ".grouped", plain = ".plain"}
local FIDELITY_WORDS = {
    separator = {system = true, grouped = true, none = true},
    alignment = {system = true, leading = true},
    link_highlight = {system = true, white = true},
    appear = {keep = true, reload = true},
}
local SCREEN_PROPS = {title = true, fidelity = true, tableStyle = true, rightItem = true, editable = true, editableLeft = true, editableEnabled = true}
local SECTION_PROPS = {footer = true, header = true, when = true, onLoadMore = true, retryWhen = true}
local FLATLIST_PROPS = {data = true, keyExtractor = true}
local ROW_PROPS = {
    TextInput = {value = true, placeholder = true, maxLength = true, multiline = true, onChangeText = true, fill = true, when = true},
    Cell = {title = true, accessory = true, value = true, destructive = true, onPress = true, onValueChange = true, when = true, hiddenWhen = true, align = true, tone = true},
}
local COMPLETION = "completion: @escaping (Error?) -> Void"

local function fail(message)
    raise("screen emitter (swift): " .. message)
end

local function cap(word)
    return word:sub(1, 1):upper() .. word:sub(2)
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
        fail(what .. " takes {key: \"...\"}; a localized text with args is not in the Swift target")
    end
    return key_expression(entries[1].value.value)
end

local function props_of(element, allowed)
    local props = {}
    for _, attribute in ipairs(element.attributes) do
        if not allowed[attribute.name] then
            fail("<" .. element.name .. "> takes no " .. attribute.name .. " in the Swift target yet")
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

local function path_expression(node, ctx)
    local parts = node.parts
    if parts[1] == "item" and #parts == 2 and ctx.item_scope then
        ctx.item_selected = ctx.item_selected or parts[2] == "selected"
        return "item." .. parts[2]
    end
    if parts[1] ~= "dto" or #parts ~= 2 then
        fail(node.text .. " is not in the Swift target yet")
    end
    local field = parts[2]
    if field == "canSave" then
        return "canSave()"
    end
    if field == "isEditing" then
        return "isEditing"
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
        return "\"" .. node.value .. "\""
    elseif node.kind == "number" then
        return string.format("%.10g", node.value)
    elseif node.kind == "bool" then
        return node.value and "true" or "false"
    elseif node.kind == "path" then
        return path_expression(node, ctx)
    end
    fail("this value is not in the Swift target yet")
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
    if payload == "string" then
        return "{ text in weakSelf?.bridge." .. name .. "(text) }"
    elseif payload == "bool" then
        return "{ on in weakSelf?.bridge." .. name .. "(on); weakSelf?.refreshScreen() }"
    elseif payload == "none" then
        return "{ weakSelf?.bridge." .. name .. "(); weakSelf?.refreshScreen() }"
    end
    fail("delegate." .. name .. " takes an " .. payload .. " payload, which the Swift target does not send")
end

local function event_block(node, ctx)
    if node.kind == "object" and entry(node, "pick") then
        ctx.picks = true
        return "{ weakSelf?.pickItem(item) }"
    end
    if node.kind == "object" then
        fail("navigate is not in the Swift target yet")
    end
    return delegate_block(node, ctx)
end

local function action_block(node, ctx)
    local name = node.kind == "path" and node.parts[1] == "actions" and #node.parts == 2 and node.parts[2]
    if name ~= "save" then
        fail("actions." .. tostring(name) .. " is not in the Swift target yet; only actions.save")
    end
    return "{ weakSelf?.save() }"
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
    return string.format("UGTableFidelityMake(.%s, .%s, .%s, .%s, %d, %d, %d)",
        preset.separator, preset.alignment, preset.link_highlight, preset.appear,
        preset.untitled_header, preset.untitled_footer, preset.row_height)
end

local function text_row(ctx, id, props)
    local placeholder = props.placeholder and localized(props.placeholder, "placeholder") or "nil"
    local row = "UGTableRow.textRow(withIdentifier: " .. id .. ", title: nil, text: " .. expression(required(props, "value", "TextInput"), ctx)
        .. ", placeholder: " .. placeholder .. ", numeric: false, secure: false, changed: " .. delegate_block(required(props, "onChangeText", "TextInput"), ctx) .. ")"
    if props.maxLength then
        row = row .. ".limitedToLength(" .. expression(props.maxLength, ctx) .. ")"
    end
    if props.multiline then
        if props.multiline.kind ~= "bool" or props.multiline.value ~= true then
            fail("multiline is true or not given")
        end
        row = row .. ".multiline()"
    end
    if props.fill then
        if props.fill.kind ~= "bool" or props.fill.value ~= true then
            fail("fill is true or not given")
        end
        row = row .. ".fillingRow()"
    end
    return row
end

local SWIFT_TONES = {normal = "normal", primary = "primary", muted = "muted", accent = "accent", info = "info", destructive = "destructive", disabled = "disabled"}

local function cell_row(ctx, id, props)
    local checkmark = props.accessory and props.accessory.kind == "string" and props.accessory.value == "checkmark"
    local titleNode = required(props, "title", "Cell")
    local title = titleNode.kind == "path" and expression(titleNode, ctx) or localized(titleNode, "Cell title")
    if props.accessory and props.accessory.kind == "string" and props.accessory.value == "switch" then
        local value = expression(required(props, "value", "Cell"), ctx)
        local changed = delegate_block(required(props, "onValueChange", "Cell"), ctx)
        return "UGTableRow.switchRow(withIdentifier: " .. id .. ", title: " .. title .. ", on: " .. value .. ", changed: " .. changed .. ")"
    end
    if props.align and not (props.accessory and props.accessory.kind == "string" and props.accessory.value == "link") then
        fail("align is for a link Cell")
    end
    if props.accessory and props.accessory.kind == "string" and props.accessory.value == "link" then
        local tone = ".accent"
        if props.tone then
            if props.tone.kind ~= "string" or not SWIFT_TONES[props.tone.value] then
                fail("tone is normal, primary, muted, accent, info, destructive or disabled")
            end
            tone = "." .. SWIFT_TONES[props.tone.value]
        end
        local row = "UGTableRow.linkRow(withIdentifier: " .. id .. ", title: " .. title .. ", tone: " .. tone .. ", action: " .. delegate_block(required(props, "onPress", "Cell"), ctx) .. ")"
        if props.align then
            if props.align.kind ~= "string" or props.align.value ~= "center" then
                fail("align is center")
            end
            row = row .. ".centred()"
        end
        return row
    end
    if props.destructive and props.destructive.kind == "bool" and props.destructive.value == true then
        return "UGTableRow.destructiveRow(withIdentifier: " .. id .. ", title: " .. title .. ", enabled: true, action: " .. delegate_block(required(props, "onPress", "Cell"), ctx) .. ")"
    end
    if checkmark then
        local checked = expression(required(props, "value", "Cell"), ctx)
        local action = event_block(required(props, "onPress", "Cell"), ctx)
        return "UGTableRow.valueRow(withIdentifier: " .. id .. ", title: " .. title .. ", detail: nil, copyable: false).tapped(with: " .. action .. ").checked(when: " .. checked .. ")"
    end
    fail("this Cell form is not in the Swift target yet")
end

local function row_statement(ctx, section, id, child)
    local allowed = ROW_PROPS[child.name]
    if not allowed then
        fail("<" .. child.name .. "> is not in the Swift target yet")
    end
    local props = props_of(child, allowed)
    local row
    if child.name == "TextInput" then
        row = text_row(ctx, id, props)
    else
        row = cell_row(ctx, id, props)
    end
    local statement = section .. ".addRow(" .. row .. ")"
    local conditions = {}
    if props.when then
        conditions[#conditions + 1] = expression(props.when, ctx)
    end
    if props.hiddenWhen then
        conditions[#conditions + 1] = "!(" .. expression(props.hiddenWhen, ctx) .. ")"
    end
    if #conditions > 0 then
        statement = "if " .. table.concat(conditions, " && ") .. " { " .. statement .. " }"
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
    if key.kind ~= "string" or ctx.report.item[key.value] ~= "text" then
        fail("keyExtractor names a text item field")
    end
    local identifier = "\"" .. section .. "_\\(item." .. key.value .. ")\""
    body[#body + 1] = "for item in content." .. data.parts[2] .. " {"
    ctx.item_scope = true
    body[#body + 1] = "    " .. row_statement(ctx, section, identifier, node.children[1])
    ctx.item_scope = false
    body[#body + 1] = "}"
end

local function section_lines(ctx, node, index, body)
    if node.name ~= "Section" then
        fail("<" .. node.name .. "> is not in the Swift target yet; a Screen holds Section elements")
    end
    local props = props_of(node, SECTION_PROPS)
    local var = "section" .. index
    local header = props.header and localized(props.header, "header") or "nil"
    local footer = props.footer and localized(props.footer, "footer") or "nil"
    body[#body + 1] = "let " .. var .. " = UGTableSection.section(withIdentifier: \"" .. var .. "\", header: " .. header .. ", footer: " .. footer .. ")"
    for rowIndex, child in ipairs(node.children) do
        if child.name == "FlatList" then
            flatlist_lines(ctx, var, child, body)
        else
            body[#body + 1] = row_statement(ctx, var, "\"" .. var .. "_row" .. rowIndex .. "\"", child)
        end
    end
    if props.retryWhen then
        if not props.onLoadMore then
            fail("a section's retryWhen needs onLoadMore, the page it retries")
        end
        if props.retryWhen.kind ~= "path" then
            fail("retryWhen is dto.<bool>")
        end
        body[#body + 1] = "if " .. expression(props.retryWhen, ctx) .. " { " .. var .. ".addRow(UGTableRow.linkRow(withIdentifier: \"" .. var .. "_retry\", title: UGStr_Common_Retry(), tone: .accent, action: " .. delegate_block(props.onLoadMore, ctx) .. ").centred()) }"
    end
    local add = "screen.addSection(" .. var .. ")"
    if props.when then
        add = "if " .. expression(props.when, ctx) .. " { " .. add .. " }"
    end
    body[#body + 1] = add
end

local function right_item_lines(ctx, node, body)
    if node.kind ~= "object" or #node.entries ~= 3 then
        fail("rightItem takes title, onPress and enabled")
    end
    local onPress = entry(node, "onPress") or fail("rightItem needs onPress")
    local action
    if onPress.kind == "path" and onPress.parts[1] == "delegate" then
        action = delegate_block(onPress, ctx)
    else
        action = action_block(onPress, ctx)
    end
    body[#body + 1] = "let rightBarItem = UGTableBarItem.barItem()"
    body[#body + 1] = "rightBarItem.title = " .. localized(entry(node, "title"), "rightItem title")
    body[#body + 1] = "rightBarItem.action = " .. action
    body[#body + 1] = "rightBarItem.enabled = " .. expression(entry(node, "enabled") or fail("rightItem needs enabled"), ctx)
    body[#body + 1] = "rightBarItem.bold = true"
    body[#body + 1] = "screen.rightBarItems = [rightBarItem]"
end

local function build_method(ctx)
    local root = ctx.root
    if root.name ~= "Screen" then
        fail("the root element is a Screen")
    end
    local props = props_of(root, SCREEN_PROPS)
    local title = localized(required(props, "title", "Screen"), "Screen title")
    local fidelity = fidelity_expression(required(props, "fidelity", "Screen"), ctx)
    local body = {}
    body[#body + 1] = "let screen = UGTableScreen.screen(withTitle: " .. title .. ", copiedText: nil, fidelity: " .. fidelity .. ")"
    if props.rightItem then
        right_item_lines(ctx, props.rightItem, body)
    end
    for _, flag in ipairs({"editable", "editableLeft"}) do
        if props[flag] then
            if props[flag].kind ~= "bool" or props[flag].value ~= true then
                fail(flag .. " is true or not given")
            end
            body[#body + 1] = "screen." .. flag .. " = true"
        end
    end
    if props.editableEnabled then
        if not props.editable then
            fail("editableEnabled needs editable, the Edit button it enables")
        end
        body[#body + 1] = "screen.editableDisabled = !(" .. expression(props.editableEnabled, ctx) .. ")"
    end
    body[#body + 1] = "screen.loadFailed = loadFailed"
    body[#body + 1] = "screen.loadFailedText = loadErrorText"
    body[#body + 1] = "screen.loadRetryAction = { [weak self] in self?.loadContent() }"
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
        derived[#derived + 1] = "let " .. field .. " = bridge." .. ctx.call(bridge, values)
    end
    return render.fragment("method_build", {derived = derived, body = body})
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
    local success_policy = success.toast and "[.pop, .toast]" or "[.pop]"
    local failure_policy = "[.reload, .toast]"
    local success_text = success.toast and key_expression(success.toast.key) or "nil"
    local failure_text = key_expression(save.failure.toast.key)
    local model = {success_policy = success_policy, failure_policy = failure_policy, success_text = success_text, failure_text = failure_text, has_guard = false}
    local values = {}
    local trimmed = nil
    if save.guard then
        local blank = save.guard.blankWhen
        if not blank or ctx.content[blank.text] ~= "text" or ctx.content[blank.flag] ~= "bool" then
            fail("save guard blankWhen names a text field and a bool field")
        end
        if not save.guard.alert or not save.guard.alert.key then
            fail("save guard alert is {key: \"...\"}")
        end
        trimmed = blank.text
        model.has_guard = true
        model.guard_variable = "trimmed" .. cap(trimmed)
        model.guard_text = trimmed
        model.guard_flag = blank.flag
        model.guard_alert = key_expression(save.guard.alert.key)
    end
    for index, arg in ipairs(ctx.save.args) do
        values[index] = arg == trimmed and ("trimmed" .. cap(arg)) or ("content." .. arg)
    end
    model.save_call = ctx.call(ctx.save, values)
    return render.fragment("method_save", model)
end

local function load_method(ctx)
    local load = ctx.contract.load or {}
    if load.failed then
        fail("a load has no failure toast: a failed load shows the screen's failure state")
    end
    local model = {load_name = ctx.load.name}
    return render.fragment("method_load", model)
end

local function pick_method(ctx)
    return render.fragment("method_pick", {name = ctx.name})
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

local function swift_type(ctx, ctype)
    if type(ctype) == "table" then
        return "[" .. ctx.name .. "Item]"
    end
    return TYPES[ctype]
end

local function initial_value(ctype)
    if type(ctype) == "table" then
        return "[]"
    end
    return INITIALS[ctype]
end

local function content_file(ctx)
    local properties = {}
    for _, field in ipairs(content_fields(ctx)) do
        local ctype = ctx.content[field]
        properties[#properties + 1] = {field = field, type = swift_type(ctx, ctype), initial = initial_value(ctype)}
    end
    return render.file("content.swift", {name = ctx.name, properties = properties})
end

local function bridge_members(ctx)
    local members = {"func loadWithCompletion(_ completion: @escaping (Error?) -> Void)"}
    for _, bridge in ipairs(ctx.report.bridges) do
        if bridge.kind == "save" then
            members[#members + 1] = "func " .. bridge.name .. ctx.signature(bridge, COMPLETION) .. ""
        elseif bridge.kind == "derived" then
            members[#members + 1] = "func " .. bridge.name .. ctx.signature(bridge) .. " -> " .. TYPES[ctx.content[bridge.field]]
        end
    end
    for _, name in ipairs(sorted_keys(ctx.report.delegates)) do
        local payload = ctx.report.delegates[name].payload
        if payload == "none" then
            members[#members + 1] = "func " .. name .. "()"
        elseif payload == "string" then
            members[#members + 1] = "func " .. name .. "(_ value: String)"
        elseif payload == "bool" then
            members[#members + 1] = "func " .. name .. "(_ value: Bool)"
        else
            fail("delegate." .. name .. " takes a " .. payload .. " payload, which the Swift bridge does not carry")
        end
    end
    return members
end

local function bridge_file(ctx)
    local item_properties = {}
    for _, field in ipairs(sorted_keys(ctx.report.item)) do
        item_properties[#item_properties + 1] = {field = field, type = TYPES[ctx.report.item[field]]}
    end
    return render.file("bridge.swift", {
        name = ctx.name,
        has_items = #item_properties > 0,
        item_properties = item_properties,
        item_selected = ctx.item_selected == true,
        members = bridge_members(ctx),
    })
end

local function controller_file(ctx, methods)
    return render.file("controller.swift", {
        name = ctx.name,
        has_picks = ctx.picks == true,
        table_style = TABLE_STYLES[ctx.table_style],
        methods = methods,
    })
end

function emit_swift_screen(module, report, name, options)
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
        scope = "build",
    }
    if ctx.contract.list or ctx.contract.lists then
        fail("the Swift emitter does not generate the list bridge yet")
    end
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
    ctx.call = function (bridge, values)
        local parts = {}
        for index, arg in ipairs(bridge.args or {}) do
            parts[index] = (index == 1 and "" or (arg .. ": ")) .. (values[index] or "")
        end
        local call = bridge.name .. "(" .. table.concat(parts, ", ") .. ")"
        return call
    end
    ctx.signature = function (bridge, extra)
        local parts = {}
        for index, arg in ipairs(bridge.args or {}) do
            parts[index] = (index == 1 and "_ " or "") .. arg .. ": " .. TYPES[ctx.content[arg]]
        end
        if extra then
            parts[#parts + 1] = extra
        end
        return "(" .. table.concat(parts, ", ") .. ")"
    end
    ctx.build = build_method(ctx)
    local methods = {load_method(ctx)}
    if ctx.save then
        methods[#methods + 1] = save_method(ctx)
    end
    methods[#methods + 1] = ctx.build
    if ctx.picks then
        methods[#methods + 1] = pick_method(ctx)
    end
    local files = {}
    files[ctx.name .. "Content.swift"] = content_file(ctx)
    files[ctx.name .. "Bridge.swift"] = bridge_file(ctx)
    files[ctx.name .. "Controller.swift"] = controller_file(ctx, methods)
    return files
end

function swift_types(mappings)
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

function set_swift_types(types)
    TYPES = types
end
