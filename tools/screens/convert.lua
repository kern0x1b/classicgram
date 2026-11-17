local function set_of(list)
    local set = {}
    for _, word in ipairs(list) do
        set[word] = true
    end
    return set
end

local function sorted_keys(tbl)
    local keys = {}
    for key in pairs(tbl) do
        table.insert(keys, key)
    end
    table.sort(keys)
    return keys
end

local SCREEN_REFUSED = {
    copied = "a copied text",
    style_getter = "a table style from a getter",
    intro = "an intro",
    table_header = "a table header",
    refresh_action = "pull to refresh",
    empty_state = "an empty state",
    bottom_button = "a bottom button",
    segmented = "a segmented control",
    reveals_checked = "reveal_checked",
    search_submitted = "a search submit action",
    search_status = "a search status",
    search_hidden = "a search visibility",
}

local SCREEN_FLAGS = {
    closes = "done (a close button)",
    editable = "edit mode",
    editable_left = "edit mode",
}

local SECTION_ALLOWED = set_of({"id", "header", "footer", "visible", "untitled_header", "untitled_footer",
    "status_loading", "loading_text", "status_failed", "failed_text", "empty_text", "more_available", "more_action",
    "remove", "remove_title", "rows", "variable", "dynamic"})

local ROW_ALLOWED = {
    value = set_of({"id", "kind", "title", "visible", "value", "action", "request", "enabled", "busy"}),
    disclosure = set_of({"id", "kind", "title", "visible", "value", "action", "request"}),
    switch = set_of({"id", "kind", "title", "visible", "on", "action", "request"}),
    action = set_of({"id", "kind", "title", "visible", "action", "request", "enabled"}),
    destructive = set_of({"id", "kind", "title", "visible", "action", "request", "enabled"}),
    text = set_of({"id", "kind", "value", "changed", "placeholder", "numeric", "email", "secure", "disabled", "submit", "exact", "fill", "focus", "visible"}),
}

local ROW_NEEDS_ACTION = {switch = true, action = true, destructive = true}

local POLICY_WORDS = {TGTableRequestPolicyReload = "reload", TGTableRequestPolicyPop = "pop", TGTableRequestPolicyAlert = "alert"}
local KEYBOARD_WORDS = {Text = "text", Number = "number"}

local BAR_ALLOWED = set_of({"title", "action", "hidden", "bold", "enabled", "busy"})

local DEFAULT_BOLD = {right = true, left = false}

local TABLE_STYLES = {TGTableStyleGrouped = "grouped", TGTableStylePlain = "plain"}

local function delegate_name(name)
    return (name:gsub(":$", ""))
end

local function use_getter(ctx, where, name, kind)
    local known = ctx.content[name]
    if known ~= nil and known ~= kind then
        table.insert(ctx.refusals, where .. ": getter '" .. name .. "' is used as " .. known .. " and as " .. kind)
        return name
    end
    ctx.content[name] = kind
    return name
end

local function text_of(ctx, where, value)
    if value == nil then
        return nil
    end
    if value.source ~= nil then
        return {source = use_getter(ctx, where, value.source, "text")}
    end
    if value.args == nil then
        return {key = value.key}
    end
    local names = {}
    for index, arg in ipairs(value.args) do
        if arg.format ~= "text" then
            table.insert(ctx.refusals, where .. ": a " .. arg.format .. " argument is not converted yet")
            return nil
        end
        names[index] = use_getter(ctx, where, arg.source, "text")
    end
    return {key = value.key, args = names}
end

local function text_expr(text)
    if text.key ~= nil then
        if text.args == nil then
            return '{key: "' .. text.key .. '"}'
        end
        local arguments = {}
        for index, name in ipairs(text.args) do
            arguments[index] = '{format: "text", source: dto.' .. name .. "}"
        end
        return '{key: "' .. text.key .. '", args: [' .. table.concat(arguments, ", ") .. "]}"
    end
    return "dto." .. text.source
end

local function bool_expr(ctx, where, name)
    return "dto." .. use_getter(ctx, where, name, "bool")
end

