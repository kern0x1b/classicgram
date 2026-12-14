local reader = import("spec.reader", {rootdir = path.join(os.scriptdir(), "..")})
local plain = reader.plain
local sorted_keys = reader.sorted_keys
local render = import("template_render", {rootdir = os.scriptdir()})
local swift_screen = import("screen_swift", {rootdir = os.scriptdir()})
local registry = import("spec.registry", {rootdir = path.join(os.scriptdir(), "..")})
render.configure(path.join(os.scriptdir(), "..", "templates", "objc", "screen"), nil)

local DEFAULT_TYPES = {text = "NSString *", bool = "BOOL", int = "NSInteger", int64 = "long long", double = "double", object = "id", texts = "NSArray *"}
local TYPES = DEFAULT_TYPES
local TABLE_STYLES = {grouped = "UGTableStyleGrouped", plain = "UGTableStylePlain"}
local FIDELITY_WORDS = {
    separator = {system = true, grouped = true, none = true},
    alignment = {system = true, leading = true},
    link_highlight = {system = true, white = true},
    appear = {keep = true, reload = true},
}
local SCREEN_PROPS = {copied = true, title = true, fidelity = true, tableStyle = true, plainWhen = true, emptyState = true, leftItem = true, leftItems = true, rightItem = true, rightItems = true, revealsChecked = true, indexTitles = true, onRefresh = true, tableHeader = true, tableFooter = true, bottomButton = true, editable = true, editableLeft = true, editableEnabled = true, closesWithDone = true, footerHeight = true, background = true, rebuildsOnWidthChange = true, onEditingEnd = true, busy = true}
local SECTION_PROPS = {id = true, headerSlot = true, header = true, footer = true, status = true, when = true, untitledHeader = true, untitledFooter = true,
    hasMore = true, onLoadMore = true, retryWhen = true, removeTitle = true, onRemove = true, onReorder = true, richFooter = true, onFooterLink = true, footerPositive = true, footerNegative = true, editingHeaderGap = true}
local function mark(ctx, flag)
    ctx[flag] = true
    ctx.listed = ctx.listed or {}
    ctx.listed[flag] = ctx.listed[flag] or {}
    ctx.listed[flag][ctx.current_list or ""] = true
end

local function listed(ctx, flag, name)
    return ctx[flag] and ctx.listed[flag][name] == true
end

local STATUS_FOOTERS = {loading = "loadingFooter", failed = "loadFailedFooter", empty = "emptyFooter"}
local STATUS_FLAGS = {loadingWhen = true, failedWhen = true}
local SEARCH_PROPS = {placeholder = true, onChangeText = true, onSubmit = true, status = true, when = true}
local BOTTOM_BUTTON_PROPS = {title = true, onPress = true, enabled = true, visible = true, destructive = true, positive = true}
local SEGMENTED_PROPS = {items = true, selected = true, onChange = true, placement = true, style = true, touch = true, background = true, inset = true, shownAbove = true, divided = true, edge = true}
local SEGMENTED_BACKGROUNDS = {plate = "UGSegmentedBarBackgroundPlate", list = "UGSegmentedBarBackgroundList", scope = "UGSegmentedBarBackgroundScope"}
local SEGMENTED_STYLES = {buttonGroup = "UGSegmentedStyleButtonGroup", scopePlates = "UGSegmentedStyleScopePlates", pillTabs = "UGSegmentedStylePillTabs"}
local TITLE_STYLES = {default = "Default", system = "System", bold17 = "Bold17", regular15 = "Regular15", regular12 = "Regular12", regular16 = "Regular16", regular24 = "Regular24", bold14 = "Bold14", bold15 = "Bold15", regular28 = "Regular28"}
local ROW_TONES = {normal = "Normal", primary = "Primary", muted = "Muted", accent = "Accent", info = "Info", destructive = "Destructive", disabled = "Disabled"}
local MAX_DETAIL_LINES = 3
local MAX_TITLE_LINES = 3
local BAR_PROPS = {title = true, onPress = true, enabled = true, busy = true, visible = true, bold = true}
local SLOT_BAR_PROPS = {height = true}
local CHIPS_PROPS = {items = true, selected = true, onChange = true, when = true}
local BUTTON_PROPS = {title = true, selected = true, onPress = true, sheet = true, when = true}
local PHOTO_VIEWER_PROPS = {photos = true, index = true, onPageChange = true, onLongPress = true, onPhotoRequest = true, when = true}
local SHEET_COMPLETION = {label = "completion", type = "void (^)(NSArray *titles)", name = "completion"}
local FLATLIST_PROPS = {data = true, keyExtractor = true}
local SECTIONLIST_PROPS = {data = true, keyExtractor = true, sectionExtractor = true, headerSlot = true, hasMore = true, onLoadMore = true}
local KEY_FORMATS = {text = "%@", int = "%lld", int64 = "%lld"}
local ROW_PROPS = {
    TextInput = {id = true, value = true, placeholder = true, maxLength = true, onChangeText = true, fill = true, returns = true, when = true, secure = true, numeric = true, email = true, exact = true, disabled = true, focus = true, onSubmit = true, sanitize = true, prefix = true, debounce = true, onDebounce = true, removeTitle = true, removable = true, onRemove = true, marked = true, onMark = true, title = true, titleColumn = true, prefill = true, onFocus = true, onBlur = true, onPress = true, tone = true, removeControl = true, multiline = true, capitalization = true, textStyle = true},
    Cell = {current = true, options = true, onChoose = true, id = true, image = true, title = true, subtitle = true, accessory = true, value = true, detail = true, userId = true, chatId = true, titleStyle = true, detailStyle = true, detailLines = true, titleLines = true, disclosed = true, enabled = true, busy = true, onValueChange = true, destructive = true, onPress = true, onAccessoryPress = true, onLongPress = true, tone = true, detailTone = true, trailing = true, removeTitle = true, removable = true, onRemove = true, when = true, badge = true, onDismiss = true, copy = true, sheetTitle = true},
    TextInput = {id = true, value = true, placeholder = true, maxLength = true, multiline = true, onChangeText = true, fill = true, returns = true, when = true, secure = true, numeric = true, email = true, exact = true, disabled = true, focus = true, onSubmit = true, sanitize = true, prefix = true, debounce = true, onDebounce = true, removeTitle = true, removable = true, onRemove = true, marked = true, onMark = true, title = true, titleColumn = true, prefill = true, onFocus = true, onPress = true, tone = true, removeControl = true},
    Cell = {align = true, current = true, options = true, onChoose = true, id = true, image = true, title = true, subtitle = true, accessory = true, value = true, detail = true, titleStyle = true, detailStyle = true, detailLines = true, titleLines = true, disclosed = true, enabled = true, busy = true, hiddenWhen = true, onValueChange = true, destructive = true, onPress = true, onAccessoryPress = true, onLongPress = true, tone = true, detailTone = true, trailing = true, removeTitle = true, removable = true, onRemove = true, when = true, badge = true, onDismiss = true, copy = true, sheetTitle = true},
    Map = {id = true, height = true, latitude = true, longitude = true, onPress = true, when = true},
    Component = {id = true, data = true, height = true, enabled = true, onPress = true, onLongPress = true, onDisplay = true, onEndDisplay = true, onChange = true, removeTitle = true, removable = true, onRemove = true, when = true},
}
local COMPLETION = {label = "completion", type = "void (^)(NSError *error)", name = "completion"}
local REQUEST_COMPLETION = {label = "completion", type = "void (^)(BOOL success)", name = "completion"}
local REQUEST_RESULT_COMPLETION = {label = "completion", type = "void (^)(BOOL success, NSString *message)", name = "completion"}
local REQUEST_POLICIES = {reload = "UGTableRequestPolicyReload", pop = "UGTableRequestPolicyPop", alert = "UGTableRequestPolicyAlert"}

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
    if ctype == "text" or ctype == "texts" or type(ctype) == "table" then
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

local function key_expression(key, values)
    return "UGStr_" .. (key:gsub("%.", "_")) .. "(" .. table.concat(values or {}, ", ") .. ")"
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
    if field == "isEditing" then
        return "self.isEditing"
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

local TEXT_FORMAT_FUNCTIONS = {date = "UGTableFormatDate", relative = "UGTableFormatRelative"}

local function argument_expression(node, ctx, what)
    local format = node.kind == "object" and entry(node, "format")
    local source = node.kind == "object" and entry(node, "source")
    local word = format and format.kind == "string" and format.value
    if not word or (word ~= "text" and word ~= "count" and not TEXT_FORMAT_FUNCTIONS[word]) or not source or source.kind ~= "path" then
        fail(what .. " argument takes {format: \"text\", \"count\", \"date\" or \"relative\", source: dto.<field>}")
    end
    local value = expression(source, ctx)
    if word == "count" then
        return "(long)" .. value
    elseif TEXT_FORMAT_FUNCTIONS[word] then
        ctx.uses_format = true
        local missing = entry(node, "missing")
        local key = missing and missing.kind == "object" and entry(missing, "key")
        if not key or key.kind ~= "string" then
            fail(what .. " " .. word .. " argument needs missing: {key: \"...\"}")
        end
        return TEXT_FORMAT_FUNCTIONS[word] .. "((long long)" .. value .. ", " .. "UGStr_" .. (key.value:gsub("%.", "_")) .. "())"
    end
    return value
end

local function localized(node, what, ctx)
    local entries = node and node.kind == "object" and node.entries
    local key = entries and entry(node, "key")
    local args = entries and entry(node, "args")
    local expected = args and 2 or 1
    if not key or key.kind ~= "string" or #entries ~= expected then
        fail(what .. " takes {key: \"...\"}, with args when the text takes them")
    end
    if not args then
        return key_expression(key.value)
    end
    if args.kind ~= "array" then
        fail(what .. " args takes a list of {format: \"text\", source: dto.<field>}")
    end
    local values = {}
    for index, item in ipairs(args.items) do
        values[index] = argument_expression(item, ctx, what)
    end
    return key_expression(key.value, values)
end

local function text_value(node, ctx, what)
    if node.kind == "path" then
        return expression(node, ctx)
    end
    return localized(node, what, ctx)
end

local PAYLOAD_PARTS = {
    string = {{type = "NSString *", name = "value"}},
    bool = {{type = "BOOL", name = "value"}},
    number = {{type = "NSInteger", name = "value"}},
    image = {{type = "UIImage *", name = "image"}},
    link = {{type = "NSDictionary *", name = "value"}},
    interval = {{type = "NSTimeInterval", name = "value"}},
    url = {{type = "NSURL *", name = "url"}},
    point = {{type = "NSInteger", name = "index"}, {label = "point", type = "CGPoint", name = "point"}},
    move = {{type = "NSInteger", name = "from"}, {label = "to", type = "NSInteger", name = "to"}},
}

local function payload_parts(name, payload)
    if payload == "none" then
        return {}
    end
    local shape = PAYLOAD_PARTS[payload]
    if not shape then
        return nil
    end
    local parts = {}
    for index, part in ipairs(shape) do
        parts[index] = {label = index == 1 and name or part.label, type = part.type, name = part.name}
    end
    return parts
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
    elseif payload == "number" then
        return "^(NSInteger value) { " .. call .. ":value]; }"
    elseif payload == "image" then
        return "^(UIImage *image) { " .. call .. ":image]; [weakSelf refreshScreen]; }"
    elseif payload == "point" then
        return "^(NSInteger value, CGPoint point) { " .. call .. ":value point:point]; }"
    elseif payload == "move" then
        return "^(NSInteger from, NSInteger to) { " .. call .. ":from to:to]; }"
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

local function request_of(node)
    local request = #node.entries == 1 and entry(node, "request")
    if not request or request.kind ~= "object" then
        fail("expects {request: {call, onSuccess, onFailure, alert, resultTitle, confirm, prompt}}, and nothing else")
    end
    return request
end

local function policy_list(node)
    if not node then
        return "UGTableRequestPolicyNone"
    end
    local names = {}
    for index, item in ipairs(node.items) do
        names[index] = REQUEST_POLICIES[item.value]
    end
    if #names == 0 then
        return "UGTableRequestPolicyNone"
    end
    local joined = table.concat(names, " | ")
    return #names > 1 and "(" .. joined .. ")" or joined
end

local function text_field(node, key, ctx, what)
    local value = entry(node, key)
    return value and text_value(value, ctx, what) or "nil"
end

local function request_completion(request, ctx)
    local result_title = entry(request, "resultTitle")
    if result_title then
        return "^(BOOL success, NSString *message) { [weakSelf.screen presentResultWithTitle:" .. text_value(result_title, ctx, "request resultTitle") .. " message:message]; [weakSelf.screen finishRequestWithSuccess:success successPolicy:" .. policy_list(entry(request, "onSuccess"))
            .. " failurePolicy:" .. policy_list(entry(request, "onFailure"))
            .. " errorText:" .. text_field(request, "alert", ctx, "request alert") .. "]; }"
    end
    return "^(BOOL success) { [weakSelf.screen finishRequestWithSuccess:success successPolicy:" .. policy_list(entry(request, "onSuccess"))
        .. " failurePolicy:" .. policy_list(entry(request, "onFailure"))
        .. " errorText:" .. text_field(request, "alert", ctx, "request alert") .. "]; }"
end

local function request_block(request, ctx)
    local name, payload = delegate_info(entry(request, "call"), ctx)
    local completion = request_completion(request, ctx)
    if payload == "bool" then
        return "^(BOOL on) { [weakSelf.bridge " .. name .. ":on completion:" .. completion .. "]; }"
    end
    if payload == "string" then
        local prompt = entry(request, "prompt")
        if not prompt then
            fail("delegate." .. name .. " takes the text of a prompt")
        end
        local keyboard = entry(prompt, "keyboard")
        return "^{ [weakSelf.screen promptWithTitle:" .. text_field(prompt, "title", ctx, "prompt title")
            .. " message:" .. text_field(prompt, "message", ctx, "prompt message")
            .. " placeholder:" .. text_field(prompt, "placeholder", ctx, "prompt placeholder")
            .. " keyboard:UGTableKeyboard" .. (keyboard and cap(keyboard.value) or "Text")
            .. " initial:" .. text_field(prompt, "initial", ctx, "prompt initial")
            .. " button:" .. text_field(prompt, "button", ctx, "prompt button")
            .. " perform:^(NSString *value) { [weakSelf.bridge " .. name .. ":value completion:" .. completion .. "]; }]; }"
    end
    local call = "[weakSelf.bridge " .. name .. "WithCompletion:" .. completion .. "]"
    local confirm = entry(request, "confirm")
    if not confirm then
        return "^{ " .. call .. "; }"
    end
    return "^{ [weakSelf.screen confirmWithTitle:" .. text_field(confirm, "title", ctx, "confirm title")
        .. " message:" .. text_field(confirm, "message", ctx, "confirm message")
        .. " button:" .. text_field(confirm, "button", ctx, "confirm button")
        .. " perform:^{ " .. call .. "; }]; }"
end

local function event_block(node, ctx)
    if node.kind == "object" and entry(node, "request") then
        return request_block(request_of(node), ctx)
    end
    if node.kind == "object" and entry(node, "select") then
        mark(ctx, "selects")
        return "^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }"
    end
    if node.kind == "object" and entry(node, "dismiss") then
        if not ctx.item_scope then
            fail("dismiss is {dismiss: true}, in a list row")
        end
        mark(ctx, "dismissals")
        return "^{ [weakSelf.bridge dismissItem:item]; }"
    end
    if node.kind == "object" and entry(node, "pick") then
        ctx.picks = true
        return "^{ [weakSelf pickItem:item]; }"
    end
    return node.kind == "object" and navigate_block(node, ctx) or delegate_block(node, ctx)
