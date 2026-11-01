local reader = import("spec.reader", {rootdir = path.join(os.scriptdir(), "..")})
local plain = reader.plain
local sorted_keys = reader.sorted_keys

local TYPES = {text = "NSString *", bool = "BOOL", int = "NSInteger", int64 = "long long", double = "double", object = "id"}
local TABLE_STYLES = {grouped = "UGTableStyleGrouped", plain = "UGTableStylePlain"}
local FIDELITY_WORDS = {
    separator = {system = true, grouped = true, none = true},
    alignment = {system = true, leading = true},
    link_highlight = {system = true, white = true},
    appear = {keep = true, reload = true},
}
local SCREEN_PROPS = {title = true, fidelity = true, tableStyle = true, leftItem = true, rightItem = true}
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
        fail("fidelity '" .. node.value .. "' is not a preset in tokens/fidelity.lua")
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
        local action = event_block(required(props, "onPress", "Cell"), ctx)
        local row = "[UGTableRow actionRowWithIdentifier:" .. id .. " title:" .. title .. " enabled:YES action:" .. action .. "]"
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
    if props.leftItem then
        left_item_lines(ctx, props.leftItem, body)
    end
    if props.rightItem then
        right_item_lines(ctx, props.rightItem, body)
    end
    for index, section in ipairs(root.children) do
        section_lines(ctx, section, index, body)
    end
    body[#body + 1] = "return screen;"
    local lines = {"- (UGTableScreen *)buildScreen {", "\t" .. ctx.name .. "Content *content = [self.bridge content];"}
    for _, field in ipairs(sorted_keys(ctx.used_derived)) do
        local bridge = ctx.derived_bridge[field]
        local values = {}
        for index, arg in ipairs(bridge.args) do
            values[index] = "content." .. arg
        end
        lines[#lines + 1] = "\t" .. declaration(ctx.content[field], field) .. " = [self.bridge " .. ctx.message(bridge, values) .. "];"
    end
    lines[#lines + 1] = "\t__weak " .. ctx.name .. "Controller *weakSelf = self;"
    for _, line in ipairs(body) do
        lines[#lines + 1] = "\t" .. line
    end
    lines[#lines + 1] = "}"
    return table.concat(lines, "\n")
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
    local lines = {"- (void)save {", "\tif (self.saving)", "\t\treturn;", "\t[self.tableView endEditing:YES];", "\t" .. ctx.name .. "Content *content = [self.bridge content];"}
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
        local variable = "trimmed" .. cap(trimmed)
        lines[#lines + 1] = "\tNSString *" .. variable .. " = [content." .. trimmed .. " stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];"
        lines[#lines + 1] = "\tif (!" .. variable .. ".length && content." .. blank.flag .. ") {"
        lines[#lines + 1] = "\t\t[[UGTableKit environment] presentAlertText:" .. key_expression(save.guard.alert.key) .. "];"
        lines[#lines + 1] = "\t\treturn;"
        lines[#lines + 1] = "\t}"
    end
    lines[#lines + 1] = "\tself.saving = YES;"
    lines[#lines + 1] = "\t[self refreshScreen];"
    lines[#lines + 1] = "\t__weak " .. ctx.name .. "Controller *weakSelf = self;"
    local values = {}
    for index, arg in ipairs(ctx.save.args) do
        values[index] = arg == trimmed and ("trimmed" .. cap(arg)) or ("content." .. arg)
    end
    values[#values + 1] = "^(NSError *error) {\n"
        .. "\t\t__strong " .. ctx.name .. "Controller *strongSelf = weakSelf;\n"
        .. "\t\tif (!strongSelf)\n\t\t\treturn;\n"
        .. "\t\tstrongSelf.saving = NO;\n"
        .. "\t\t[strongSelf.screen finishRequestWithSuccess:error == nil successPolicy:" .. success_policy
        .. " failurePolicy:" .. failure_policy .. " errorText:(error == nil ? " .. success_text .. " : " .. failure_text .. ")];\n"
        .. "\t}"
    lines[#lines + 1] = "\t[self.bridge " .. ctx.message(ctx.save, values, COMPLETION) .. "];"
    lines[#lines + 1] = "}"
    return table.concat(lines, "\n")
end

local function load_method(ctx)
    local load = ctx.contract.load or {}
    local lines = {
        "- (void)loadContent {",
        "\t__weak " .. ctx.name .. "Controller *weakSelf = self;",
        "\t[self.bridge " .. ctx.load.name .. ":^(NSError *error) {",
        "\t\t__strong " .. ctx.name .. "Controller *strongSelf = weakSelf;",
        "\t\tif (!strongSelf)",
        "\t\t\treturn;",
        "\t\tif (error != nil) {",
        "\t\t\tstrongSelf.loadFailed = YES;",
        "\t\t\t[strongSelf refreshScreen];",
    }
    if load.failed then
        if not load.failed.toast or not load.failed.toast.key then
            fail("load failed is {toast: {key}}")
        end
        lines[#lines + 1] = "\t\t\t[[UGTableKit environment] presentToastText:" .. key_expression(load.failed.toast.key) .. " inView:strongSelf.navigationController.view];"
    end
    lines[#lines + 1] = "\t\t\treturn;"
    lines[#lines + 1] = "\t\t}"
    lines[#lines + 1] = "\t\tstrongSelf.loaded = YES;"
    lines[#lines + 1] = "\t\t[strongSelf refreshScreen];"
    lines[#lines + 1] = "\t}];"
    lines[#lines + 1] = "}"
    return table.concat(lines, "\n")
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
    local lines = {"- (void)open" .. cap(name) .. " {"}
    if #keywords > 0 then
        lines[#lines + 1] = "\t" .. ctx.name .. "Content *content = [self.bridge content];"
    end
    lines[#lines + 1] = "\t__weak " .. ctx.name .. "Controller *weakSelf = self;"
    local variable = lower(name)
    lines[#lines + 1] = "\t" .. target.class .. " *" .. variable .. " = [[" .. target.class .. " alloc] " .. (#keywords > 0 and table.concat(keywords, " ") or "init") .. "];"
    lines[#lines + 1] = "\t" .. variable .. "." .. target.result.selector .. " = ^(" .. table.concat(block_params, ", ") .. ") {"
    lines[#lines + 1] = "\t\t" .. result_message(bridge_name, target.result.args) .. ";"
    lines[#lines + 1] = "\t\t[weakSelf refreshScreen];"
    lines[#lines + 1] = "\t};"
    lines[#lines + 1] = "\t[self.navigationController pushViewController:" .. variable .. " animated:YES];"
    lines[#lines + 1] = "}"
    return table.concat(lines, "\n")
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
    local lines = {"#import <Foundation/Foundation.h>", "", "@interface " .. ctx.name .. "Content : NSObject", ""}
    for _, field in ipairs(content_fields(ctx)) do
        local ctype = ctx.content[field]
        lines[#lines + 1] = "@property (nonatomic, " .. attribute_of(ctype) .. ") " .. declaration(ctype, field) .. ";"
    end
    lines[#lines + 1] = ""
    lines[#lines + 1] = "@end"
    return table.concat(lines, "\n") .. "\n"
end

local function content_source(ctx)
    return '#import "' .. ctx.name .. 'Content.h"\n\n@implementation ' .. ctx.name .. "Content\n\n@end\n"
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

local function bridge_methods(ctx)
    local methods = {{kind = "content", returns = ctx.name .. "Content *", declaration = "content"}}
    for _, bridge in ipairs(ctx.report.bridges) do
        if bridge.kind == "load" then
            local parts = {{label = bridge.name, type = COMPLETION.type, name = COMPLETION.name}}
            methods[#methods + 1] = {kind = "load", name = bridge.name, returns = "void", parts = parts, declaration = selector(parts)}
        elseif bridge.kind == "save" then
            local parts = ctx.parts(bridge.name, bridge.args, COMPLETION)
            methods[#methods + 1] = {kind = "save", name = bridge.name, args = bridge.args, returns = "void", parts = parts, declaration = selector(parts)}
        elseif bridge.kind == "derived" then
            local parts = ctx.parts(bridge.name, bridge.args)
            methods[#methods + 1] = {kind = "derived", name = bridge.name, args = bridge.args, field = bridge.field, returns = TYPES[ctx.content[bridge.field]], parts = parts, declaration = selector(parts)}
        end
    end
    for _, name in ipairs(sorted_keys(ctx.report.delegates)) do
        local delegate = ctx.report.delegates[name]
        local payload = delegate.payload
        if payload == "none" then
            methods[#methods + 1] = {kind = "delegate", name = name, returns = "void", parts = {}, declaration = name}
        elseif payload == "string" or payload == "bool" then
            local ptype = payload == "string" and "NSString *" or "BOOL"
            local parts = {{label = name, type = ptype, name = "value"}}
            methods[#methods + 1] = {kind = "delegate", name = name, returns = "void", parts = parts, declaration = selector(parts)}
        elseif payload == "result" then
            local parts = result_parts(ctx, name, delegate.args)
            methods[#methods + 1] = {kind = "delegate", name = name, args = delegate.args, returns = "void", parts = parts, declaration = selector(parts)}
        else
            fail("delegate." .. name .. " takes a " .. payload .. " payload, which the bridge does not carry")
        end
    end
    if ctx.selects then
        local parts = {{label = "selectItem", type = "id<" .. ctx.name .. "Item>", name = "item"}}
        methods[#methods + 1] = {kind = "select", name = "selectItem", returns = "void", parts = parts, declaration = selector(parts)}
    end
    return methods
end

local function bridge_members(ctx)
    local members = {}
    for _, method in ipairs(bridge_methods(ctx)) do
        members[#members + 1] = "- (" .. method.returns .. ")" .. method.declaration .. ";"
    end
    return members
end

local function item_properties(ctx)
    local properties = {}
    for _, field in ipairs(sorted_keys(ctx.report.item)) do
        local ctype = ctx.report.item[field]
        properties[#properties + 1] = {attribute = attribute_of(ctype), declaration = declaration(ctype, field)}
    end
    if ctx.item_selected then
        properties[#properties + 1] = {attribute = "assign", declaration = "BOOL selected"}
    end
    return properties
end

local function item_protocol(ctx)
    local lines = {"@protocol " .. ctx.name .. "Item <NSObject>", ""}
    for _, property in ipairs(item_properties(ctx)) do
        lines[#lines + 1] = "@property (nonatomic, readonly, " .. property.attribute .. ") " .. property.declaration .. ";"
    end
    lines[#lines + 1] = ""
    lines[#lines + 1] = "@end"
    lines[#lines + 1] = ""
    return lines
end

local function bridge_file(ctx)
    local lines = {"#import <Foundation/Foundation.h>", '#import "' .. ctx.name .. 'Content.h"', ""}
    if #sorted_keys(ctx.report.item) > 0 then
        for _, line in ipairs(item_protocol(ctx)) do
            lines[#lines + 1] = line
        end
    end
    lines[#lines + 1] = "@protocol " .. ctx.name .. "Bridge <NSObject>"
    lines[#lines + 1] = ""
    for _, member in ipairs(bridge_members(ctx)) do
        lines[#lines + 1] = member
    end
    lines[#lines + 1] = ""
    lines[#lines + 1] = "@end"
    return table.concat(lines, "\n") .. "\n"
end

local function controller_header(ctx)
    local lines = {
        '#import "UGTableScreenController.h"',
        '#import "' .. ctx.name .. 'Bridge.h"',
        "",
        "@interface " .. ctx.name .. "Controller : UGTableScreenController",
        "",
    }
    if ctx.picks then
        lines[#lines + 1] = "@property (nonatomic, copy) void (^onPick)(id<" .. ctx.name .. "Item> item);"
        lines[#lines + 1] = ""
    end
    lines[#lines + 1] = "- (instancetype)initWithBridge:(id<" .. ctx.name .. "Bridge>)bridge;"
    lines[#lines + 1] = ""
    lines[#lines + 1] = "@end"
    return table.concat(lines, "\n") .. "\n"
end

local function pick_method(ctx)
    return table.concat({
        "- (void)pickItem:(id<" .. ctx.name .. "Item>)item {",
        "\tvoid (^pick)(id<" .. ctx.name .. "Item>) = self.onPick;",
        "\t[self.navigationController popViewControllerAnimated:YES];",
        "\tif (pick)",
        "\t\tpick(item);",
        "}",
    }, "\n")
end

local function controller_source(ctx)
    local names = sorted_keys(ctx.navigations)
    local imports = {
        '#import "' .. ctx.name .. 'Controller.h"',
        '#import "' .. ctx.name .. 'Content.h"',
        '#import "UGStrings.h"',
        '#import "UGTableEnvironment.h"',
        '#import "UGTableKit.h"',
        '#import "UGTableRow.h"',
        '#import "UGTableScreen.h"',
        '#import "UGTableSection.h"',
        '#import "UGTableBarItem.h"',
    }
    if ctx.uses_map then
        imports[#imports + 1] = '#import "UGTableLocationMapData.h"'
    end
    for _, name in ipairs(names) do
        imports[#imports + 1] = '#import "' .. ctx.contract.targets[name].class .. '.h"'
    end
    local lines = {table.concat(imports, "\n"), "", "@interface " .. ctx.name .. "Controller ()", "",
        "@property (nonatomic, strong) id<" .. ctx.name .. "Bridge> bridge;",
        "@property (nonatomic, assign) BOOL loaded;",
        "@property (nonatomic, assign) BOOL loadFailed;",
        "@property (nonatomic, assign) BOOL saving;",
        "",
        "- (UGTableScreen *)buildScreen;",
        "- (BOOL)canSave;",
        "- (void)loadContent;",
    }
    if ctx.save then
        lines[#lines + 1] = "- (void)save;"
    end
    for _, name in ipairs(names) do
        lines[#lines + 1] = "- (void)open" .. cap(name) .. ";"
    end
    if ctx.picks then
        lines[#lines + 1] = "- (void)pickItem:(id<" .. ctx.name .. "Item>)item;"
    end
    lines[#lines + 1] = ""
    lines[#lines + 1] = "@end"
    lines[#lines + 1] = ""
    lines[#lines + 1] = "@implementation " .. ctx.name .. "Controller"
    lines[#lines + 1] = ""
    lines[#lines + 1] = "- (instancetype)initWithBridge:(id<" .. ctx.name .. "Bridge>)bridge {"
    lines[#lines + 1] = "\t__block __weak " .. ctx.name .. "Controller *controller = nil;"
    lines[#lines + 1] = "\tself = [super initWithBuilder:^{ return [controller buildScreen]; } style:" .. TABLE_STYLES[ctx.table_style] .. "];"
    lines[#lines + 1] = "\tif (!self)"
    lines[#lines + 1] = "\t\treturn nil;"
    lines[#lines + 1] = "\tcontroller = self;"
    lines[#lines + 1] = "\t_bridge = bridge;"
    lines[#lines + 1] = "\treturn self;"
    lines[#lines + 1] = "}"
    lines[#lines + 1] = ""
    lines[#lines + 1] = "- (void)viewDidLoad {"
    lines[#lines + 1] = "\t[super viewDidLoad];"
    lines[#lines + 1] = "\t[self loadContent];"
    lines[#lines + 1] = "}"
    lines[#lines + 1] = ""
    lines[#lines + 1] = "- (BOOL)canSave {"
    lines[#lines + 1] = "\treturn !self.saving && self.loaded && !self.loadFailed;"
    lines[#lines + 1] = "}"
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
    for _, method in ipairs(methods) do
        lines[#lines + 1] = ""
        lines[#lines + 1] = method
    end
    lines[#lines + 1] = ""
    lines[#lines + 1] = "@end"
    return table.concat(lines, "\n") .. "\n"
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
    local shape = {name = ctx.name, methods = bridge_methods(ctx), items = item_properties(ctx)}
    return files, shape
end

local copy = import("copy", {rootdir = os.scriptdir()})
local checker = import("spec.checker", {rootdir = path.join(os.scriptdir(), "..")})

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

function generate_specs(root, out, prefix, fidelity)
    local catalog = checker.load_catalog(path.join(root, "uigen", "schema", "catalog.json"))
    local options = {fidelity = fidelity}
    os.mkdir(out)
    local specs = os.files(path.join(root, "screens", "*", "*.tsx"))
    table.sort(specs)
    local screens = {}
    for _, spec in ipairs(specs) do
        local stem = (path.basename(spec):gsub("%.tsx$", ""))
        local module = reader.parse_module(io.readfile(spec), spec)
        local report = checker.check_module(module, catalog, spec)
        local files, shape = emit_screen(module, report, camel(stem), options)
        for name, content in pairs(files) do
            write_if_changed(path.join(out, copy.rewrite_name(name, prefix)), copy.rewrite_text(content, prefix))
        end
        screens[#screens + 1] = {stem = stem, spec = spec, report = report, shape = shape}
    end
    return screens
end