local function refuse_keys(ctx, where, node, allowed)
    for _, key in ipairs(sorted_keys(node)) do
        if node[key] ~= nil and not allowed[key] then
            table.insert(ctx.refusals, where .. ": " .. key .. " is not converted yet")
        end
    end
end

local function bar_item_tsx(ctx, where, item, side)
    refuse_keys(ctx, where, item, BAR_ALLOWED)
    if item.title == nil or item.action == nil then
        table.insert(ctx.refusals, where .. ": a bar item without a title and an action is not converted yet")
        return nil
    end
    local title = text_of(ctx, where .. " title", item.title)
    if title == nil then
        return nil
    end
    local entries = {"title: " .. text_expr(title), "onPress: delegate." .. delegate_name(item.action)}
    if item.enabled ~= nil then
        table.insert(entries, "enabled: " .. bool_expr(ctx, where, item.enabled))
    end
    if item.busy ~= nil then
        table.insert(entries, "busy: " .. bool_expr(ctx, where, item.busy))
    end
    if item.hidden ~= nil then
        table.insert(entries, "visible: " .. bool_expr(ctx, where, item.hidden))
    end
    if type(item.bold) == "string" then
        table.insert(ctx.refusals, where .. ": a bold getter is not converted yet")
    elseif item.bold ~= DEFAULT_BOLD[side] then
        table.insert(entries, "bold: " .. tostring(item.bold))
    end
    return "{" .. table.concat(entries, ", ") .. "}"
end

local function status_tsx(ctx, where, section)
    local entries = {}
    local function footer(name, text, label)
        if text == nil then
            return
        end
        local converted = text_of(ctx, where .. " status " .. label, text)
        if converted == nil or converted.key == nil then
            table.insert(ctx.refusals, where .. ": a status " .. label .. " text must be a localized key")
            return
        end
        table.insert(entries, name .. ": " .. text_expr(converted))
    end
    if section.status_loading ~= nil then
        footer("loading", section.loading_text, "loading")
        table.insert(entries, "loadingWhen: " .. bool_expr(ctx, where, section.status_loading))
    elseif section.loading_text ~= nil then
        table.insert(ctx.refusals, where .. ": a loading text needs a loading getter")
    end
    if section.status_failed ~= nil then
        footer("failed", section.failed_text, "failed")
        table.insert(entries, "failedWhen: " .. bool_expr(ctx, where, section.status_failed))
    elseif section.failed_text ~= nil then
        table.insert(ctx.refusals, where .. ": a failed text needs a failed getter")
    end
    footer("empty", section.empty_text, "empty")
    if #entries == 0 then
        return nil
    end
    return "{" .. table.concat(entries, ", ") .. "}"
end

local function request_delegate(selector)
    return (selector:gsub(":$", ""):gsub("WithCompletion$", ""))
end

local function policies_expr(policies)
    if #policies == 0 then
        return nil
    end
    local words = {}
    for index, policy in ipairs(policies) do
        words[index] = '"' .. POLICY_WORDS[policy] .. '"'
    end
    return "[" .. table.concat(words, ", ") .. "]"
end

local function optional_text_expr(ctx, where, value)
    local text = text_of(ctx, where, value)
    if text == nil then
        return nil
    end
    return text_expr(text)
end

local function required_text_expr(ctx, where, value)
    local expr = optional_text_expr(ctx, where, value)
    if expr == nil then
        table.insert(ctx.refusals, where .. " is needed")
        return ""
    end
    return expr
end

local function confirm_expr(ctx, where, confirm)
    local fields = {}
    local title = optional_text_expr(ctx, where .. " confirm title", confirm.title)
    if title ~= nil then
        table.insert(fields, "title: " .. title)
    end
    local message = optional_text_expr(ctx, where .. " confirm message", confirm.message)
    if message ~= nil then
        table.insert(fields, "message: " .. message)
    end
    table.insert(fields, "button: " .. required_text_expr(ctx, where .. " confirm button", confirm.button))
    return "{" .. table.concat(fields, ", ") .. "}"
end