end

local function switch_block(node, ctx)
    if node.kind == "object" and entry(node, "request") then
        return request_block(request_of(node), ctx)
    end
    if node.kind == "object" and entry(node, "toggle") then
        mark(ctx, "toggles")
        return "^(BOOL on) { [weakSelf.bridge toggleItem:item on:on]; }"
    end
    if node.kind ~= "object" or not entry(node, "off") then
        if node.kind == "path" then
            local name, payload = delegate_info(node, ctx)
            if payload == "bool" then
                return "^(BOOL on) { [weakSelf.bridge " .. name .. ":on]; }"
            end
        end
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

local function reject_props(props, names, form)
    for _, name in ipairs(names) do
        if props[name] then
            fail(form .. " takes no " .. name)
        end
    end
end

local function bool_expression(node, ctx, what)
    if node.kind == "bool" then
        return node.value and "YES" or "NO"
    end
    if node.kind == "path" and node.parts[1] == "dto" and #node.parts == 2 and (ctx.content[node.parts[2]] == "bool" or node.parts[2] == "canSave" or node.parts[2] == "isEditing") then
        return expression(node, ctx)
    end
    if node.kind == "path" and node.parts[1] == "item" and #node.parts == 2 and ctx.item_scope and (ctx.report.item[node.parts[2]] == "bool" or node.parts[2] == "selected") then
        return expression(node, ctx)
    end
    fail(what .. " is true, false or a bool field of the contract, dto.<field> or, in a list row, item.<field>")
end

local removable_row

local function text_row(ctx, id, props)
    local title = props.title and text_value(props.title, ctx, "TextInput title") or "nil"
    local row = "[UGTableRow textRowWithIdentifier:" .. id .. " title:" .. title .. " text:" .. expression(required(props, "value", "TextInput"), ctx)
    local placeholder = props.placeholder and text_value(props.placeholder, ctx, "placeholder") or "nil"
    local numeric = props.numeric and bool_expression(props.numeric, ctx, "numeric") or "NO"
    local secure = props.secure and bool_expression(props.secure, ctx, "secure") or "NO"
    local changed = required(props, "onChangeText", "TextInput")
    if changed.kind == "object" then
        if not entry(changed, "change") or not ctx.item_scope then
            fail("onChangeText is a delegate, or {change: true} in a list row")
        end
        mark(ctx, "text_changes")
        changed = "^(NSString *text) { [weakSelf.bridge changeItem:item text:text]; }"
    else
        changed = delegate_block(changed, ctx)
    end
    row = row .. " placeholder:" .. placeholder .. " numeric:" .. numeric .. " secure:" .. secure .. " changed:" .. changed .. "]"
    if props.maxLength then
        row = chain(row, "limitedToLength:" .. expression(props.maxLength, ctx))
    end
    if props.multiline then
        if props.multiline.kind ~= "bool" or props.multiline.value ~= true then
            fail("multiline is true or not given")
        end
        row = chain(row, "multiline")
    end
    if props.email then
        row = chain(row, "emailKeyboardWhen:" .. bool_expression(props.email, ctx, "email"))
    end
    if props.disabled then
        row = chain(row, "disabledWhen:" .. bool_expression(props.disabled, ctx, "disabled"))
    end
    if props.multiline then
        row = chain(row, "multilineWhen:" .. bool_expression(props.multiline, ctx, "multiline"))
    end
    if props.exact then
        if props.exact.kind ~= "bool" or props.exact.value ~= true then
            fail("exact is true or not given")
        end
        row = chain(row, "withoutCorrection")
    end
    if props.fill then
        if props.fill.kind ~= "bool" or props.fill.value ~= true then
            fail("fill is true or not given")
        end
        row = chain(row, "fillingRow")
    end
    if props.focus then
        if props.focus.kind == "bool" and props.focus.value == true then
            row = chain(row, "focusingOnShow")
        else
            row = chain(row, "focusingOnShowWhen:" .. bool_expression(props.focus, ctx, "focus"))
        end
    end
    if props.onSubmit then
        row = chain(row, "submittingWith:" .. event_block(props.onSubmit, ctx))
    end
    if props.onBlur then
        row = chain(row, "blurredWith:" .. event_block(props.onBlur, ctx))
    end
    if props.sanitize then
        local words = {username = "Username", phone = "Phone"}
        local word = props.sanitize.kind == "string" and words[props.sanitize.value]
        if not word then
            fail("sanitize is username or phone")
        end
        row = chain(row, "sanitizedWith:UGTableTextSanitizer" .. word)
    end
    if props.prefix then
        row = chain(row, "prefixedWith:" .. text_value(props.prefix, ctx, "prefix"))
    end
    if props.debounce or props.onDebounce then
        if not (props.debounce and props.onDebounce) then
            fail("debounce and onDebounce go together")
        end
        if props.debounce.kind ~= "number" or props.debounce.value <= 0 then
            fail("debounce is the delay in seconds, a number above zero")
        end
        row = chain(row, "debouncedWithDelay:" .. string.format("%.10g", props.debounce.value) .. " action:" .. delegate_block(props.onDebounce, ctx))
    end
    if props.returns then
        if props.returns.kind ~= "string" or (props.returns.value ~= "next" and props.returns.value ~= "done") then
            fail("returns is next or done")
        end
        if props.returns.value == "next" then
            row = chain(row, "returningToNext")
        end
    end
    if props.textStyle then
        local word = props.textStyle.kind == "string" and TITLE_STYLES[props.textStyle.value]
        if not word then
            fail("textStyle is default, system, bold17, bold15, regular15, regular12, regular16, regular24, bold14 or regular28")
        end
        row = chain(row, "styledTextWith:UGTableTextStyle" .. word)
    end
    if props.capitalization then
        local capitalizations = { none = "None", words = "Words", sentences = "Sentences", all = "AllCharacters" }
        if props.capitalization.kind ~= "string" or not capitalizations[props.capitalization.value] then
            fail("capitalization is none, words, sentences or all")
        end
        row = chain(row, "capitalizedAs:UGTableTextCapitalization" .. capitalizations[props.capitalization.value])
    end
    if props.titleColumn then
        if props.titleColumn.kind ~= "bool" or props.titleColumn.value ~= true or not props.title then
            fail("titleColumn is true, with a title")
        end
        row = chain(row, "withTitleColumn")
    end
    if props.prefill then
        if props.prefill.kind ~= "string" or not props.prefill.value:match("^[%+%d]+$") then
            fail("prefill is a short literal of a plus sign and digits")
        end
        row = chain(row, "prefilledWith:@\"" .. props.prefill.value .. "\"")
    end
    if props.tone then
        local word = props.tone.kind == "string" and ROW_TONES[props.tone.value]
        if not word then
            fail("tone is normal, primary, muted, accent, info, destructive or disabled")
        end
        row = chain(row, "withTitleTone:UGTableRowTone" .. word)
    end
    if props.onFocus then
        local event = props.onFocus
        if event.kind ~= "object" or not entry(event, "focus") or not ctx.item_scope then
            fail("onFocus is {focus: true}, in a list row")
        end
        mark(ctx, "focuses")
        row = chain(row, "focusedWith:^{ [weakSelf.bridge focusItem:item]; }")
    end
    if props.onPress then
        row = chain(row, "tappedWith:" .. event_block(props.onPress, ctx))
    end
    if props.removeControl then
        if props.removeControl.kind ~= "bool" or props.removeControl.value ~= true or not props.onRemove then
            fail("removeControl is true, with a removal")
        end
        row = chain(row, "withRemoveControl")
    end
    if props.marked or props.onMark then
        if not (props.marked and props.onMark and ctx.item_scope) then
            fail("marked and onMark go together, in a list row")
        end
        local event = props.onMark
        if event.kind ~= "object" or not entry(event, "mark") then
            fail("onMark is {mark: true}")
        end
        mark(ctx, "marks")
        row = chain(row, "markedWhen:" .. bool_expression(props.marked, ctx, "marked") .. " tappedWith:^{ [weakSelf.bridge markItem:item]; }")
    end
    return removable_row(ctx, row, props)
end

local function number_expression(node, what, ctx)
    if node.kind == "path" and ctx then
        return "(CGFloat)" .. expression(node, ctx)
    end
    if node.kind ~= "number" then
        fail(what .. " is a number" .. (ctx and " or a number binding" or ""))
    end
    return expression(node)
end

local function title_style_word(node, name)
    local word = node.kind == "string" and TITLE_STYLES[node.value]
    if not word then
        fail(name .. " is default, system, bold17, bold15, regular15, regular12, regular16, regular24, bold14 or regular28")
    end
    return word
end

local function styled_row(row, props, ctx)
    if not (props.titleStyle or props.detailStyle or props.detailLines or props.disclosed) then
        return row
    end
    local title = props.titleStyle and title_style_word(props.titleStyle, "titleStyle") or "Default"
    local detail = props.detailStyle and title_style_word(props.detailStyle, "detailStyle") or "Default"
    local lines = 1
    if props.detailLines then
        if props.detailLines.kind ~= "number" then
            fail("detailLines is a whole number from 1 to " .. MAX_DETAIL_LINES)
        end
        lines = props.detailLines.value
        if lines ~= math.floor(lines) or lines < 1 or lines > MAX_DETAIL_LINES then
            fail("detailLines is a whole number from 1 to " .. MAX_DETAIL_LINES)
        end
    end
    local disclosed = "NO"
    if props.disclosed then
        disclosed = bool_expression(props.disclosed, ctx, "disclosed")
    end
    return chain(row, string.format("styledWithTitleStyle:UGTableTextStyle%s detailStyle:UGTableTextStyle%s detailLines:%d disclosed:%s",
        title, detail, lines, disclosed))
end

local function wrapped_row(row, props)
    if not props.titleLines then
        return row
    end
    local lines = props.titleLines.kind == "number" and props.titleLines.value
    if not lines or lines ~= math.floor(lines) or lines < 0 or lines > MAX_TITLE_LINES then
        fail("titleLines is a whole number from 0, no limit, to " .. MAX_TITLE_LINES)
    end
    return chain(row, "wrappingTitleToLines:" .. lines)
end

local function with_source_props(ctx, allowed)
    local result = {}
    for name in pairs(allowed) do
        result[name] = true
    end
    for _, plugin in pairs(ctx.options.plugins or {}) do
        if plugin.role == "rowImage" then
            for name in pairs(plugin.props) do
                result[name] = true
            end
        end
    end
    return result
end

local function image_source_for(ctx, props)
    local found = nil
    for _, plugin in pairs(ctx.options.plugins or {}) do
        if plugin.role == "rowImage" and props[plugin.when] then
            if found then
                fail("a Cell takes exactly one of " .. found.when .. " and " .. plugin.when)
            end
            found = plugin
        end
    end
    return found
end