local function prompt_expr(ctx, where, prompt)
    local fields = {}
    local title = optional_text_expr(ctx, where .. " prompt title", prompt.title)
    if title ~= nil then
        table.insert(fields, "title: " .. title)
    end
    table.insert(fields, "message: " .. required_text_expr(ctx, where .. " prompt message", prompt.message))
    local placeholder = optional_text_expr(ctx, where .. " prompt placeholder", prompt.placeholder)
    if placeholder ~= nil then
        table.insert(fields, "placeholder: " .. placeholder)
    end
    table.insert(fields, "button: " .. required_text_expr(ctx, where .. " prompt button", prompt.button))
    table.insert(fields, 'keyboard: "' .. KEYBOARD_WORDS[prompt.keyboard] .. '"')
    if prompt.initial ~= nil then
        table.insert(fields, "initial: dto." .. use_getter(ctx, where .. " prompt initial", prompt.initial, "text"))
    end
    return "{" .. table.concat(fields, ", ") .. "}"
end

local function request_tsx(ctx, where, request)
    local fields = {"call: delegate." .. request_delegate(request.selector)}
    local success = policies_expr(request.success)
    if success ~= nil then
        table.insert(fields, "onSuccess: " .. success)
    end
    local failure = policies_expr(request.failure)
    if failure ~= nil then
        table.insert(fields, "onFailure: " .. failure)
    end
    local alert = optional_text_expr(ctx, where .. " alert", request.alert)
    if alert ~= nil then
        table.insert(fields, "alert: " .. alert)
    end
    if request.confirm ~= nil then
        table.insert(fields, "confirm: " .. confirm_expr(ctx, where, request.confirm))
    end
    if request.prompt ~= nil then
        table.insert(fields, "prompt: " .. prompt_expr(ctx, where, request.prompt))
    end
    return "{request: {" .. table.concat(fields, ", ") .. "}}"
end

local function row_event(ctx, where, row)
    if row.request ~= nil then
        return request_tsx(ctx, where, row.request)
    end
    return "delegate." .. delegate_name(row.action)
end

local function text_flag_attribute(ctx, where, name, value)
    if value == nil then
        return nil
    end
    if type(value) == "boolean" then
        return name .. "={" .. tostring(value) .. "}"
    end
    return name .. "={dto." .. use_getter(ctx, where, value, "bool") .. "}"
end

local function text_shorthand_attribute(ctx, where, name, value)
    if value == nil then
        return nil
    end
    if value ~= true then
        table.insert(ctx.refusals, where .. ": a text field with " .. name .. " = " .. tostring(value) .. " is not converted yet")
        return nil
    end
    return name
end

local function text_input_tsx(ctx, where, row)
    local attrs = {"value={dto." .. use_getter(ctx, where, row.value, "text") .. "}"}
    if row.placeholder ~= nil then
        local placeholder = text_of(ctx, where .. " placeholder", row.placeholder)
        if placeholder == nil then
            return nil
        end
        table.insert(attrs, "placeholder={" .. text_expr(placeholder) .. "}")
    end
    table.insert(attrs, "onChangeText={delegate." .. delegate_name(row.changed) .. "}")
    for _, pair in ipairs({{"numeric", row.numeric}, {"secure", row.secure}, {"email", row.email}, {"disabled", row.disabled}}) do
        local attribute = text_flag_attribute(ctx, where, pair[1], pair[2])
        if attribute then
            table.insert(attrs, attribute)
        end
    end
    for _, pair in ipairs({{"exact", row.exact}, {"fill", row.fill}, {"focus", row.focus}}) do
        local attribute = text_shorthand_attribute(ctx, where, pair[1], pair[2])
        if attribute then
            table.insert(attrs, attribute)
        end
    end
    if row.submit ~= nil then
        table.insert(attrs, "onSubmit={delegate." .. delegate_name(row.submit) .. "}")
    end
    if row.visible ~= nil then
        table.insert(attrs, "when={" .. bool_expr(ctx, where, row.visible) .. "}")
    end
    ctx.used.TextInput = true
    return "<TextInput " .. table.concat(attrs, " ") .. " />"
end

local function row_tsx(ctx, where, row)
    local allowed = ROW_ALLOWED[row.kind]
    if allowed == nil then
        table.insert(ctx.refusals, where .. ": row kind " .. tostring(row.kind) .. " is not converted yet")
        return nil
    end
    local refused_before = #ctx.refusals
    refuse_keys(ctx, where, row, allowed)
    if #ctx.refusals > refused_before then
        return nil
    end
    if row.kind == "text" then
        return text_input_tsx(ctx, where, row)
    end
    if ROW_NEEDS_ACTION[row.kind] and row.action == nil and row.request == nil then
        table.insert(ctx.refusals, where .. ": a " .. row.kind .. " row needs an action")
        return nil
    end
    local title = text_of(ctx, where .. " title", row.title)
    if title == nil then
        table.insert(ctx.refusals, where .. ": a row needs a localized title or a title getter")
        return nil
    end
    local attrs = {"title={" .. text_expr(title) .. "}"}
    if row.kind == "switch" then
        table.insert(attrs, 'accessory="switch"')
        table.insert(attrs, "value={" .. bool_expr(ctx, where, row.on) .. "}")
        table.insert(attrs, "onValueChange={" .. row_event(ctx, where, row) .. "}")
    elseif row.kind == "destructive" then
        table.insert(attrs, "destructive")
        table.insert(attrs, "onPress={" .. row_event(ctx, where, row) .. "}")
    else
        if row.kind == "disclosure" then
            table.insert(attrs, 'accessory="disclosure"')
        end
        if row.value ~= nil then
            table.insert(attrs, "detail={dto." .. use_getter(ctx, where, row.value, "text") .. "}")
        end
        if row.action ~= nil or row.request ~= nil then
            table.insert(attrs, "onPress={" .. row_event(ctx, where, row) .. "}")
        end
    end
    if row.enabled ~= nil then
        table.insert(attrs, "enabled={" .. bool_expr(ctx, where, row.enabled) .. "}")
    end
    if row.busy ~= nil then
        table.insert(attrs, "busy={" .. bool_expr(ctx, where, row.busy) .. "}")
    end
    if row.visible ~= nil then
        table.insert(attrs, "when={" .. bool_expr(ctx, where, row.visible) .. "}")
    end
    ctx.used.Cell = true
    return "<Cell " .. table.concat(attrs, " ") .. " />"
end

local ITEM_TYPES = set_of({"text", "bool", "int", "int64", "double"})

local function screen_item(ctx, where)
    if ctx.item ~= nil then
        return ctx.item
    end
    local item = ctx.authored and ctx.authored.item
    if type(item) ~= "table" then
        table.insert(ctx.refusals, where .. ": the rows of this screen need an authored item shape")
        return nil
    end
    for _, field in ipairs(sorted_keys(item)) do
        if not ITEM_TYPES[item[field]] then
            table.insert(ctx.refusals, where .. ": item field " .. field .. " has no contract type")
            return nil
        end
    end
    ctx.item = item
    return item
end

local function authored_list(ctx, where, getter, template)
    if type(template.key) ~= "string" or type(template.cell) ~= "string" then
        table.insert(ctx.refusals, where .. ": an authored row template needs key and cell")
        return nil
    end
    local item = screen_item(ctx, where)
    if item == nil then
        return nil
    end
    if item[template.key] ~= "text" then
        table.insert(ctx.refusals, where .. ": the key " .. template.key .. " must be a text item field")
        return nil
    end
    if template.cell:find("^<Cell ") == nil then
        table.insert(ctx.refusals, where .. ": an authored row is a Cell")
        return nil
    end
    if ctx.content[getter] ~= nil then
        table.insert(ctx.refusals, where .. ": getter '" .. getter .. "' is used twice")
        return nil
    end
    ctx.content[getter] = "list"
    ctx.used.Cell = true
    return {'<FlatList data={dto.' .. getter .. '} keyExtractor="' .. template.key .. '">', "  " .. template.cell, "</FlatList>"}
end