local function image_source_expression(plugin, props, ctx)
    local labels = {}
    for label in plugin.factory:gmatch("([%a_][%w_]*):") do
        labels[#labels + 1] = label
    end
    local call = "[" .. plugin.class
    for index, name in ipairs(plugin.args) do
        local node = required(props, name, plugin.kind)
        local value = node.kind == "path" and expression(node, ctx) or number_expression(node, plugin.kind .. " " .. name)
        call = call .. " " .. labels[index] .. ":" .. value
    end
    ctx.component_classes = ctx.component_classes or {}
    ctx.component_classes[plugin.class] = true
    return call .. "]"
end

local function base_cell_row(ctx, id, props)
    local accessory = props.accessory and props.accessory.value
    local avatar = accessory == "avatar"
    local checkmark = accessory == "checkmark"
    local link = accessory == "link"
    if props.align and not link then
        fail("align is for a link Cell")
    end
    local disclosure = accessory == "disclosure"
    local switch = accessory == "switch"
    local choice = accessory == "choice"
    local plain = accessory == nil or accessory == "none"
    local source = image_source_for(ctx, props)
    if source and not avatar then
        fail("a row image is for an avatar Cell")
    end
    if props.subtitle and not avatar and not (plain or disclosure or checkmark) then
        fail("a subtitle Cell is plain, an accessory disclosure or a checkmark")
    end
    if props.disclosed and not avatar then
        fail("disclosed is for an avatar Cell")
    end
    if props.detail and not (checkmark or disclosure or plain or switch or link or choice) then
        fail("detail is for a value, disclosure, checkmark, switch, link or choice Cell")
    end
    if props.sheetTitle and not choice then
        fail("sheetTitle is the title of a choice Cell's sheet")
    end
    if props.value and not (switch or checkmark or avatar) then
        fail("value is the state of a switch, checkmark or avatar Cell")
    end
    if (props.detailStyle or props.detailLines) and not (disclosure or avatar or plain or switch or checkmark) then
        fail("detailStyle and detailLines are for a disclosure, avatar, value, switch or checkmark Cell")
    end
    if props.enabled and (checkmark or avatar) then
        fail("enabled is for an action, destructive, value, disclosure, switch or link Cell")
    end
    local title = text_value(required(props, "title", "Cell"), ctx, "Cell title")
    if props.image then
        if not plain and not checkmark then
            fail("image is for a plain or checkmark Cell with a title and a subtitle")
        end
        reject_props(props, {"detail", "busy", "enabled"}, "an image Cell")
        local subtitle = props.subtitle and text_value(props.subtitle, ctx, "Cell subtitle") or "nil"
        local action = props.onPress and event_block(props.onPress, ctx) or "nil"
        if props.image.kind ~= "path" or props.image.parts[1] ~= "item" then
            fail("image is an object field of the item, item.<field>, that holds a UIImage")
        end
        local image_row = styled_row("[UGTableRow imageRowWithIdentifier:" .. id .. " title:" .. title .. " subtitle:" .. subtitle .. " image:" .. expression(props.image, ctx) .. " action:" .. action .. "]",
            {titleStyle = props.titleStyle, detailStyle = props.detailStyle, detailLines = props.detailLines}, ctx)
        if checkmark then
            return chain(image_row, "checkedWhen:" .. expression(required(props, "value", "Cell"), ctx))
        end
        return image_row
    end
    if choice then
        reject_props(props, {"busy", "titleStyle", "detailStyle", "detailLines", "subtitle", "image", "value", "onPress"}, "a choice Cell")
        local options = required(props, "options", "Cell")
        if options.kind ~= "array" or #options.items == 0 then
            fail("options is a list of {title: {key: \"...\"}, value: <whole number>}")
        end
        local rendered = {}
        for _, option in ipairs(options.items) do
            local label = option.kind == "object" and entry(option, "title")
            local number = option.kind == "object" and entry(option, "value")
            if not label or not number or number.kind ~= "number" or number.value ~= math.floor(number.value) then
                fail("an option is {title: {key: \"...\"}, value: <whole number>}")
            end
            rendered[#rendered + 1] = "[UGTableOption optionWithTitle:" .. text_value(label, ctx, "option title") .. " value:" .. string.format("%d", number.value) .. "]"
        end
        local current = required(props, "current", "Cell")
        if current.kind ~= "path" then
            fail("current is an int field, dto.<field> or item.<field>")
        end
        ctx.uses_option = true
        local choice_row = "[UGTableRow choiceRowWithIdentifier:" .. id .. " title:" .. title .. " current:(NSInteger)" .. expression(current, ctx) .. " options:@[ " .. table.concat(rendered, ", ") .. " ] choose:" .. delegate_block(required(props, "onChoose", "Cell"), ctx) .. "]"
        if props.detail then
            choice_row = chain(choice_row, "withDetail:" .. expression(props.detail, ctx))
        end
        if props.sheetTitle then
            choice_row = chain(choice_row, "withChoiceTitle:" .. text_value(props.sheetTitle, ctx, "Cell sheetTitle"))
        end
        if props.enabled then
            choice_row = chain(choice_row, "enabledWhen:" .. bool_expression(props.enabled, ctx, "enabled"))
        end
        return choice_row
    end
    if switch then
        reject_props(props, {"busy"}, "a switch Cell")
        local value = required(props, "value", "Cell")
        local changed = switch_block(required(props, "onValueChange", "Cell"), ctx)
        local row = styled_row("[UGTableRow switchRowWithIdentifier:" .. id .. " title:" .. title .. " on:" .. expression(value, ctx) .. " changed:" .. changed .. "]",
            {titleStyle = props.titleStyle, detailStyle = props.detailStyle, detailLines = props.detailLines}, ctx)
        if props.detail then
            row = chain(row, "withDetail:" .. expression(props.detail, ctx))
        end
        if props.onPress then
            row = chain(row, "tappedWith:" .. event_block(props.onPress, ctx))
        end
        if props.enabled then
            row = chain(row, "enabledWhen:" .. bool_expression(props.enabled, ctx, "enabled"))
        end
        return row
    end
    if link then
        reject_props(props, {"titleStyle", "detailStyle", "detailLines", "busy", "disclosed", "subtitle", "value", "destructive"}, "a link Cell")
        local tone = "Accent"
        if props.tone then
            tone = props.tone.kind == "string" and ROW_TONES[props.tone.value]
            if not tone then
                fail("tone is normal, primary, muted, accent, info, destructive or disabled")
            end
        end
        local row = "[UGTableRow linkRowWithIdentifier:" .. id .. " title:" .. title .. " tone:UGTableRowTone" .. tone .. " action:" .. event_block(required(props, "onPress", "Cell"), ctx) .. "]"
        if props.align then
            if props.align.kind ~= "string" or props.align.value ~= "center" then
                fail("align is center")
            end
            row = chain(row, "centred")
        end
        if props.detail then
            row = chain(row, "withDetail:" .. expression(props.detail, ctx))
        end
        if props.enabled then
            row = chain(row, "enabledWhen:" .. bool_expression(props.enabled, ctx, "enabled"))
        end
        return row
    end
    if props.destructive and props.destructive.kind == "bool" and props.destructive.value == true then
        reject_props(props, {"detail", "titleStyle", "detailStyle", "detailLines", "busy", "disclosed", "subtitle"}, "a destructive Cell")
        local enabled = props.enabled and expression(props.enabled, ctx) or "YES"
        return "[UGTableRow destructiveRowWithIdentifier:" .. id .. " title:" .. title .. " enabled:" .. enabled .. " action:" .. event_block(required(props, "onPress", "Cell"), ctx) .. "]"
    end
    if props.subtitle and not avatar then
        reject_props(props, checkmark and {"detail", "busy", "enabled"} or {"detail", "busy", "enabled", "value"}, "a subtitle Cell")
        local subtitle = text_value(props.subtitle, ctx, "Cell subtitle")
        local action = props.onPress and event_block(props.onPress, ctx) or "nil"
        if not props.onPress and (checkmark or disclosure) then
            fail("a checkmark or disclosure subtitle Cell needs onPress")
        end
        local disclosed = disclosure and {kind = "bool", value = true} or nil
        local row = styled_row("[UGTableRow subtitleRowWithIdentifier:" .. id .. " title:" .. title .. " subtitle:" .. subtitle .. " action:" .. action .. "]",
            {titleStyle = props.titleStyle, detailStyle = props.detailStyle, detailLines = props.detailLines, disclosed = disclosed}, ctx)
        if checkmark then
            return chain(row, "checkedWhen:" .. expression(required(props, "value", "Cell"), ctx))
        end
        return row
    end
    if disclosure then
        reject_props(props, {"disclosed"}, "a disclosure Cell")
        local detail = props.detail and expression(props.detail, ctx) or "nil"
        local action = event_block(required(props, "onPress", "Cell"), ctx)
        local row = styled_row("[UGTableRow disclosureRowWithIdentifier:" .. id .. " title:" .. title .. " detail:" .. detail .. " action:" .. action .. "]", props, ctx)
        if props.enabled then
            row = chain(row, "enabledWhen:" .. bool_expression(props.enabled, ctx, "enabled"))
        end
        if props.busy then
            row = chain(row, "busyWhen:" .. bool_expression(props.busy, ctx, "busy"))
        end
        return row
    end
    if avatar then
        reject_props(props, {"busy", "detail"}, "an avatar Cell")
        if not source then
            fail("an avatar Cell takes a row image source that the app registers")
        end
        local subtitle = props.subtitle and text_value(props.subtitle, ctx, "Cell subtitle") or "nil"
        local action = props.onPress and event_block(props.onPress, ctx) or "nil"
        local row = styled_row("[UGTableRow subtitleRowWithIdentifier:" .. id .. " title:" .. title .. " subtitle:" .. subtitle .. " action:" .. action .. "]", props, ctx)
        row = chain(row, "withImageSource:" .. image_source_expression(source, props, ctx))
        if props.value then
            row = chain(row, "checkedWhen:" .. expression(props.value, ctx))
        end
        if props.badge then
            if props.badge.kind ~= "path" then
                fail("badge is a number field, dto.<field> or item.<field>")
            end
            row = chain(row, "withUnreadBadge:(NSInteger)" .. expression(props.badge, ctx))
        end
        return row
    end
    if props.badge then
        fail("badge is for an avatar Cell")
    end
    if checkmark then
        reject_props(props, {"detailStyle", "detailLines", "busy"}, "a checkmark Cell")
        local checked = expression(required(props, "value", "Cell"), ctx)
        local detail = props.detail and expression(props.detail, ctx) or "nil"
        local action = event_block(required(props, "onPress", "Cell"), ctx)
        local row = chain("[UGTableRow valueRowWithIdentifier:" .. id .. " title:" .. title .. " detail:" .. detail .. " copyable:NO]", "tappedWith:" .. action)
        if props.titleStyle then
            row = chain(row, "styledWithTitleStyle:UGTableTextStyle" .. title_style_word(props.titleStyle, "titleStyle") .. " detailStyle:UGTableTextStyleSystem detailLines:1 disclosed:NO")
        end
        return chain(row, "checkedWhen:" .. checked)
    end
    if plain then
        if props.value then
            fail("a value Cell shows its text in detail, not value")
        end
        if not props.onPress and not props.detail and props.titleStyle then
            reject_props(props, {"busy", "enabled", "detailStyle", "detailLines", "disclosed"}, "a title-only Cell")
            return styled_row("[UGTableRow subtitleRowWithIdentifier:" .. id .. " title:" .. title .. " subtitle:nil action:nil]", {titleStyle = props.titleStyle}, ctx)
        end
        if not props.onPress and not props.detail then
            fail("a plain Cell needs onPress, an action row, or detail, a value row; a title-only Cell has a titleStyle")
        end
        if not props.detail then
            reject_props(props, {"busy", "titleStyle", "detailStyle", "detailLines"}, "an action Cell")
            local enabled = props.enabled and expression(props.enabled, ctx) or "YES"
            return "[UGTableRow actionRowWithIdentifier:" .. id .. " title:" .. title .. " enabled:" .. enabled .. " action:" .. event_block(props.onPress, ctx) .. "]"
        end
        if props.enabled and not props.onPress then
            fail("enabled on a value Cell needs onPress, the tap that it enables")
        end
        local copyable = "NO"
        if props.copy then
            if props.copy.kind ~= "bool" or props.copy.value ~= true or props.onPress then
                fail("copy is true, on a value Cell without onPress")
            end
            copyable = "YES"
        end
        local row = "[UGTableRow valueRowWithIdentifier:" .. id .. " title:" .. title .. " detail:" .. expression(props.detail, ctx) .. " copyable:" .. copyable .. "]"
        if props.onPress then
            row = chain(row, "tappedWith:" .. event_block(props.onPress, ctx))
        end
        if props.enabled then
            row = chain(row, "enabledWhen:" .. bool_expression(props.enabled, ctx, "enabled"))
        end
        if props.busy then
            row = chain(row, "busyWhen:" .. bool_expression(props.busy, ctx, "busy"))
        end
        return styled_row(row, props, ctx)
    end
    fail("this Cell form is not in this slice of the emitter")
end

local function long_pressed(ctx, row, props)
    if not props.onLongPress then
        return row
    end
    local event = props.onLongPress
    if event.kind ~= "object" or not entry(event, "longPress") then
        fail("onLongPress is {longPress: true}")
    end
    mark(ctx, "long_presses")
    return chain(row, "longPressedWith:^{ [weakSelf.bridge longPressItem:item]; }")
end

function removable_row(ctx, row, props)
    if not (props.onRemove or props.removeTitle or props.removable) then
        return row
    end
    if not (props.onRemove and props.removeTitle) then
        fail("a row's removeTitle and onRemove go together, and removable needs them")
    end
    local event = props.onRemove
    if event.kind ~= "object" or not entry(event, "remove") then
        fail("onRemove is {remove: true}")
    end
    mark(ctx, "row_removals")
    local removable = props.removable and expression(props.removable, ctx) or "YES"
    return chain(row, "removableWhen:" .. removable .. " title:" .. text_value(props.removeTitle, ctx, "row removeTitle") .. " action:^{ [weakSelf.bridge removeItem:item]; }")
end

local function cell_row(ctx, id, props)
    local row = wrapped_row(base_cell_row(ctx, id, props), props)
    local accessory_word = props.accessory and props.accessory.value
    local fixed = accessory_word == "switch" or accessory_word == "link"
        or (props.destructive and props.destructive.kind == "bool" and props.destructive.value == true)
    if fixed and (props.detailTone or props.trailing or props.onRemove or props.removeTitle or props.removable or props.onLongPress) then
        fail("detailTone, trailing, removal and long press are not for a switch, link or destructive Cell")
    end
    if props.tone and accessory_word ~= "link" then
        local word = props.tone.kind == "string" and ROW_TONES[props.tone.value]
        if not word then
            fail("tone is normal, primary, muted, accent, info, destructive or disabled")
        end
        local accessory = props.accessory and props.accessory.value
        if accessory == "switch" or (props.destructive and props.destructive.kind == "bool" and props.destructive.value == true) then
            fail("tone is not for a switch or destructive Cell")
        end
        row = chain(row, "withTitleTone:UGTableRowTone" .. word)
    end
    if props.detailTone then
        local word = props.detailTone.kind == "string" and ROW_TONES[props.detailTone.value]
        if not word then
            fail("detailTone is normal, primary, muted, accent, info, destructive or disabled")
        end
        row = chain(row, "withDetailTone:UGTableRowTone" .. word)
    end
    if props.trailing then
        row = chain(row, "withTrailingText:" .. text_value(props.trailing, ctx, "Cell trailing"))
    end
    row = removable_row(ctx, row, props)
    if props.onDismiss then
        row = chain(row, "dismissedWith:" .. event_block(props.onDismiss, ctx))
    end
    if props.onAccessoryPress then
        local event = props.onAccessoryPress
        if event.kind ~= "object" or not entry(event, "accessory") then
            fail("onAccessoryPress is {accessory: true}")
        end
        mark(ctx, "accessories")
        row = chain(row, "accessoryTappedWith:^(NSIndexPath *indexPath) { [weakSelf.bridge accessoryItem:item atIndexPath:indexPath]; }")
    end
    return long_pressed(ctx, row, props)
end

local function map_row(ctx, id, props)
    ctx.uses_map = true
    local data = "[UGTableLocationMapData dataWithLatitude:" .. expression(required(props, "latitude", "Map"), ctx)
        .. " longitude:" .. expression(required(props, "longitude", "Map"), ctx) .. "]"
    local row = "[UGTableRow componentRowWithIdentifier:" .. id .. " height:" .. expression(required(props, "height", "Map"), ctx) .. " data:" .. data .. "]"
    return chain(row, "tappedWith:" .. navigate_block(required(props, "onPress", "Map"), ctx))
end

local function slot_call(ctx, data, what, extra, block)
    local shape = what .. " is {type: \"Class\", factory: \"selector:\", args: [...]" .. (extra and (", " .. extra .. ": number") or "") .. "}"
    if data.kind ~= "object" then
        fail(shape)
    end
    local class, factory, args = entry(data, "type"), entry(data, "factory"), entry(data, "args")
    if not class or class.kind ~= "string" or not factory or factory.kind ~= "string" or not args or args.kind ~= "array" or #data.entries ~= (extra and 4 or 3) then
        fail(shape)
    end
    if extra and not entry(data, extra) then
        fail(shape)
    end
    local labels = {}
    for label in factory.value:gmatch("([%w_]+):") do
        labels[#labels + 1] = label
    end
    if block and labels[#labels] == "changed" then
        table.remove(labels)
    elseif block then
        fail("a Component with onChange has a factory whose last part is changed:")
    end
    local bare = #labels == 0 and #args.items == 0 and factory.value:match("^[%a_][%w_]*$") ~= nil
    if not bare and (#labels == 0 or factory.value:gsub("[%w_]+:", "") ~= "" or #labels ~= #args.items) then
        fail("Component factory is a class method selector with one argument for each of its parts")
    end
    local call = "[" .. class.value
    if bare then
        call = call .. " " .. factory.value
    end
    for index, label in ipairs(labels) do
        local node = args.items[index]
        if node.kind ~= "path" and node.kind ~= "bool" and node.kind ~= "number" then
            fail("Component args are item or dto bindings, true, false or numbers")
        end
        call = call .. " " .. label .. ":" .. expression(node, ctx)
    end
    if block then
        call = call .. " changed:" .. block
    end
    call = call .. "]"
    ctx.component_classes = ctx.component_classes or {}
    ctx.component_classes[class.value] = true
    return call
end

local function slot_height(data, what, ctx)
    local height = entry(data, "height")
    if height.kind == "path" and ctx then
        return "(CGFloat)" .. expression(height, ctx)
    end
    if height.kind ~= "number" or height.value <= 0 or height.value ~= math.floor(height.value) then
        fail(what .. " height is a whole number of points")
    end
    return string.format("%d", height.value)
end

local function component_row(ctx, id, props)
    local block = nil
    if props.onChange then
        local event = props.onChange
        if event.kind ~= "object" or not entry(event, "change") then
            fail("onChange is {change: true}")
        end
        mark(ctx, "changes")
        block = "^(NSInteger value) { [weakSelf.bridge changeItem:item value:value]; }"
    end
    local call = slot_call(ctx, required(props, "data", "Component"), "Component data", nil, block)
    local height = required(props, "height", "Component")
    local height_text = height.kind == "path" and ("(NSInteger)" .. expression(height, ctx)) or number_expression(height, "Component height")
    local row = "[UGTableRow componentRowWithIdentifier:" .. id .. " height:" .. height_text .. " data:" .. call .. "]"
    if props.onPress then
        row = chain(row, "tappedWith:" .. event_block(props.onPress, ctx))
    end
    if props.enabled then
        row = chain(row, "enabledWhen:" .. bool_expression(props.enabled, ctx, "enabled"))
    end
    for _, kind in ipairs({{prop = "onDisplay", key = "display", method = "displayedWith:", bridge = "displayItem"}, {prop = "onEndDisplay", key = "endDisplay", method = "endDisplayedWith:", bridge = "endDisplayItem"}}) do
        local event = props[kind.prop]
        if event then
            if event.kind ~= "object" or not entry(event, kind.key) then
                fail(kind.prop .. " is {" .. kind.key .. ": true}")
            end
            mark(ctx, "displays")
            row = chain(row, kind.method .. "^{ [weakSelf.bridge " .. kind.bridge .. ":item]; }")
        end
    end
    row = removable_row(ctx, row, props)
    return long_pressed(ctx, row, props)
end

local function row_event_block(ctx, plugin, name)
    local payload = plugin.props[name]:sub(7)
    local parts = payload_parts("value", payload)
    if not parts then
        fail(plugin.kind .. " " .. name .. " names a payload the bridge does not carry")
    end
    ctx.row_events = ctx.row_events or {}
    if ctx.row_events[name] and ctx.row_events[name] ~= payload then
        fail(plugin.kind .. " " .. name .. " is used with payloads " .. ctx.row_events[name] .. " and " .. payload)
    end
    ctx.row_events[name] = payload
    local params, sends = {}, {}
    for index, part in ipairs(parts) do
        local separator = part.type:sub(-1) == "*" and "" or " "
        params[index] = part.type .. separator .. part.name
        sends[index] = " " .. part.label .. ":" .. part.name
    end
    local head = #parts == 0 and "^" or "^(" .. table.concat(params, ", ") .. ")"
    return head .. " { [weakSelf.bridge " .. name .. ":item" .. table.concat(sends) .. "]; }"
end

local function plugin_row(ctx, id, props, plugin)
    local labels = {}
    for label in plugin.factory:gmatch("([%a_][%w_]*):") do
        labels[#labels + 1] = label
    end
    local call = "[" .. plugin.class
    if #labels == 0 then
        call = call .. " " .. plugin.factory
    else
        for index, arg in ipairs(plugin.args) do
            local node = required(props, arg, plugin.kind)
            if node.kind ~= "path" and node.kind ~= "bool" and node.kind ~= "number" then
                fail(plugin.kind .. " " .. arg .. " is an item or dto binding, true, false or a number")
            end
            call = call .. " " .. labels[index] .. ":" .. expression(node, ctx)
        end
        for index, name in ipairs(plugin.rowEvents) do
            call = call .. " " .. labels[#plugin.args + index] .. ":" .. row_event_block(ctx, plugin, name)
        end
    end
    call = call .. "]"
    ctx.component_classes = ctx.component_classes or {}
    ctx.component_classes[plugin.class] = true
    local height = required(props, "height", plugin.kind)
    local height_text = height.kind == "path" and ("(NSInteger)" .. expression(height, ctx)) or number_expression(height, plugin.kind .. " height")
    return "[UGTableRow componentRowWithIdentifier:" .. id .. " height:" .. height_text .. " data:" .. call .. "]"
end

local function row_statement(ctx, section, id, child)
    local plugin = ctx.options.plugins and ctx.options.plugins[child.name]
    if plugin and plugin.placement ~= "row" then
        fail("<" .. child.name .. "> is a table header element, not a row")
    end
    local allowed = ROW_PROPS[child.name]
    if plugin then
        allowed = {id = true, height = true, when = true}
        for _, prop in ipairs(plugin.args) do
            allowed[prop] = true
        end
    elseif not allowed then
        fail("<" .. child.name .. "> is not in this slice of the emitter")
    elseif child.name == "Cell" then
        allowed = with_source_props(ctx, allowed)
    end
    local props = props_of(child, allowed)
    if props.id then
        if props.id.kind ~= "string" or not props.id.value:match("^[%w_%.]+$") then
            fail("id is a plain row name of letters, digits, dots and underscores")
        end
        ctx.row_ids = ctx.row_ids or {}
        if ctx.row_ids[props.id.value] then
            fail("row id '" .. props.id.value .. "' is used twice")
        end
        ctx.row_ids[props.id.value] = true
        id = '@"' .. props.id.value .. '"'
    end
    local row
    if plugin then
        row = plugin_row(ctx, id, props, plugin)
    elseif child.name == "TextInput" then
        row = text_row(ctx, id, props)
    elseif child.name == "Cell" then
        row = cell_row(ctx, id, props)
    elseif child.name == "Component" then
        row = component_row(ctx, id, props)
    else
        row = map_row(ctx, id, props)
    end
    local statement = "[" .. section .. " addRow:" .. row .. "];"
    local conditions = {}
    if props.when then
        conditions[#conditions + 1] = expression(props.when, ctx)
    end
    if props.hiddenWhen then
        conditions[#conditions + 1] = "!(" .. bool_expression(props.hiddenWhen, ctx, "Cell hiddenWhen") .. ")"
    end
    if #conditions > 0 then
        statement = "if (" .. table.concat(conditions, " && ") .. ") " .. statement
    end
    return statement
end

local function flatlist_lines(ctx, section, node, body, ident)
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
    local identifier = '[NSString stringWithFormat:@"' .. (ident or section) .. "_" .. KEY_FORMATS[ktype] .. '", ' .. cast .. "item." .. key.value .. "]"
    body[#body + 1] = "for (id<" .. ctx.name .. "Item> item in content." .. data.parts[2] .. ") {"
    ctx.item_scope = true
    ctx.current_list = data.parts[2]
    for _, child in ipairs(node.children) do
        body[#body + 1] = "    " .. row_statement(ctx, section, identifier, child)
    end
    ctx.current_list = nil
    ctx.item_scope = false
    body[#body + 1] = "}"
end

local more_lines

local function sectionlist_lines(ctx, node, body)
    local props = props_of(node, SECTIONLIST_PROPS)
    local data = required(props, "data", "SectionList")
    if data.kind ~= "path" or data.parts[1] ~= "dto" or #data.parts ~= 2 or type(ctx.content[data.parts[2]]) ~= "table" then
        fail("SectionList data is a list of the contract, dto.<list>")
    end
    local key = required(props, "keyExtractor", "SectionList")
    local ktype = key.kind == "string" and ctx.report.item[key.value]
    if not ktype or not KEY_FORMATS[ktype] then
        fail("keyExtractor names a text, int or int64 item field")
    end
    local extractor = required(props, "sectionExtractor", "SectionList")
    if extractor.kind ~= "string" or ctx.report.item[extractor.value] ~= "text" then
        fail("sectionExtractor names a text item field")
    end
    local cast = ktype == "text" and "" or "(long long)"
    local identifier = '[NSString stringWithFormat:@"row_' .. KEY_FORMATS[ktype] .. '", ' .. cast .. "item." .. key.value .. "]"
    local title = "item." .. extractor.value
    body[#body + 1] = "UGTableSection *listSection = nil;"
    body[#body + 1] = "NSString *listTitle = nil;"
    body[#body + 1] = "for (id<" .. ctx.name .. "Item> item in content." .. data.parts[2] .. ") {"
    body[#body + 1] = "    if (listSection == nil || ![" .. title .. " isEqualToString:listTitle]) {"
    body[#body + 1] = "        listTitle = " .. title .. ";"
    ctx.item_scope = true
    if props.headerSlot then
        body[#body + 1] = "        listSection = [UGTableSection sectionWithIdentifier:listTitle header:nil footer:nil];"
        body[#body + 1] = "        if (listTitle.length > 0) {"
        body[#body + 1] = "            listSection.headerSlotData = " .. slot_call(ctx, props.headerSlot, "headerSlot", "height") .. ";"
        body[#body + 1] = "            listSection.headerSlotHeight = " .. slot_height(props.headerSlot, "headerSlot", ctx) .. ";"
        body[#body + 1] = "        }"
    else
        body[#body + 1] = "        listSection = [UGTableSection sectionWithIdentifier:listTitle header:(listTitle.length > 0 ? listTitle : nil) footer:nil];"
    end
    body[#body + 1] = "        [screen addSection:listSection];"
    body[#body + 1] = "    }"
    for _, child in ipairs(node.children) do
        body[#body + 1] = "    " .. row_statement(ctx, "listSection", identifier, child)
    end
    ctx.item_scope = false
    body[#body + 1] = "}"
    if props.hasMore or props.onLoadMore then
        body[#body + 1] = "if (listSection != nil) {"
        local inner = {}
        more_lines(ctx, "listSection", props, inner)
        for _, line in ipairs(inner) do
            body[#body + 1] = "    " .. line
        end
        body[#body + 1] = "}"
    end
end

local function status_lines(ctx, section, node, body)
    local flags = {}
    for _, item in ipairs(node.entries) do
        if STATUS_FLAGS[item.key] then
            flags[item.key] = bool_expression(item.value, ctx, "status " .. item.key)
        elseif not STATUS_FOOTERS[item.key] then
            fail("status has no key '" .. item.key .. "'")
        end
    end
    if (not flags.loadingWhen or not flags.failedWhen) and not ctx.load then
        fail("a status needs a load in the contract, or both loadingWhen and failedWhen")
    end
    body[#body + 1] = section .. ".loading = " .. (flags.loadingWhen or "!self.loaded && !self.loadFailed") .. ";"
    body[#body + 1] = section .. ".loadFailed = " .. (flags.failedWhen or "self.loadFailed") .. ";"
    for _, item in ipairs(node.entries) do
        if STATUS_FOOTERS[item.key] then
            body[#body + 1] = section .. "." .. STATUS_FOOTERS[item.key] .. " = " .. text_value(item.value, ctx, "status " .. item.key) .. ";"
        end
    end
end

more_lines = function(ctx, section, props, body)
    if not props.hasMore or not props.onLoadMore then
        fail("a section's hasMore and onLoadMore go together")
    end
    local name, payload = delegate_info(props.onLoadMore, ctx)
    if payload ~= "none" then
        fail("onLoadMore names a bridge method with no payload")
    end
    body[#body + 1] = section .. ".hasMore = " .. bool_expression(props.hasMore, ctx, "hasMore") .. ";"
    body[#body + 1] = section .. ".loadMoreAction = ^{ [weakSelf.bridge " .. name .. "]; };"
end

local function remove_lines(ctx, section, props, body)
    if not props.removeTitle or not props.onRemove then
        fail("a section's removeTitle and onRemove go together")
    end
    local name, payload = delegate_info(props.onRemove, ctx)
    if payload ~= "number" then
        fail("onRemove names a bridge method that takes the row index")
    end
    body[#body + 1] = section .. ".removeAction = ^(NSInteger value) { [weakSelf.bridge " .. name .. ":value]; };"
    body[#body + 1] = section .. ".removeTitle = " .. text_value(props.removeTitle, ctx, "removeTitle") .. ";"
end

local function index_delegate(node, ctx, what)
    local name, payload = delegate_info(node, ctx)
    if payload ~= "number" then
        fail(what .. " names a delegate that takes the index")
    end
    return delegate_block(node, ctx)
end

local function chips_lines(ctx, node, bar, index, body)
    local props = props_of(node, CHIPS_PROPS)
    local items = required(props, "items", "Chips")
    if items.kind ~= "path" or items.parts[1] ~= "dto" or #items.parts ~= 2 then
        fail("Chips items is a texts or list field of the contract, dto.<field>")
    end
    local field = items.parts[2]
    local ctype = ctx.content[field]
    local variable = bar .. "Chip" .. index
    body[#body + 1] = "UGChipBarItem *" .. variable .. " = [" .. bar .. " addChips];"
    local chips = variable .. "Chips"
    body[#body + 1] = "NSMutableArray *" .. chips .. " = [NSMutableArray array];"
    local values = expression(items, ctx)
    if ctype == "texts" then
        local selected = required(props, "selected", "a text Chips")
        if selected.kind ~= "path" or selected.parts[1] ~= "dto" or #selected.parts ~= 2 or ctx.content[selected.parts[2]] ~= "int" then
            fail("a text Chips selected is an int field of the contract, dto.<field>")
        end
        local counter = variable .. "Index"
        body[#body + 1] = "for (NSInteger " .. counter .. " = 0; " .. counter .. " < (NSInteger)" .. values .. ".count; " .. counter .. "++) {"
        body[#body + 1] = "    [" .. chips .. " addObject:[UGChip chipWithTitle:" .. values .. "[" .. counter .. "] image:nil selected:(" .. counter .. " == " .. expression(selected, ctx) .. ")]];"
        body[#body + 1] = "}"
    elseif type(ctype) == "table" then
        if props.selected then
            fail("an image Chips takes the selected flag from each item, not a selected prop")
        end
        local item = ctx.report.item or {}
        for _, key in ipairs({"title", "image"}) do
            if not item[key] then
                fail("an image Chips needs a " .. key .. " field on the contract item")
            end
        end
        if item.title ~= "text" or item.image ~= "object" then
            fail("an image Chips needs title text and image object fields on the contract item")
        end
        ctx.item_selected = true
        body[#body + 1] = "for (id<" .. ctx.name .. "Item> item in " .. values .. ") {"
        body[#body + 1] = "    [" .. chips .. " addObject:[UGChip chipWithTitle:item.title image:(UIImage *)item.image selected:item.selected]];"
        body[#body + 1] = "}"
    else
        fail("Chips items is a texts or list field of the contract, dto.<field>")
    end
    body[#body + 1] = variable .. ".chips = " .. chips .. ";"
    body[#body + 1] = variable .. ".action = " .. index_delegate(required(props, "onChange", "Chips"), ctx, "Chips onChange") .. ";"
    if props.when then
        body[#body + 1] = variable .. ".hidden = !(" .. bool_expression(props.when, ctx, "Chips when") .. ");"
    end
end

local function sheet_lines(ctx, node, variable, body)
    if node.kind ~= "object" or #node.entries ~= 3 then
        fail("sheet takes {title, options, onSelect}")
    end
    local title = entry(node, "title")
    local options = entry(node, "options")
    local on_select = entry(node, "onSelect")
    if not title or not options or not on_select then
        fail("sheet takes {title, options, onSelect}")
    end
    if options.kind ~= "path" or options.parts[1] ~= "dto" or #options.parts ~= 2 then
        fail("sheet options names a texts field of the contract, dto.<field>")
    end
    local bridge = ctx.sheets[options.parts[2]]
    if not bridge then
        fail("sheet options names a field declared in the contract's sheets")
    end
    local select_name, select_payload = delegate_info(on_select, ctx)
    if select_payload ~= "number" then
        fail("sheet onSelect names a delegate that takes the index")
    end
    local select = "^(NSInteger index) { [weakSelf.bridge " .. select_name .. ":index]; }"
    local values = {}
    for index, arg in ipairs(bridge.args) do
        values[index] = "content." .. arg
    end
    local block = "^(NSArray *titles) { [[UGTableKit environment] presentChoiceWithTitle:" .. text_value(title, ctx, "sheet title")
        .. " titles:titles target:fromView fromRect:fromView.bounds inView:fromView selected:" .. select .. "]; }"
    local call
    if #values == 0 then
        call = bridge.name .. "WithCompletion:" .. block
    else
        values[#values + 1] = block
        call = ctx.message(bridge, values, SHEET_COMPLETION)
    end
    body[#body + 1] = variable .. ".sheetAction = ^(UIView *fromView) { [weakSelf.bridge " .. call .. "]; };"
end

local function button_lines(ctx, node, bar, index, body)
    local props = props_of(node, BUTTON_PROPS)
    local variable = bar .. "Button" .. index
    body[#body + 1] = "UGButtonBarItem *" .. variable .. " = [" .. bar .. " addButton];"
    body[#body + 1] = variable .. ".title = " .. text_value(required(props, "title", "Button"), ctx, "Button title") .. ";"
    body[#body + 1] = variable .. ".selected = " .. (props.selected and bool_expression(props.selected, ctx, "Button selected") or "NO") .. ";"
    local action = required(props, "onPress", "Button")
    local _, payload = delegate_info(action, ctx)
    if payload ~= "none" then
        fail("Button onPress names a delegate that takes no argument")
    end
    body[#body + 1] = variable .. ".action = " .. delegate_block(action, ctx) .. ";"
    if props.when then
        body[#body + 1] = variable .. ".hidden = !(" .. bool_expression(props.when, ctx, "Button when") .. ");"
    end
    if props.sheet then
        sheet_lines(ctx, props.sheet, variable, body)
    end
end

local function bar_lines(ctx, node, slot, body)
    local props = props_of(node, SLOT_BAR_PROPS)
    ctx.bar_index = (ctx.bar_index or 0) + 1
    local bar = "barData" .. ctx.bar_index
    local height = required(props, "height", "Bar")
    local height_text = height.kind == "path" and ("(CGFloat)" .. expression(height, ctx)) or number_expression(height, "Bar height")
    body[#body + 1] = "UGBarSlotData *" .. bar .. " = [UGBarSlotData barWithHeight:" .. height_text .. "];"
    ctx.uses_bar = true
    local chips_index, button_index = 0, 0
    for _, child in ipairs(node.children) do
        if child.name == "Chips" then
            chips_index = chips_index + 1
            chips_lines(ctx, child, bar, chips_index, body)
        elseif child.name == "Button" then
            button_index = button_index + 1
            button_lines(ctx, child, bar, button_index, body)
        else
            fail("a Bar takes Chips and Button children, not <" .. child.name .. ">")
        end
    end
    body[#body + 1] = slot .. "Data = " .. bar .. ";"
    body[#body + 1] = slot .. "Height = " .. bar .. ".height;"
end

local function header_plugin(ctx, child)
    local plugin = ctx.options.plugins and ctx.options.plugins[child.name]
    if plugin and plugin.placement == "tableHeader" then
        return plugin
    end
    return nil
end

local function plugin_allowed(plugin, extra)
    local allowed = {}
    for name in pairs(plugin.props) do
        allowed[name] = true
    end
    for name, value in pairs(extra) do
        allowed[name] = value
    end
    return allowed
end

local function enum_expression(plugin, name, node, ctx)
    local rule = plugin.enums[name]
    if node.kind == "string" then
        local value = rule.values[node.value]
        if not value then
            fail(plugin.kind .. " " .. name .. " is one of " .. table.concat(sorted_keys(rule.values), ", "))
        end
        return value
    end
    local field = node.kind == "path" and node.parts[1] == "dto" and #node.parts == 2 and node.parts[2]
    local kind = field and ctx.content[field]
    if kind == "bool" and rule.fromBool then
        return "(" .. expression(node, ctx) .. " ? " .. rule.fromBool["true"] .. " : " .. rule.fromBool["false"] .. ")"
    end
    if kind == "text" and rule.fromText then
        return rule.fromText .. "(" .. expression(node, ctx) .. ")"
    end
    fail(plugin.kind .. " " .. name .. " is one of its values, or a binding the registration maps")
end

local function plugin_value(plugin, name, ptype, node, ctx)
    local what = plugin.kind .. " " .. name
    if ptype:sub(1, 7) == "choice:" then
        return enum_expression(plugin, name, node, ctx)
    elseif ptype == "text" then
        return text_value(node, ctx, what)
    elseif ptype == "string" then
        if node.kind ~= "string" or not node.value:match("^[%w_%.]+$") then
            fail(what .. " is a plain name of letters, digits, dots and underscores")
        end
        return "@\"" .. node.value .. "\""
    elseif ptype == "bool" then
        return bool_expression(node, ctx, what)
    elseif ptype == "number" or ptype == "float" then
        if node.kind ~= "path" then
            return number_expression(node, what)
        end
        local expression_text = expression(node, ctx)
        return ptype == "float" and ("(CGFloat)" .. expression_text) or expression_text
    elseif ptype:sub(1, 7) == "object:" then
        return "(" .. ptype:sub(8) .. " *)" .. expression(node, ctx)
    elseif ptype == "int64" then
        local field = node.kind == "path" and node.parts[1] == "dto" and #node.parts == 2 and node.parts[2]
        if not field or ctx.content[field] ~= "int64" then
            fail(what .. " is an int64 field of the contract, dto.<field>")
        end
        return expression(node, ctx)
    end
    return expression(node, ctx)
end

local function plugin_event_line(plugin, name, node, variable, props, ctx, body)
    local rule = plugin.events[name] or {property = name}
    local event, payload = delegate_info(node, ctx)
    local parts = payload_parts(event, payload)
    if not parts then
        fail(plugin.kind .. " " .. name .. " names a delegate whose payload the bridge does not carry")
    end
    local params, sends = {}, {}
    for index, part in ipairs(parts) do
        local separator = part.type:sub(-1) == "*" and "" or " "
        params[index] = part.type .. separator .. part.name
        sends[index] = part.label .. ":" .. part.name
    end
    local invoke = #parts == 0 and event or table.concat(sends, " ")
    local head = #parts == 0 and "^{" or "^(" .. table.concat(params, ", ") .. ") {"
    local call = head .. " [weakSelf.bridge " .. invoke .. "]; [weakSelf refreshScreen];"
    local presents = rule.presents == "photoViewer" and ctx.uses_photo_viewer and not (rule.unless and props[rule.unless])
    if presents then
        call = call .. " [weakSelf presentPhotoViewer];"
    end
    body[#body + 1] = variable .. "." .. rule.property .. " = " .. call .. " };"
end

local function keyed_lines(ctx, plugin, name, node, variable, body)
    local rule = plugin.keyed[name]
    if node.kind ~= "object" then
        fail(plugin.kind .. " " .. name .. " is a list of option titles, {key: {key: \"...\"}}")
    end
    local titles, types = {}, {}
    for _, item in ipairs(node.entries) do
        local source = rule.values[item.key]
        if not source then
            fail(plugin.kind .. " " .. name .. " has no option '" .. tostring(item.key) .. "'")
        end
        titles[#titles + 1] = text_value(item.value, ctx, plugin.kind .. " " .. name .. " " .. item.key)
        types[#types + 1] = "@(" .. source .. ")"
    end
    body[#body + 1] = variable .. "." .. rule.titles .. " = @[" .. table.concat(titles, ", ") .. "];"
    body[#body + 1] = variable .. "." .. rule.types .. " = @[" .. table.concat(types, ", ") .. "];"
end

local function plugin_object_lines(ctx, node, plugin, variable, body)
    local props = props_of(node, plugin_allowed(plugin, {when = true}))
    for _, name in ipairs(plugin.required) do
        required(props, name, plugin.kind)
    end
    for _, group in ipairs(plugin.exactlyOne) do
        if not (group.unless and props[group.unless]) then
            local present = 0
            for _, name in ipairs(group.props) do
                if props[name] then
                    present = present + 1
                end
            end
            if present == 0 then
                fail(plugin.kind .. " needs one of " .. table.concat(group.props, " or "))
            elseif present > 1 then
                fail(plugin.kind .. " takes exactly one of " .. table.concat(group.props, " and "))
            end
        end
    end
    for name, others in pairs(plugin.requires) do
        if props[name] then
            for _, other in ipairs(others) do
                if not props[other] then
                    fail(plugin.kind .. " " .. name .. " needs " .. other)
                end
            end
        end
    end
    local arguments = {}
    local labels = {}
    for label in plugin.factory:gmatch("([%a_][%w_]*):") do
        labels[#labels + 1] = label
    end
    local call = "[" .. plugin.class .. " " .. plugin.factory .. "]"
    if #plugin.args > 0 then
        call = "[" .. plugin.class
        for index, name in ipairs(plugin.args) do
            arguments[name] = true
            call = call .. " " .. labels[index] .. ":" .. plugin_value(plugin, name, plugin.props[name], required(props, name, plugin.kind), ctx)
        end
        call = call .. "]"
    end
    ctx.component_classes = ctx.component_classes or {}
    ctx.component_classes[plugin.class] = true
    body[#body + 1] = plugin.class .. " *" .. variable .. " = " .. call .. ";"
    for _, attribute in ipairs(node.attributes) do
        local name = attribute.name
        if name ~= "when" and not arguments[name] and plugin.props[name]:sub(1, 6) ~= "event:" then
            if (plugin.keyed or {})[name] then
                keyed_lines(ctx, plugin, name, attribute.value, variable, body)
            else
                body[#body + 1] = variable .. "." .. (plugin.properties[name] or name) .. " = " .. plugin_value(plugin, name, plugin.props[name], attribute.value, ctx) .. ";"
            end
        end
    end
    for _, attribute in ipairs(node.attributes) do
        local name = attribute.name
        if plugin.props[name] and plugin.props[name]:sub(1, 6) == "event:" and not table.contains(plugin.eventOrder, name) then
            fail(plugin.kind .. " " .. name .. " is not in the eventOrder of its registration")
        end
    end
    for _, name in ipairs(plugin.eventOrder) do
        if props[name] then
            plugin_event_line(plugin, name, props[name], variable, props, ctx, body)
        end
    end
    if plugin.childKind then
        local child_plugin = ctx.options.plugins and ctx.options.plugins[plugin.childKind]
        if not child_plugin then
            fail(plugin.kind .. " has no child registration " .. plugin.childKind)
        end
        local names = {}
        for index, child in ipairs(node.children) do
            local child_variable = variable .. "Child" .. index
            plugin_object_lines(ctx, child, child_plugin, child_variable, body)
            names[#names + 1] = child_variable
        end
        if #names > 0 then
            body[#body + 1] = variable .. "." .. child_plugin.into .. " = @[" .. table.concat(names, ", ") .. "];"
        end
    end
    if props.when then
        body[#body + 1] = variable .. ".hidden = !(" .. bool_expression(props.when, ctx, plugin.kind .. " when") .. ");"
    end
    return props
end

local function plugin_header_lines(ctx, node, plugin, body)
    local variable = plugin.kind:sub(1, 1):lower() .. plugin.kind:sub(2)
    local props = plugin_object_lines(ctx, node, plugin, variable, body)
    body[#body + 1] = "screen.tableHeaderSlotData = " .. variable .. ";"
    if props.when then
        body[#body + 1] = "screen.tableHeaderSlotHeight = " .. variable .. ".hidden ? 0 : " .. variable .. ".height;"
    else
        body[#body + 1] = "screen.tableHeaderSlotHeight = " .. variable .. ".height;"
    end
end

local function photo_viewer_lines(ctx, node, body)
    local props = props_of(node, PHOTO_VIEWER_PROPS)
    local photos = required(props, "photos", "PhotoViewer")
    local field = photos.kind == "path" and photos.parts[1] == "dto" and #photos.parts == 2 and photos.parts[2]
    if not field or type(ctx.content[field]) ~= "table" then
        fail("PhotoViewer photos is a list field of the contract, dto.<field>")
    end
    if ctx.report.item.image ~= "object" or ctx.report.item.needsDownload ~= "bool" then
        fail("a PhotoViewer list item declares image as an object and needsDownload as a bool")
    end
    local variable = "photoViewer"
    body[#body + 1] = "UGPhotoViewerData *" .. variable .. " = [[UGPhotoViewerData alloc] init];"
    ctx.uses_photo_viewer = true
    body[#body + 1] = "NSMutableArray *viewerPhotos = [NSMutableArray array];"
    body[#body + 1] = "for (id<" .. ctx.name .. "Item> item in content." .. field .. ") {"
    body[#body + 1] = "\t[viewerPhotos addObject:[UGPhotoItem photoWithImage:(UIImage *)item.image needsDownload:item.needsDownload]];"
    body[#body + 1] = "}"
    body[#body + 1] = variable .. ".photos = viewerPhotos;"
    if props.index then
        local index = props.index
        local index_field = index.kind == "path" and index.parts[1] == "dto" and #index.parts == 2 and index.parts[2]
        if not index_field or ctx.content[index_field] ~= "int" then
            fail("PhotoViewer index is an int field of the contract, dto.<field>")
        end
        body[#body + 1] = variable .. ".index = " .. expression(index, ctx) .. ";"
    end
    local function event(prop, member, allows_point)
        if props[prop] then
            local _, payload = delegate_info(props[prop], ctx)
            if payload ~= "number" and not (allows_point and payload == "point") then
                fail("PhotoViewer " .. prop .. " names a delegate that takes the page index" .. (allows_point and " and point" or ""))
            end
            body[#body + 1] = variable .. "." .. member .. " = " .. delegate_block(props[prop], ctx) .. ";"
        end
    end
    event("onPageChange", "pageChanged", false)
    event("onLongPress", "longPressed", true)
    event("onPhotoRequest", "photoRequested", false)
    if props.when then
        body[#body + 1] = variable .. ".hidden = !(" .. bool_expression(props.when, ctx, "PhotoViewer when") .. ");"
    end
    body[#body + 1] = "screen.photoViewerData = " .. variable .. ";"
end

local function section_lines(ctx, node, index, body)
    if node.name ~= "Section" then
        fail("<" .. node.name .. "> is not in this slice of the emitter; a Screen holds Section elements")
    end
    local props = props_of(node, SECTION_PROPS)
    local bar = nil
    for _, child in ipairs(node.children) do
        if child.name == "Bar" then
            if bar then
                fail("a Section takes one Bar")
            end
            bar = child
        end
    end
    if bar and props.headerSlot then
        fail("a Section takes a headerSlot or a Bar, not both")
    end
    local var = "section" .. index
    local ident = var
    if props.id then
        if props.id.kind ~= "string" or not props.id.value:match("^[%a_][%w_]*$") then
            fail("a section id is a plain name of letters, digits and underscores")
        end
        ctx.section_ids = ctx.section_ids or {}
        if ctx.section_ids[props.id.value] then
            fail("section id '" .. props.id.value .. "' is used twice")
        end
        ctx.section_ids[props.id.value] = true
        ident = props.id.value
    end
    local header = props.header and text_value(props.header, ctx, "header") or "nil"
    local footer = props.footer and text_value(props.footer, ctx, "footer") or "nil"
    body[#body + 1] = "UGTableSection *" .. var .. " = [UGTableSection sectionWithIdentifier:@\"" .. ident .. "\" header:" .. header .. " footer:" .. footer .. "];"
    if props.footerPositive then
        body[#body + 1] = var .. ".footerPositive = " .. expression(props.footerPositive, ctx) .. ";"
    end
    if props.footerNegative then
        body[#body + 1] = var .. ".footerNegative = " .. expression(props.footerNegative, ctx) .. ";"
    end
    if props.untitledHeader then
        body[#body + 1] = "[" .. var .. " overrideUntitledHeaderHeight:" .. number_expression(props.untitledHeader, "untitledHeader", ctx) .. "];"
    end
    if props.editingHeaderGap then
        body[#body + 1] = var .. ".editingHeaderGap = " .. number_expression(props.editingHeaderGap, "editingHeaderGap") .. ";"
    end
    if props.untitledFooter then
        body[#body + 1] = "[" .. var .. " overrideUntitledFooterHeight:" .. number_expression(props.untitledFooter, "untitledFooter", ctx) .. "];"
    end
    if props.headerSlot then
        body[#body + 1] = var .. ".headerSlotData = " .. slot_call(ctx, props.headerSlot, "headerSlot", "height") .. ";"
        body[#body + 1] = var .. ".headerSlotHeight = " .. slot_height(props.headerSlot, "headerSlot", ctx) .. ";"
    end
    if bar then
        bar_lines(ctx, bar, var .. ".headerSlot", body)
    end
    if props.richFooter or props.onFooterLink then
        if not (props.richFooter and props.onFooterLink) then
            fail("a section's richFooter and onFooterLink go together")
        end
        if props.footer then
            fail("a section has a footer or a richFooter, not both")
        end
        local source = props.richFooter
        if source.kind ~= "path" or source.parts[1] ~= "dto" or #source.parts ~= 2 or ctx.content[source.parts[2]] ~= "object" then
            fail("richFooter is an object field of the contract that holds the attributed text, dto.<field>")
        end
        local name, payload = delegate_info(props.onFooterLink, ctx)
        if payload ~= "link" then
            fail("onFooterLink names a bridge method that takes the tapped link")
        end
        body[#body + 1] = var .. ".richFooter = " .. expression(source, ctx) .. ";"
        body[#body + 1] = var .. ".richFooterLink = ^(NSDictionary *link) { [weakSelf.bridge " .. name .. ":link]; };"
    end
    if props.status then
        status_lines(ctx, var, props.status, body)
    end
    if props.hasMore or props.onLoadMore then
        more_lines(ctx, var, props, body)
    end
    if props.removeTitle or props.onRemove then
        remove_lines(ctx, var, props, body)
    end
    if props.onReorder then
        local _, payload = delegate_info(props.onReorder, ctx)
        if payload ~= "move" then
            fail("onReorder names a bridge method that takes the old and the new row index")
        end
        body[#body + 1] = var .. ".reorderAction = " .. delegate_block(props.onReorder, ctx) .. ";"
    end
    for rowIndex, child in ipairs(node.children) do
        if child.name ~= "Bar" then
            if child.name == "FlatList" then
                flatlist_lines(ctx, var, child, body, ident)
            else
                body[#body + 1] = row_statement(ctx, var, '@"' .. ident .. "_row" .. rowIndex .. '"', child)
            end
        end
    end
    if props.retryWhen then
        if not props.onLoadMore then
            fail("a section's retryWhen needs onLoadMore, the page it retries")
        end
        local name, payload = delegate_info(props.onLoadMore, ctx)
        if payload ~= "none" then
            fail("onLoadMore names a bridge method with no payload")
        end
        body[#body + 1] = "if (" .. bool_expression(props.retryWhen, ctx, "retryWhen") .. ") {"
        body[#body + 1] = "    [" .. var .. " addRow:[[UGTableRow linkRowWithIdentifier:@\"" .. ident .. "_retry\" title:[[UGTableKit environment] localizedRetry] tone:UGTableRowToneAccent action:^{ [weakSelf.bridge " .. name .. "]; }] centred]];"
        body[#body + 1] = "}"
    end
    local add = "[screen addSection:" .. var .. "];"
    if props.when then
        add = "if (" .. expression(props.when, ctx) .. ") " .. add
    end
    body[#body + 1] = add
end

local function bar_action_block(node, ctx)
    if node.kind == "object" and entry(node, "request") and entry(request_of(node), "confirm") then
        fail("confirm supports row actions only; a bar or bottom button needs an anchor button, add it when a confirm from a button is needed")
    end
    if node.kind == "object" and entry(node, "dismiss") then
        return "^{ [weakSelf.navigationController.presentingViewController dismissViewControllerAnimated:YES completion:nil]; }"
    end
    if node.kind == "path" and node.parts[1] == "delegate" then
        return delegate_block(node, ctx)
    end
    return action_block(node, ctx)
end

local function bar_title(node, ctx, what)
    if node.kind == "path" then
        return expression(node, ctx)
    end
    return localized(node, what, ctx)
end

local BAR_SIDES = {
    right = {single = "rightItem", several = "rightItems", variable = "rightBarItem", property = "rightBarItems", default_bold = "YES"},
    left = {single = "leftItem", several = "leftItems", variable = "leftBarItem", property = "leftBarItems"},
}

local function bar_item_lines(ctx, node, prop, default_bold, variable, body)
    if node.kind ~= "object" then
        fail(prop .. " takes an object")
    end
    local values = {}
    for _, item in ipairs(node.entries) do
        if not BAR_PROPS[item.key] then
            fail(prop .. " takes no " .. item.key)
        end
        values[item.key] = item.value
    end
    if not values.title and not values.onPress then
        if not values.busy or values.enabled or values.bold then
            fail(prop .. " needs title and onPress, or only busy, a spinner")
        end
        body[#body + 1] = "UGTableBarItem *" .. variable .. " = [UGTableBarItem barItem];"
        body[#body + 1] = variable .. ".busy = " .. bool_expression(values.busy, ctx, prop .. " busy") .. ";"
        if values.visible then
            body[#body + 1] = variable .. ".hidden = !(" .. bool_expression(values.visible, ctx, prop .. " visible") .. ");"
        end
        return
    end
    local title = values.title or fail(prop .. " needs title")
    local action = values.onPress or fail(prop .. " needs onPress")
    body[#body + 1] = "UGTableBarItem *" .. variable .. " = [UGTableBarItem barItem];"
    body[#body + 1] = variable .. ".title = " .. bar_title(title, ctx, prop .. " title") .. ";"
    body[#body + 1] = variable .. ".action = " .. bar_action_block(action, ctx) .. ";"
    if values.enabled then
        body[#body + 1] = variable .. ".enabled = " .. bool_expression(values.enabled, ctx, prop .. " enabled") .. ";"
    end
    local bold = default_bold
    if values.bold then
        if values.bold.kind == "bool" then
            bold = values.bold.value and "YES" or "NO"
        else
            bold = bool_expression(values.bold, ctx, prop .. " bold")
        end
    end
    if bold then
        body[#body + 1] = variable .. ".bold = " .. bold .. ";"
    end
    if values.busy then
        body[#body + 1] = variable .. ".busy = " .. bool_expression(values.busy, ctx, prop .. " busy") .. ";"
    end
    if values.visible then
        body[#body + 1] = variable .. ".hidden = !(" .. bool_expression(values.visible, ctx, prop .. " visible") .. ");"
    end
end

local function bar_side_lines(ctx, props, side, body)
    local single, several = props[side.single], props[side.several]
    if single and several then
        fail(side.single .. " and " .. side.several .. " are not both given")
    end
    if single then
        bar_item_lines(ctx, single, side.single, side.default_bold, side.variable, body)
        body[#body + 1] = "screen." .. side.property .. " = @[ " .. side.variable .. " ];"
        return
    end
    if not several then
        return
    end
    if several.kind ~= "array" or #several.items < 2 then
        fail(side.several .. " takes two or more bar items; one bar item is " .. side.single)
    end
    local variables = {}
    for index, item in ipairs(several.items) do
        local variable = side.variable .. index
        bar_item_lines(ctx, item, side.several, side.default_bold, variable, body)
        variables[index] = variable
    end
    body[#body + 1] = "screen." .. side.property .. " = @[ " .. table.concat(variables, ", ") .. " ];"
end

local function search_lines(ctx, node, body)
    if ctx.search_seen then
        fail("a Screen has one SearchBar")
    end
    ctx.search_seen = true
    local props = props_of(node, SEARCH_PROPS)
    if props.placeholder then
        body[#body + 1] = "screen.searchPlaceholder = " .. text_value(props.placeholder, ctx, "SearchBar placeholder") .. ";"
    end
    if props.status then
        body[#body + 1] = "screen.searchStatus = " .. text_value(props.status, ctx, "SearchBar status") .. ";"
    end
    if props.when then
        body[#body + 1] = "screen.searchHidden = !(" .. bool_expression(props.when, ctx, "SearchBar when") .. ");"
    end
    body[#body + 1] = "screen.searchChanged = " .. delegate_block(required(props, "onChangeText", "SearchBar"), ctx) .. ";"
    if props.onSubmit then
        body[#body + 1] = "screen.searchSubmitted = " .. delegate_block(props.onSubmit, ctx) .. ";"
    end
end

local function bottom_button_lines(ctx, node, body)
    if node.kind ~= "object" then
        fail("bottomButton takes an object")
    end
    local values = {}
    for _, item in ipairs(node.entries) do
        if not BOTTOM_BUTTON_PROPS[item.key] then
            fail("bottomButton takes no " .. item.key)
        end
        values[item.key] = item.value
    end
    local title = values.title or fail("bottomButton needs title")
    local action = values.onPress or fail("bottomButton needs onPress")
    body[#body + 1] = "screen.bottomButtonTitle = " .. (title.kind == "path" and expression(title, ctx) or localized(title, "bottomButton title", ctx)) .. ";"
    body[#body + 1] = "screen.bottomButtonAction = " .. bar_action_block(action, ctx) .. ";"
    if values.enabled then
        body[#body + 1] = "screen.bottomButtonEnabled = " .. bool_expression(values.enabled, ctx, "bottomButton enabled") .. ";"
    end
    if values.visible then
        body[#body + 1] = "screen.bottomButtonHidden = !" .. bool_expression(values.visible, ctx, "bottomButton visible") .. ";"
    end
    if values.destructive then
        body[#body + 1] = "screen.bottomButtonDestructive = " .. bool_expression(values.destructive, ctx, "bottomButton destructive") .. ";"
    end
    if values.positive then
        body[#body + 1] = "screen.bottomButtonPositive = " .. bool_expression(values.positive, ctx, "bottomButton positive") .. ";"
    end
end

local EMPTY_STATE_PROPS = {title = true, text = true, image = true, buttonTitle = true, onButtonPress = true}

local function empty_state_lines(ctx, node, body)
    if node.kind ~= "object" then
        fail("emptyState takes an object")
    end
    local values = {}
    for _, item in ipairs(node.entries) do
        if not EMPTY_STATE_PROPS[item.key] then
            fail("emptyState takes no " .. item.key)
        end
        values[item.key] = item.value
    end
    local function text_of(value, what)
        return value.kind == "path" and expression(value, ctx) or localized(value, what, ctx)
    end
    local title = values.title or fail("emptyState needs title")
    body[#body + 1] = "screen.emptyTitle = " .. text_of(title, "emptyState title") .. ";"
    if values.text then
        body[#body + 1] = "screen.emptyText = " .. text_of(values.text, "emptyState text") .. ";"
    end
    if values.image then
        local image = values.image
        if image.kind ~= "path" or image.parts[1] ~= "dto" or #image.parts ~= 2 or ctx.content[image.parts[2]] ~= "object" then
            fail("emptyState image is an object field of the contract, dto.<field>")
        end
        body[#body + 1] = "screen.emptyImage = (UIImage *)" .. expression(image, ctx) .. ";"
    end
    if values.buttonTitle or values.onButtonPress then
        if not values.buttonTitle or not values.onButtonPress then
            fail("emptyState buttonTitle and onButtonPress go together")
        end
        body[#body + 1] = "screen.emptyButtonTitle = " .. text_of(values.buttonTitle, "emptyState buttonTitle") .. ";"
        body[#body + 1] = "screen.emptyButtonAction = " .. bar_action_block(values.onButtonPress, ctx) .. ";"
    end
end

local function segmented_lines(ctx, node, body)
    if ctx.segmented_seen then
        fail("a Screen has one Segmented")
    end
    ctx.segmented_seen = true
    local props = props_of(node, SEGMENTED_PROPS)
    local items = required(props, "items", "Segmented")
    if items.kind ~= "path" or items.parts[1] ~= "dto" or #items.parts ~= 2 or (ctx.content[items.parts[2]] ~= "object" and ctx.content[items.parts[2]] ~= "texts") then
        fail("Segmented items is an object or texts field of the contract, dto.<field>")
    end
    local selected = required(props, "selected", "Segmented")
    if selected.kind ~= "path" or selected.parts[1] ~= "dto" or #selected.parts ~= 2 or ctx.content[selected.parts[2]] ~= "int" then
        fail("Segmented selected is an int field of the contract, dto.<field>")
    end
    body[#body + 1] = "screen.segmentedTitles = " .. expression(items, ctx) .. ";"
    body[#body + 1] = "screen.segmentedSelected = " .. expression(selected, ctx) .. ";"
    body[#body + 1] = "screen.segmentedAction = " .. delegate_block(required(props, "onChange", "Segmented"), ctx) .. ";"
    local placement = required(props, "placement", "Segmented").value
    if placement == "bar" then
        local background = required(props, "background", "Segmented")
        if background.kind ~= "string" or not SEGMENTED_BACKGROUNDS[background.value] then
            fail("a bar Segmented background is plate, list or scope")
        end
        local inset = required(props, "inset", "Segmented")
        if inset.kind ~= "number" or inset.value < 0 then
            fail("a bar Segmented inset is zero points or more")
        end
        body[#body + 1] = "screen.segmentedInBar = YES;"
        if props.edge then
            if props.edge.kind ~= "string" or (props.edge.value ~= "top" and props.edge.value ~= "bottom") then
                fail("a bar Segmented edge is top or bottom")
            end
            if props.edge.value == "bottom" then
                body[#body + 1] = "screen.segmentedAtBottom = YES;"
            end
        end
        body[#body + 1] = "screen.segmentedBarBackground = " .. SEGMENTED_BACKGROUNDS[background.value] .. ";"
        body[#body + 1] = "screen.segmentedBarInset = " .. string.format("%.10g", inset.value) .. ";"
        if props.shownAbove then
            local above = props.shownAbove
            if above.kind ~= "number" or above.value < 0 or above.value ~= math.floor(above.value) then
                fail("shownAbove is a whole number of segments, zero or more")
            end
            body[#body + 1] = "screen.segmentedShownAbove = " .. string.format("%d", above.value) .. ";"
        end
    elseif props.background or props.inset or props.shownAbove or props.edge then
        fail("background, inset, shownAbove and edge are for a bar Segmented")
    end
    if placement == "top" then
        body[#body + 1] = "screen.segmentedInTop = YES;"
    end
    body[#body + 1] = "screen.segmentedStyle = " .. SEGMENTED_STYLES[required(props, "style", "Segmented").value] .. ";"
    if props.divided then
        if props.divided.kind ~= "bool" or props.divided.value ~= true or required(props, "style", "Segmented").value ~= "scopePlates" then
            fail("divided is true, on scopePlates only")
        end
        body[#body + 1] = "screen.segmentedDivided = YES;"
    end
    if required(props, "touch", "Segmented").value == "down" then
        body[#body + 1] = "screen.segmentedTouchDown = YES;"
    end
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
    local copied = props.copied and text_value(props.copied, ctx, "Screen copied") or "nil"
    body[#body + 1] = "UGTableScreen *screen = [UGTableScreen screenWithTitle:" .. title .. " copiedText:" .. copied .. " fidelity:" .. fidelity .. "];"
    if props.revealsChecked then
        if props.revealsChecked.kind ~= "bool" or props.revealsChecked.value ~= true then
            fail("revealsChecked is true or not given")
        end
        body[#body + 1] = "screen.revealsChecked = YES;"
    end
    if props.background then
        if props.background.kind ~= "string" or props.background.value ~= "clear" then
            fail("background is clear")
        end
        body[#body + 1] = "screen.background = [UIColor clearColor];"
    end
    if props.rebuildsOnWidthChange then
        if props.rebuildsOnWidthChange.kind ~= "bool" or props.rebuildsOnWidthChange.value ~= true then
            fail("rebuildsOnWidthChange is true or not given")
        end
        body[#body + 1] = "screen.rebuildsOnWidthChange = YES;"
    end
    bar_side_lines(ctx, props, BAR_SIDES.left, body)
    bar_side_lines(ctx, props, BAR_SIDES.right, body)
    local screen_bar, screen_header, screen_viewer = nil, nil, nil
    for _, child in ipairs(root.children) do
        if child.name == "Bar" then
            if screen_bar then
                fail("a Screen takes one Bar")
            end
            screen_bar = child
        elseif header_plugin(ctx, child) then
            if screen_header then
                fail("a Screen takes one table header element")
            end
            screen_header = child
        elseif child.name == "PhotoViewer" then
            if screen_viewer then
                fail("a Screen takes one PhotoViewer")
            end
            screen_viewer = child
            ctx.uses_photo_viewer = true
        end
    end
    if screen_viewer then
        local opened = false
        if screen_header then
            local plugin = header_plugin(ctx, screen_header)
            for _, attribute in ipairs(screen_header.attributes) do
                local rule = plugin.events[attribute.name]
                if rule and rule.presents == "photoViewer" then
                    opened = true
                end
            end
        end
        if not opened then
            fail("a PhotoViewer needs a table header element with an event that presents it")
        end
    end
    local header_forms = (props.tableHeader and 1 or 0) + (screen_bar and 1 or 0) + (screen_picker and 1 or 0) + (screen_header and 1 or 0)
    if header_forms > 1 then
        fail("a Screen takes one tableHeader, Bar or table header element, not several")
    end
    if props.tableHeader then
        body[#body + 1] = "screen.tableHeaderSlotData = " .. slot_call(ctx, props.tableHeader, "tableHeader", "height") .. ";"
        body[#body + 1] = "screen.tableHeaderSlotHeight = " .. slot_height(props.tableHeader, "tableHeader", ctx) .. ";"
    end
    if props.tableFooter then
        if props.footerHeight then
            fail("a Screen takes a tableFooter or a footerHeight, not both")
        end
        body[#body + 1] = "screen.tableFooterSlotData = " .. slot_call(ctx, props.tableFooter, "tableFooter", "height") .. ";"
        body[#body + 1] = "screen.tableFooterSlotHeight = " .. slot_height(props.tableFooter, "tableFooter", ctx) .. ";"
    end
    if props.footerHeight then
        local height = props.footerHeight
        if height.kind == "path" then
            local field = height.parts[1] == "dto" and #height.parts == 2 and height.parts[2]
            if not field or not ({int = true, int64 = true, double = true})[ctx.content[field]] then
                fail("footerHeight is a number field of the contract, dto.<field>")
            end
            body[#body + 1] = "screen.tableFooterHeight = (CGFloat)" .. expression(height, ctx) .. ";"
        else
            body[#body + 1] = "screen.tableFooterHeight = " .. number_expression(height, "footerHeight") .. ";"
        end
    end
    if screen_bar then
        bar_lines(ctx, screen_bar, "screen.tableHeaderSlot", body)
    end
    if screen_header then
        plugin_header_lines(ctx, screen_header, header_plugin(ctx, screen_header), body)
    end
    if screen_viewer then
        photo_viewer_lines(ctx, screen_viewer, body)
    end
    for _, flag in ipairs({"editable", "editableLeft", "closesWithDone"}) do
        if props[flag] then
            if props[flag].kind ~= "bool" or props[flag].value ~= true then
                fail(flag .. " is true or not given")
            end
            body[#body + 1] = "screen." .. flag .. " = YES;"
        end
    end
    if props.editableEnabled then
        if not props.editable then
            fail("editableEnabled needs editable, the Edit button it enables")
        end
        body[#body + 1] = "screen.editableDisabled = !(" .. bool_expression(props.editableEnabled, ctx, "editableEnabled") .. ");"
    end
    if props.bottomButton then
        bottom_button_lines(ctx, props.bottomButton, body)
    end
    if ctx.load then
        body[#body + 1] = "screen.loadFailed = self.loadFailed;"
        body[#body + 1] = "screen.loadFailedText = self.loadErrorText;"
        body[#body + 1] = "screen.loadRetryAction = ^{ [weakSelf loadContent]; };"
    end
    if props.emptyState then
        empty_state_lines(ctx, props.emptyState, body)
    end
    if props.onRefresh then
        body[#body + 1] = "screen.refreshAction = " .. delegate_block(props.onRefresh, ctx) .. ";"
    end
    if props.onEditingEnd then
        body[#body + 1] = "screen.editingEnded = " .. delegate_block(props.onEditingEnd, ctx) .. ";"
    end
    if props.busy then
        body[#body + 1] = "screen.busy = " .. expression(props.busy, ctx) .. ";"
    end
    if props.indexTitles then
        local titles = props.indexTitles
        if titles.kind ~= "path" or titles.parts[1] ~= "dto" or #titles.parts ~= 2 or ctx.content[titles.parts[2]] ~= "texts" then
            fail("indexTitles is a texts field of the contract, dto.<field>")
        end
        body[#body + 1] = "screen.sectionIndexTitles = " .. expression(titles, ctx) .. ";"
    end
    local sections = {}
    for _, child in ipairs(root.children) do
        if child.name == "SearchBar" then
            search_lines(ctx, child, body)
        elseif child.name == "Segmented" then
            segmented_lines(ctx, child, body)
        elseif child.name ~= "Bar" and not header_plugin(ctx, child) and child.name ~= "PhotoViewer" then
            sections[#sections + 1] = child
        end
    end
    for index, section in ipairs(sections) do
        if section.name == "SectionList" then
            sectionlist_lines(ctx, section, body)
        else
            section_lines(ctx, section, index, body)
        end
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
    for _, key in ipairs(table.keys(guard)) do
        local value = guard[key]
        model[key] = value
    end
    return render.fragment("method_save", model)
end

local function load_method(ctx)
    local load = ctx.contract.load or {}
    if load.failed then
        fail("a load has no failure toast: a failed load shows the screen's failure state")
    end
    return render.fragment("method_load", {name = ctx.name, load_name = ctx.load.name})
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
    local text = render.file("content.h", {name = ctx.name, properties = properties})
    if #properties == 0 then
        text = text:gsub("\n\n\n@end", "\n\n@end")
    end
    return text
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

local function request_parts(name, payload, titled)
    local completion = titled and REQUEST_RESULT_COMPLETION or REQUEST_COMPLETION
    if payload == "bool" then
        return {{label = name, type = "BOOL", name = "value"}, completion}
    elseif payload == "string" then
        return {{label = name, type = "NSString *", name = "value"}, completion}
    end
    return {{label = name .. "WithCompletion", type = completion.type, name = completion.name}}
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
        elseif bridge.kind == "sheet" then
            if #bridge.args == 0 then
                members[#members + 1] = "- (void)" .. selector({{label = bridge.name .. "WithCompletion", type = SHEET_COMPLETION.type, name = SHEET_COMPLETION.name}}) .. ";"
            else
                members[#members + 1] = "- (void)" .. selector(ctx.parts(bridge.name, bridge.args, SHEET_COMPLETION)) .. ";"
            end
        end
    end
    for _, name in ipairs(sorted_keys(ctx.report.delegates)) do
        local delegate = ctx.report.delegates[name]
        local payload = delegate.payload
        if delegate.request then
            members[#members + 1] = "- (void)" .. selector(request_parts(name, payload, delegate.request == "result")) .. ";"
        elseif payload == "none" then
            members[#members + 1] = "- (void)" .. name .. ";"
        elseif payload_parts(name, payload) then
            members[#members + 1] = "- (void)" .. selector(payload_parts(name, payload)) .. ";"
        elseif payload == "result" then
            members[#members + 1] = "- (void)" .. selector(result_parts(ctx, name, delegate.args)) .. ";"
        else
            fail("delegate." .. name .. " takes a " .. payload .. " payload, which the bridge does not carry")
        end
    end
    if ctx.selects then
        members[#members + 1] = "- (void)" .. selector({{label = "selectItem", type = "id<" .. ctx.name .. "Item>", name = "item"}}) .. ";"
    end
    if ctx.toggles then
        members[#members + 1] = "- (void)toggleItem:(id<" .. ctx.name .. "Item>)item on:(BOOL)on;"
    end
    if ctx.changes then
        members[#members + 1] = "- (void)changeItem:(id<" .. ctx.name .. "Item>)item value:(NSInteger)value;"
    end
    if ctx.row_events then
        for _, name in ipairs(sorted_keys(ctx.row_events)) do
            local parts = {{label = name, type = "id<" .. ctx.name .. "Item>", name = "item"}}
            for _, part in ipairs(payload_parts("value", ctx.row_events[name])) do
                parts[#parts + 1] = part
            end
            members[#members + 1] = "- (void)" .. selector(parts) .. ";"
        end
    end
    if ctx.text_changes then
        members[#members + 1] = "- (void)changeItem:(id<" .. ctx.name .. "Item>)item text:(NSString *)text;"
    end
    if ctx.marks then
        members[#members + 1] = "- (void)markItem:(id<" .. ctx.name .. "Item>)item;"
    end
    if ctx.focuses then
        members[#members + 1] = "- (void)focusItem:(id<" .. ctx.name .. "Item>)item;"
    end
    if ctx.dismissals then
        members[#members + 1] = "- (void)dismissItem:(id<" .. ctx.name .. "Item>)item;"
    end
    if ctx.accessories then
        members[#members + 1] = "- (void)accessoryItem:(id<" .. ctx.name .. "Item>)item atIndexPath:(NSIndexPath *)indexPath;"
    end
    if ctx.long_presses then
        members[#members + 1] = "- (void)longPressItem:(id<" .. ctx.name .. "Item>)item;"
    end
    if ctx.displays then
        members[#members + 1] = "- (void)displayItem:(id<" .. ctx.name .. "Item>)item;"
        members[#members + 1] = "- (void)endDisplayItem:(id<" .. ctx.name .. "Item>)item;"
    end
    if ctx.row_removals then
        members[#members + 1] = "- (void)removeItem:(id<" .. ctx.name .. "Item>)item;"
    end
    return members
end

local function bridge_file(ctx)
    local item_properties = {}
    for _, field in ipairs(sorted_keys(ctx.report.item)) do
        local ctype = ctx.report.item[field]
        item_properties[#item_properties + 1] = {attribute = attribute_of(ctype), declaration = declaration(ctype, field)}
    end
    local has_image_delegate = false
    for _, delegate in pairs(ctx.report.delegates) do
        if delegate.payload == "image" then
            has_image_delegate = true
            break
        end
    end
    return render.file("bridge.h", {
        name = ctx.name,
        has_items = #item_properties > 0,
        item_properties = item_properties,
        item_selected = ctx.item_selected == true,
        has_image_delegate = has_image_delegate,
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
    for _, class in ipairs(sorted_keys(ctx.component_classes or {})) do
        classes[#classes + 1] = class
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
        has_format = ctx.uses_format == true,
        has_option = ctx.uses_option == true,
        has_bar = ctx.uses_bar == true,
        has_photo_viewer = ctx.uses_photo_viewer == true,
        navigation_classes = classes,
        has_save = ctx.save ~= nil,
        open_names = open_names,
        has_picks = ctx.picks == true,
        table_style = ctx.plain_when and ("(bridge != nil && [bridge " .. ctx.plain_when .. "]) ? UGTableStylePlain : " .. TABLE_STYLES[ctx.table_style]) or TABLE_STYLES[ctx.table_style],
        methods = methods,
    })
end

local function member_call(member)
    local returns, rest = member:match("^%- (%b())(.-);$")
    local parts = {}
    for label, name in rest:gmatch("([%w_]+):%b()([%w_]+)") do
        parts[#parts + 1] = label .. ":" .. name
    end
    local call = #parts > 0 and table.concat(parts, " ") or rest
    local head = member:sub(1, -2)
    local body = (returns == "(void)" and "" or "return ") .. "[self.handler " .. call .. "];"
    return head .. " {\n\t" .. body .. "\n}"
end

local function models_files(ctx, properties, model_classes, imports)
    local data = {name = ctx.name, properties = properties, model_classes = model_classes, imports = imports}
    return render.file("models.h", data), render.file("models.m", data)
end

local function list_files(ctx)
    local list = ctx.contract.list
    local item_properties = {}
    local assignments = {}
    local has_position = false
    if ctx.item_selected then
        item_properties[#item_properties + 1] = {attribute = "assign", declaration = "BOOL selected"}
        assignments[#assignments + 1] = "item.selected = [self.handler isSelectedModel:model];"
    end
    for _, field in ipairs(sorted_keys(ctx.report.item)) do
        local ctype = ctx.report.item[field]
        item_properties[#item_properties + 1] = {attribute = attribute_of(ctype), declaration = declaration(ctype, field)}
        local source = list.fields[field]
        if source.position then
            has_position = true
            assignments[#assignments + 1] = "item." .. field .. " = (" .. type_of(ctype) .. ")position;"
        else
            local from = type(source.from) == "string" and {source.from} or source.from
            local arguments = {}
            for _, key in ipairs(from) do
                if key == "self" then
                    arguments[#arguments + 1] = "model"
                else
                    arguments[#arguments + 1] = list.access == "dictionary" and ('model[@"' .. key .. '"]') or ("model." .. key)
                end
            end
            local expression = source.via and (source.via .. "(" .. table.concat(arguments, ", ") .. ")") or arguments[1]
            assignments[#assignments + 1] = "item." .. field .. " = " .. expression .. ";"
        end
    end
    local handler_members = {"- (void)loadModelsWithCompletion:(void (^)(" .. ctx.name .. "Models *container, NSError *error))completion;"}
    if ctx.selects then
        handler_members[#handler_members + 1] = "- (void)selectModel:(" .. list.model .. " *)model;"
    end
    if ctx.item_selected then
        handler_members[#handler_members + 1] = "- (BOOL)isSelectedModel:(" .. list.model .. " *)model;"
    end
    if ctx.toggles then
        handler_members[#handler_members + 1] = "- (void)setModel:(" .. list.model .. " *)model on:(BOOL)on;"
    end
    if ctx.changes then
        handler_members[#handler_members + 1] = "- (void)changeModel:(" .. list.model .. " *)model value:(NSInteger)value;"
    end
    if ctx.text_changes then
        handler_members[#handler_members + 1] = "- (void)changeModel:(" .. list.model .. " *)model text:(NSString *)text;"
    end
    if ctx.marks then
        handler_members[#handler_members + 1] = "- (void)markModel:(" .. list.model .. " *)model;"
    end
    if ctx.focuses then
        handler_members[#handler_members + 1] = "- (void)focusModel:(" .. list.model .. " *)model;"
    end
    if ctx.dismissals then
        handler_members[#handler_members + 1] = "- (void)dismissModel:(" .. list.model .. " *)model;"
    end
    if ctx.accessories then
        handler_members[#handler_members + 1] = "- (void)accessoryModel:(" .. list.model .. " *)model atIndexPath:(NSIndexPath *)indexPath;"
    end
    if ctx.long_presses then
        handler_members[#handler_members + 1] = "- (void)longPressModel:(" .. list.model .. " *)model;"
    end
    if ctx.displays then
        handler_members[#handler_members + 1] = "- (void)displayModel:(" .. list.model .. " *)model;"
        handler_members[#handler_members + 1] = "- (void)endDisplayModel:(" .. list.model .. " *)model;"
    end
    if ctx.row_removals then
        handler_members[#handler_members + 1] = "- (void)removeModel:(" .. list.model .. " *)model;"
    end
    local forwards = {}
    for _, member in ipairs(bridge_members(ctx)) do
        local first = member:match("^%- %b()([%w_]+)")
        if first ~= "content" and first ~= ctx.load.name and first ~= "selectItem" and first ~= "toggleItem" and first ~= "changeItem" and first ~= "accessoryItem" and first ~= "longPressItem" and first ~= "displayItem" and first ~= "endDisplayItem" and first ~= "removeItem" and first ~= "markItem" and first ~= "focusItem" and first ~= "dismissItem" then
            handler_members[#handler_members + 1] = member
            forwards[#forwards + 1] = member_call(member)
        end
    end
    local data = {
        name = ctx.name,
        model = list.model,
        item_properties = item_properties,
        handler_members = handler_members,
        imports = list.imports or {},
        assignments = assignments,
        items = list.items,
        has_loading = list.loading ~= nil,
        loading = list.loading or "",
        has_failed = list.failed ~= nil,
        failed = list.failed or "",
        has_position = has_position,
        selects = ctx.selects == true,
        toggles = ctx.toggles == true,
        changes = ctx.changes == true,
        text_changes = ctx.text_changes == true,
        marks = ctx.marks == true,
        focuses = ctx.focuses == true,
        dismissals = ctx.dismissals == true,
        accessories = ctx.accessories == true,
        long_presses = ctx.long_presses == true,
        displays = ctx.displays == true,
        row_removals = ctx.row_removals == true,
        forwards = forwards,
    }
    local models_h, models_m = models_files(ctx, {{name = "models", Name = "Models", model = list.model}}, {list.model}, list.imports or {})
    return render.file("list_bridge.h", data), render.file("list_bridge.m", data), models_h, models_m
end

local function lists_files(ctx)
    local lists = ctx.contract.lists
    local names = sorted_keys(lists)
    local item_properties = {}
    if ctx.item_selected then
        item_properties[#item_properties + 1] = {attribute = "assign", declaration = "BOOL selected"}
    end
    for _, field in ipairs(sorted_keys(ctx.report.item)) do
        local ctype = ctx.report.item[field]
        item_properties[#item_properties + 1] = {attribute = attribute_of(ctype), declaration = declaration(ctype, field)}
    end
    local handler_members = {"- (void)loadModelsWithCompletion:(void (^)(" .. ctx.name .. "Models *container, NSError *error))completion;"}
    local model_classes, seen_classes = {}, {}
    local model_properties, model_assignments, content_blocks = {}, {}, {}
    local container_properties = {}
    local select_dispatch, toggle_dispatch, accessory_dispatch, long_press_dispatch, remove_dispatch = {}, {}, {}, {}, {}
    local display_dispatch, end_display_dispatch, change_dispatch, text_change_dispatch, mark_dispatch, focus_dispatch, dismiss_dispatch = {}, {}, {}, {}, {}, {}, {}
    local imports, seen_imports = {}, {}
    local loading, failed = "", ""
    for index, name in ipairs(names) do
        local list = lists[name]
        local label = cap(name)
        if not seen_classes[list.model] then
            seen_classes[list.model] = true
            model_classes[#model_classes + 1] = list.model
        end
        for _, header in ipairs(list.imports or {}) do
            if not seen_imports[header] then
                seen_imports[header] = true
                imports[#imports + 1] = header
            end
        end
        loading = list.loading or loading
        failed = list.failed or failed
        model_properties[#model_properties + 1] = "@property (nonatomic, copy) NSArray *" .. name .. "Models;"
        model_assignments[#model_assignments + 1] = "strongSelf." .. name .. "Models = error ? nil : container." .. name .. ";"
        container_properties[#container_properties + 1] = {name = name, Name = label, model = list.model}
        local has_position = false
        local assignments = {}
        if ctx.item_selected then
            assignments[#assignments + 1] = "item.selected = [self.handler isSelected" .. label .. "Model:model];"
        end
        for _, field in ipairs(sorted_keys(ctx.report.item)) do
            local ctype = ctx.report.item[field]
            local source = list.fields[field]
            if source.position then
                has_position = true
                assignments[#assignments + 1] = "item." .. field .. " = (" .. type_of(ctype) .. ")position;"
            else
                local from = type(source.from) == "string" and {source.from} or source.from
                local arguments = {}
                for _, key in ipairs(from) do
                    if key == "self" then
                        arguments[#arguments + 1] = "model"
                    else
                        arguments[#arguments + 1] = list.access == "dictionary" and ('model[@"' .. key .. '"]') or ("model." .. key)
                    end
                end
                local expression = source.via and (source.via .. "(" .. table.concat(arguments, ", ") .. ")") or arguments[1]
                assignments[#assignments + 1] = "item." .. field .. " = " .. expression .. ";"
            end
        end
        local block = {"\t{", "\t\tNSMutableArray *items = [NSMutableArray arrayWithCapacity:self." .. name .. "Models.count];"}
        if has_position then
            block[#block + 1] = "\t\tNSUInteger position = 0;"
        end
        block[#block + 1] = "\t\tfor (" .. list.model .. " *model in self." .. name .. "Models) {"
        block[#block + 1] = "\t\t\t" .. ctx.name .. "ListItem *item = [[" .. ctx.name .. "ListItem alloc] init];"
        block[#block + 1] = "\t\t\titem.model = model;"
        block[#block + 1] = "\t\t\titem.listIndex = " .. (index - 1) .. ";"
        for _, assignment in ipairs(assignments) do
            block[#block + 1] = "\t\t\t" .. assignment
        end
        block[#block + 1] = "\t\t\t[items addObject:item];"
        if has_position then
            block[#block + 1] = "\t\t\tposition++;"
        end
        block[#block + 1] = "\t\t}"
        block[#block + 1] = "\t\tcontent." .. name .. " = items;"
        block[#block + 1] = "\t}"
        content_blocks[#content_blocks + 1] = table.concat(block, "\n")
        local branch = index == 1 and "if" or "else if"
        if listed(ctx, "selects", name) then
            handler_members[#handler_members + 1] = "- (void)select" .. label .. "Model:(" .. list.model .. " *)model;"
            select_dispatch[#select_dispatch + 1] = "\t" .. (#select_dispatch == 0 and "if" or "else if") .. " (listItem.listIndex == " .. (index - 1) .. ")\n\t\t[self.handler select" .. label .. "Model:(" .. list.model .. " *)listItem.model];"
        end
        if ctx.item_selected then
            handler_members[#handler_members + 1] = "- (BOOL)isSelected" .. label .. "Model:(" .. list.model .. " *)model;"
        end
        if listed(ctx, "row_removals", name) then
            handler_members[#handler_members + 1] = "- (void)remove" .. label .. "Model:(" .. list.model .. " *)model;"
            remove_dispatch[#remove_dispatch + 1] = "\t" .. (#remove_dispatch == 0 and "if" or "else if") .. " (listItem.listIndex == " .. (index - 1) .. ")\n\t\t[self.handler remove" .. label .. "Model:(" .. list.model .. " *)listItem.model];"
        end
        if listed(ctx, "long_presses", name) then
            handler_members[#handler_members + 1] = "- (void)longPress" .. label .. "Model:(" .. list.model .. " *)model;"
            long_press_dispatch[#long_press_dispatch + 1] = "\t" .. (#long_press_dispatch == 0 and "if" or "else if") .. " (listItem.listIndex == " .. (index - 1) .. ")\n\t\t[self.handler longPress" .. label .. "Model:(" .. list.model .. " *)listItem.model];"
        end
        if listed(ctx, "displays", name) then
            handler_members[#handler_members + 1] = "- (void)display" .. label .. "Model:(" .. list.model .. " *)model;"
            handler_members[#handler_members + 1] = "- (void)endDisplay" .. label .. "Model:(" .. list.model .. " *)model;"
            display_dispatch[#display_dispatch + 1] = "\t" .. (#display_dispatch == 0 and "if" or "else if") .. " (listItem.listIndex == " .. (index - 1) .. ")\n\t\t[self.handler display" .. label .. "Model:(" .. list.model .. " *)listItem.model];"
            end_display_dispatch[#end_display_dispatch + 1] = "\t" .. (#end_display_dispatch == 0 and "if" or "else if") .. " (listItem.listIndex == " .. (index - 1) .. ")\n\t\t[self.handler endDisplay" .. label .. "Model:(" .. list.model .. " *)listItem.model];"
        end
        if listed(ctx, "accessories", name) then
            handler_members[#handler_members + 1] = "- (void)accessory" .. label .. "Model:(" .. list.model .. " *)model atIndexPath:(NSIndexPath *)indexPath;"
            accessory_dispatch[#accessory_dispatch + 1] = "\t" .. (#accessory_dispatch == 0 and "if" or "else if") .. " (listItem.listIndex == " .. (index - 1) .. ")\n\t\t[self.handler accessory" .. label .. "Model:(" .. list.model .. " *)listItem.model atIndexPath:indexPath];"
        end
        if listed(ctx, "changes", name) then
            handler_members[#handler_members + 1] = "- (void)change" .. label .. "Model:(" .. list.model .. " *)model value:(NSInteger)value;"
            change_dispatch[#change_dispatch + 1] = "\t" .. (#change_dispatch == 0 and "if" or "else if") .. " (listItem.listIndex == " .. (index - 1) .. ")\n\t\t[self.handler change" .. label .. "Model:(" .. list.model .. " *)listItem.model value:value];"
        end
        if listed(ctx, "text_changes", name) then
            handler_members[#handler_members + 1] = "- (void)change" .. label .. "Model:(" .. list.model .. " *)model text:(NSString *)text;"
            text_change_dispatch[#text_change_dispatch + 1] = "\t" .. (#text_change_dispatch == 0 and "if" or "else if") .. " (listItem.listIndex == " .. (index - 1) .. ")\n\t\t[self.handler change" .. label .. "Model:(" .. list.model .. " *)listItem.model text:text];"
        end
        if listed(ctx, "marks", name) then
            handler_members[#handler_members + 1] = "- (void)mark" .. label .. "Model:(" .. list.model .. " *)model;"
            mark_dispatch[#mark_dispatch + 1] = "\t" .. (#mark_dispatch == 0 and "if" or "else if") .. " (listItem.listIndex == " .. (index - 1) .. ")\n\t\t[self.handler mark" .. label .. "Model:(" .. list.model .. " *)listItem.model];"
        end
        if listed(ctx, "focuses", name) then
            handler_members[#handler_members + 1] = "- (void)focus" .. label .. "Model:(" .. list.model .. " *)model;"
            focus_dispatch[#focus_dispatch + 1] = "\t" .. (#focus_dispatch == 0 and "if" or "else if") .. " (listItem.listIndex == " .. (index - 1) .. ")\n\t\t[self.handler focus" .. label .. "Model:(" .. list.model .. " *)listItem.model];"
        end
        if listed(ctx, "dismissals", name) then
            handler_members[#handler_members + 1] = "- (void)dismiss" .. label .. "Model:(" .. list.model .. " *)model;"
            dismiss_dispatch[#dismiss_dispatch + 1] = "\t" .. (#dismiss_dispatch == 0 and "if" or "else if") .. " (listItem.listIndex == " .. (index - 1) .. ")\n\t\t[self.handler dismiss" .. label .. "Model:(" .. list.model .. " *)listItem.model];"
        end
        if listed(ctx, "toggles", name) then
            handler_members[#handler_members + 1] = "- (void)set" .. label .. "Model:(" .. list.model .. " *)model on:(BOOL)on;"
            toggle_dispatch[#toggle_dispatch + 1] = "\t" .. (#toggle_dispatch == 0 and "if" or "else if") .. " (listItem.listIndex == " .. (index - 1) .. ")\n\t\t[self.handler set" .. label .. "Model:(" .. list.model .. " *)listItem.model on:on];"
        end
    end
    local forwards = {}
    for _, member in ipairs(bridge_members(ctx)) do
        local first = member:match("^%- %b()([%w_]+)")
        if first ~= "content" and first ~= ctx.load.name and first ~= "selectItem" and first ~= "toggleItem" and first ~= "changeItem" and first ~= "accessoryItem" and first ~= "longPressItem" and first ~= "displayItem" and first ~= "endDisplayItem" and first ~= "removeItem" and first ~= "markItem" and first ~= "focusItem" and first ~= "dismissItem" then
            handler_members[#handler_members + 1] = member
            forwards[#forwards + 1] = member_call(member)
        end
    end
    local data = {
        name = ctx.name,
        model_classes = model_classes,
        handler_members = handler_members,
        item_properties = item_properties,
        model_properties = model_properties,
        model_assignments = model_assignments,
        content_blocks = content_blocks,
        imports = imports,
        has_loading = loading ~= "",
        loading = loading,
        has_failed = failed ~= "",
        failed = failed,
        selects = ctx.selects == true,
        select_dispatch = select_dispatch,
        toggles = ctx.toggles == true,
        toggle_dispatch = toggle_dispatch,
        changes = ctx.changes == true,
        change_dispatch = change_dispatch,
        text_changes = ctx.text_changes == true,
        text_change_dispatch = text_change_dispatch,
        marks = ctx.marks == true,
        mark_dispatch = mark_dispatch,
        focuses = ctx.focuses == true,
        dismissals = ctx.dismissals == true,
        focus_dispatch = focus_dispatch,
        dismiss_dispatch = dismiss_dispatch,
        accessories = ctx.accessories == true,
        accessory_dispatch = accessory_dispatch,
        long_presses = ctx.long_presses == true,
        long_press_dispatch = long_press_dispatch,
        displays = ctx.displays == true,
        display_dispatch = display_dispatch,
        end_display_dispatch = end_display_dispatch,
        row_removals = ctx.row_removals == true,
        remove_dispatch = remove_dispatch,
        forwards = forwards,
    }
    local models_h, models_m = models_files(ctx, container_properties, model_classes, imports)
    return render.file("list_multi_bridge.h", data), render.file("list_multi_bridge.m", data), models_h, models_m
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
        sheets = {},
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
        elseif bridge.kind == "sheet" then
            ctx.sheets[bridge.field] = bridge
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
    local plain_when = props_of(module.root, SCREEN_PROPS).plainWhen
    if plain_when then
        local field = plain_when.kind == "path" and plain_when.parts[1] == "dto" and #plain_when.parts == 2 and plain_when.parts[2]
        local source = field and ctx.derived_bridge[field]
        if not source or ctx.content[field] ~= "bool" or #source.args ~= 0 then
            fail("plainWhen names a derived bool field of the contract with no args, dto.<field>")
        end
        ctx.plain_when = source.name
    end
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
    if ctx.contract.list then
        files[ctx.name .. "ListBridge.h"], files[ctx.name .. "ListBridge.m"], files[ctx.name .. "Models.h"], files[ctx.name .. "Models.m"] = list_files(ctx)
    elseif ctx.contract.lists then
        files[ctx.name .. "ListBridge.h"], files[ctx.name .. "ListBridge.m"], files[ctx.name .. "Models.h"], files[ctx.name .. "Models.m"] = lists_files(ctx)
    end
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
    for _, key in ipairs(table.keys(mappings)) do
        local value = mappings[key]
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
    local catalog, plugins = registry.catalog_with(checker.load_catalog(catalog_path), settings.plugins_file)
    local options = {fidelity = settings.fidelity, plugins = plugins}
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
    local written_by = {}
    for _, spec in ipairs(specs) do
        local stem = (path.basename(spec):gsub("%.tsx$", ""))
        local module = reader.parse_module(io.readfile(spec), spec)
        local report = checker.check_module(module, catalog, spec)
        local name = screen_name(stem, settings.nameMappings)
        local files = emit(module, report, name, options)
        for file_name, content in pairs(files) do
            if written_by[file_name] then
                fail("screens " .. written_by[file_name] .. " and " .. stem .. " both generate " .. file_name .. "; rename one of them")
            end
            written_by[file_name] = stem
            write_if_changed(path.join(settings.output_dir, copy.rewrite_name(file_name, settings.prefix)), copy.rewrite_text(content, settings.prefix))
        end
    end
end