local function section_tsx(ctx, section)
    local where = "section '" .. tostring(section.id) .. "'"
    refuse_keys(ctx, where, section, SECTION_ALLOWED)
    local list_children = nil
    if section.dynamic ~= nil then
        local template = ctx.authored and ctx.authored.sections and ctx.authored.sections[section.id]
        if template == nil then
            table.insert(ctx.refusals, where .. ": rows come from the data source getter '" .. section.dynamic ..
                "'; an authored row template is needed")
            return nil
        end
        list_children = authored_list(ctx, where, section.dynamic, template)
        if list_children == nil then
            return nil
        end
    end
    local attrs = {}
    if section.header ~= nil then
        local header = text_of(ctx, where .. " header", section.header)
        if header then
            table.insert(attrs, "header={" .. text_expr(header) .. "}")
        end
    end
    if section.footer ~= nil then
        local footer = text_of(ctx, where .. " footer", section.footer)
        if footer then
            table.insert(attrs, "footer={" .. text_expr(footer) .. "}")
        end
    end
    if section.visible ~= nil then
        table.insert(attrs, "when={" .. bool_expr(ctx, where, section.visible) .. "}")
    end
    if section.untitled_header ~= nil then
        table.insert(attrs, "untitledHeader={" .. tostring(section.untitled_header) .. "}")
    end
    if section.untitled_footer ~= nil then
        table.insert(attrs, "untitledFooter={" .. tostring(section.untitled_footer) .. "}")
    end
    local status = status_tsx(ctx, where, section)
    if status then
        table.insert(attrs, "status={" .. status .. "}")
    end
    if section.more_available ~= nil or section.more_action ~= nil then
        if section.more_available == nil or section.more_action == nil then
            table.insert(ctx.refusals, where .. ": load more needs both an available getter and an action")
        else
            table.insert(attrs, "hasMore={" .. bool_expr(ctx, where, section.more_available) .. "}")
            table.insert(attrs, "onLoadMore={delegate." .. delegate_name(section.more_action) .. "}")
        end
    end
    if section.remove ~= nil or section.remove_title ~= nil then
        local title = text_of(ctx, where .. " remove", section.remove_title)
        if section.remove == nil or title == nil then
            table.insert(ctx.refusals, where .. ": swipe removal needs a setter and a title")
        else
            table.insert(attrs, "removeTitle={" .. text_expr(title) .. "}")
            table.insert(attrs, "onRemove={delegate." .. delegate_name(section.remove) .. "}")
        end
    end
    local children = list_children or {}
    for _, row in ipairs(section.rows or {}) do
        local cell = row_tsx(ctx, where .. " row '" .. tostring(row.id) .. "'", row)
        if cell then
            table.insert(children, cell)
        end
    end
    local open = "<Section" .. (#attrs > 0 and (" " .. table.concat(attrs, " ")) or "")
    if #children == 0 then
        return {line = open .. " />"}
    end
    return {open = open .. ">", children = children}
end

local function screen_refusals(ctx, model, source)
    for _, key in ipairs(sorted_keys(SCREEN_REFUSED)) do
        if model[key] ~= nil then
            table.insert(ctx.refusals, "screen " .. model.name .. ": " .. SCREEN_REFUSED[key] .. " is not converted yet")
        end
    end
    for _, key in ipairs(sorted_keys(SCREEN_FLAGS)) do
        if model[key] then
            table.insert(ctx.refusals, "screen " .. model.name .. ": " .. SCREEN_FLAGS[key] .. " is not converted yet")
        end
    end
    if #model.sections == 0 then
        table.insert(ctx.refusals, "screen " .. model.name .. ": a section_list is not converted yet")
    end
    if type(source.fidelity) ~= "string" then
        table.insert(ctx.refusals, "screen " .. model.name .. ": a fidelity preset is needed")
    end
    if model.title == nil then
        table.insert(ctx.refusals, "screen " .. model.name .. ": a screen title is needed")
    end
end

local function bar_side_attribute(ctx, where, items, side)
    local converted = {}
    local complete = true
    for index, item in ipairs(items) do
        local item_where = #items > 1 and (where .. " item " .. index) or where
        local tsx = bar_item_tsx(ctx, item_where, item, side)
        if tsx == nil then
            complete = false
        else
            table.insert(converted, tsx)
        end
    end
    if not complete or #converted == 0 then
        return nil
    end
    local single = side == "right" and "rightItem" or "leftItem"
    if #converted == 1 then
        return single .. "={" .. converted[1] .. "}"
    end
    return single .. "s={[" .. table.concat(converted, ", ") .. "]}"
end

function convert(model, source, authored)
    local ctx = {refusals = {}, content = {}, used = {}, authored = authored}
    screen_refusals(ctx, model, source)
    local where = "screen " .. model.name
    local title = text_of(ctx, where .. " title", model.title)
    local right_attr = bar_side_attribute(ctx, where .. " right", model.bar_right_items, "right")
    local left_attr = bar_side_attribute(ctx, where .. " left", model.bar_left_items, "left")
    local search_tsx = nil
    if model.search_changed ~= nil then
        local placeholder = text_of(ctx, where .. " search placeholder", model.search_placeholder)
        local search = {}
        if placeholder ~= nil then
            table.insert(search, "placeholder={" .. text_expr(placeholder) .. "}")
        end
        table.insert(search, "onChangeText={delegate." .. delegate_name(model.search_changed) .. "}")
        search_tsx = "<SearchBar " .. table.concat(search, " ") .. " />"
    elseif model.search_placeholder ~= nil then
        table.insert(ctx.refusals, where .. ": a search placeholder needs a search")
    end
    local sections = {}
    for _, section in ipairs(model.sections) do
        local converted = section_tsx(ctx, section)
        if converted ~= nil then
            table.insert(sections, converted)
        end
    end
    if #ctx.refusals > 0 then
        return {refusals = ctx.refusals}
    end
    local table_style = TABLE_STYLES[model.table_style]
    if table_style == nil then
        return {refusals = {where .. ": table style " .. tostring(model.table_style) .. " is not converted yet"}}
    end
    local attrs = {"title={" .. text_expr(title) .. "}",
        'tableStyle="' .. table_style .. '"',
        'fidelity="' .. source.fidelity .. '"'}
    if right_attr then
        table.insert(attrs, right_attr)
    end
    if left_attr then
        table.insert(attrs, left_attr)
    end
    local names = {"Screen"}
    if search_tsx then
        table.insert(names, "SearchBar")
    end
    if #sections > 0 then
        table.insert(names, "Section")
    end
    if ctx.used.Cell then
        table.insert(names, "Cell")
    end
    if ctx.used.TextInput then
        table.insert(names, "TextInput")
    end
    if ctx.item then
        table.insert(names, "FlatList")
    end
    local content = {}
    for _, name in ipairs(sorted_keys(ctx.content)) do
        local kind = ctx.content[name]
        local value = kind == "list" and '{list: "item"}' or ('"' .. kind .. '"')
        table.insert(content, name .. ": " .. value)
    end
    local item = {}
    for _, field in ipairs(ctx.item and sorted_keys(ctx.item) or {}) do
        table.insert(item, field .. ': "' .. ctx.item[field] .. '"')
    end
    local lines = {
        'import type { ScreenContract } from "uigen";',
        'import { ' .. table.concat(names, ", ") .. ' } from "uigen";',
        "",
        "export const contract: ScreenContract = {",
    }
    if #content > 0 then
        table.insert(lines, "  content: {" .. table.concat(content, ", ") .. "},")
    end
    if ctx.item then
        table.insert(lines, "  item: {" .. table.concat(item, ", ") .. "},")
    end
    if #content > 0 then
        table.insert(lines, '  load: {bridge: "loadWithCompletion"},')
    end
    table.insert(lines, "};")
    table.insert(lines, "")
    table.insert(lines, "export default (")
    table.insert(lines, "  <Screen " .. table.concat(attrs, " ") .. ">")
    if search_tsx then
        table.insert(lines, "    " .. search_tsx)
    end
    for _, section in ipairs(sections) do
        if section.children then
            table.insert(lines, "    " .. section.open)
            for _, cell in ipairs(section.children) do
                table.insert(lines, "      " .. cell)
            end
            table.insert(lines, "    </Section>")
        else
            table.insert(lines, "    " .. section.line)
        end
    end
    table.insert(lines, "  </Screen>")
    table.insert(lines, ");")
    return {tsx = table.concat(lines, "\n") .. "\n"}
end
