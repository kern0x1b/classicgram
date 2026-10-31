local reader = import("reader", {rootdir = os.scriptdir()})
local sorted_keys = reader.sorted_keys

local STATE_ORDER = {"pressed", "disabled", "selected", "highlighted"}
local STATES = {pressed = true, disabled = true, selected = true, highlighted = true}
local SCALE_KEY = "@2x"
local SCALES = {"1x", "2x"}
local ENUMS = {
    fontWeight = {"normal", "bold"},
    fontFamily = {"System"},
    textAlign = {"auto", "left", "right", "center", "justify"},
    flexDirection = {"row", "column"},
    justifyContent = {"flex-start", "center", "flex-end", "space-between", "space-around"},
    alignItems = {"flex-start", "center", "flex-end", "stretch"},
    alignSelf = {"auto", "flex-start", "center", "flex-end", "stretch"},
    position = {"absolute", "relative"},
}
local SIDES = {"", "Top", "Bottom", "Left", "Right", "Horizontal", "Vertical"}
local PATH_ARITY = {M = 2, L = 2, C = 6, Z = 0, H = 1, V = 1}

local function spec(kind, fields)
    fields = fields or {}
    fields.kind = kind
    return fields
end

local PROPS = {
    backgroundColor = spec("colour"), borderColor = spec("colour"), shadowColor = spec("colour"),
    color = spec("colour"), textShadowColor = spec("colour"),
    opacity = spec("number"), borderRadius = spec("number"), borderWidth = spec("number"),
    shadowRadius = spec("number"), shadowOpacity = spec("number"), fontSize = spec("number"),
    textShadowRadius = spec("number"), flex = spec("number"),
    shadowOffset = spec("offset", {keys = {"width", "height"}}),
    textShadowOffset = spec("offset", {keys = {"width", "height"}}),
    fontWeight = spec("enum", {name = "fontWeight"}),
    fontFamily = spec("enum", {name = "fontFamily"}),
    textAlign = spec("enum", {name = "textAlign"}),
    flexDirection = spec("enum", {name = "flexDirection"}),
    justifyContent = spec("enum", {name = "justifyContent"}),
    alignItems = spec("enum", {name = "alignItems"}),
    alignSelf = spec("enum", {name = "alignSelf"}),
    position = spec("enum", {name = "position"}),
    flexBasis = spec("size"),
    width = spec("size", {auto = true}), height = spec("size", {auto = true}),
    minWidth = spec("size"), maxWidth = spec("size"), minHeight = spec("size"), maxHeight = spec("size"),
    top = spec("size"), left = spec("size"), right = spec("size"), bottom = spec("size"),
    capLeft = spec("cap"),
    capInsets = spec("insets", {keys = {"top", "left", "bottom", "right"}}),
    backgroundImage = spec("image"),
}
for _, side in ipairs(SIDES) do
    PROPS["padding" .. side] = spec("size")
    PROPS["margin" .. side] = spec("size")
end

local function complain(ctx, at, message)
    local line = string.format("%s:%d:%d: %s", ctx.file, at.line or 1, at.col or 1, message)
    for _, existing in ipairs(ctx.errors) do
        if existing == line then
            return
        end
    end
    table.insert(ctx.errors, line)
end

local function entry_map(object)
    local map = {}
    for _, entry in ipairs(object.entries) do
        map[entry.key] = entry
    end
    return map
end

local function round(x)
    return math.floor(x + 0.5)
end

local function index_of(list, value)
    for index, option in ipairs(list) do
        if option == value then
            return index - 1
        end
    end
    return nil
end

local function merge(into, from)
    for key, value in pairs(from) do
        into[key] = value
    end
    return into
end

local function number_text(n)
    return string.format("%.10g", n)
end

local function enum_constant(name, option)
    return "UGStyleEnum_" .. name .. "_" .. (option:gsub("%-", "_"))
end

function colour_of(text)
    local hex = text:match("^#(%x+)$")
    if hex and #hex == 6 then
        return tonumber(hex .. "ff", 16)
    elseif hex and #hex == 8 then
        return tonumber(hex, 16)
    end
    local r, g, b, a = text:match("^rgba%(%s*([%d]+)%s*,%s*([%d]+)%s*,%s*([%d]+)%s*,%s*([%d%.]+)%s*%)$")
    if r then
        r, g, b, a = tonumber(r), tonumber(g), tonumber(b), tonumber(a)
        if not (r and g and b and a) or r > 255 or g > 255 or b > 255 or a > 1 then
            return nil
        end
        return ((r * 256 + g) * 256 + b) * 256 + round(a * 255)
    end
    r, g, b = text:match("^rgb%(%s*([%d%.]+)%s*,%s*([%d%.]+)%s*,%s*([%d%.]+)%s*%)$")
    if r then
        r, g, b = tonumber(r), tonumber(g), tonumber(b)
        if not (r and g and b) or r > 1 or g > 1 or b > 1 then
            return nil
        end
        return ((round(r * 255) * 256 + round(g * 255)) * 256 + round(b * 255)) * 256 + 255
    end
    return nil
end

local resolve_node, resolve_override

local function resolve_token(name, ctx, at, visiting)
    local declared = ctx.tokens[name]
    if not declared then
        complain(ctx, at, "tokens." .. name .. " is not declared")
        return nil
    end
    if visiting[name] then
        complain(ctx, at, "tokens." .. name .. " is part of a cycle")
        return nil
    end
    visiting[name] = true
    local resolved
    if declared.value.kind == "object" then
        resolved = resolve_override(name, declared.value, ctx, visiting)
    else
        resolved = resolve_node(declared.value, ctx, visiting)
    end
    visiting[name] = nil
    return resolved
end

function resolve_override(name, node, ctx, visiting)
    local fields = entry_map(node)
    local target, flag = fields.token, fields.overridable
    if #node.entries ~= 2 or not target or not flag or target.value.kind ~= "string" or flag.value.kind ~= "bool" or flag.value.value ~= true then
        complain(ctx, node, "tokens." .. name .. " is an override: {token: \"name\", overridable: true}")
        return nil
    end
    local resolved = resolve_token(target.value.value, ctx, target, visiting)
    if resolved then
        resolved.override = name
    end
    return resolved
end

function resolve_node(node, ctx, visiting)
    if node.kind == "string" or node.kind == "number" or node.kind == "bool" then
        return {value = node.value}
    elseif node.kind == "path" then
        if node.parts[1] ~= "tokens" or #node.parts ~= 2 then
            complain(ctx, node, node.text .. " is not a token; tokens are referenced as tokens.<name>")
            return nil
        end
        return resolve_token(node.parts[2], ctx, node, visiting)
    end
    complain(ctx, node, "this value is not a literal or a token")
    return nil
end

local function parse_object(name, prop, node, ctx)
    if node.kind ~= "object" then
        complain(ctx, node, name .. " takes an object")
        return nil
    end
    for _, entry in ipairs(node.entries) do
        if not index_of(prop.keys, entry.key) then
            complain(ctx, entry, name .. " has no key '" .. entry.key .. "'")
            return nil
        end
    end
    local values = {}
    for _, key in ipairs(prop.keys) do
        local field = entry_map(node)[key]
        if not field or field.value.kind ~= "number" then
            complain(ctx, node, name .. " needs " .. key .. ": a number")
            return nil
        end
        values[key] = field.value.value
    end
    if prop.kind == "offset" then
        return {kind = "offset", width = values.width, height = values.height, at = node}
    end
    return {kind = "insets", top = values.top, left = values.left, bottom = values.bottom, right = values.right, at = node}
end

local function parse_value(name, prop, node, ctx)
    if prop.kind == "offset" or prop.kind == "insets" then
        return parse_object(name, prop, node, ctx)
    end
    local resolved = resolve_node(node, ctx, {})
    if not resolved then
        return nil
    end
    local value = resolved.value
    local percent = type(value) == "string" and value:match("^(%d+%.?%d*)%%$")
    local parsed
    if prop.kind == "colour" then
        local rgba = type(value) == "string" and colour_of(value)
        if not rgba then
            complain(ctx, node, name .. " takes a colour: #rrggbb, #rrggbbaa, rgba(r, g, b, a) or rgb(r, g, b)")
            return nil
        end
        parsed = {kind = "colour", colour = rgba, override = resolved.override}
    elseif prop.kind == "number" then
        if type(value) ~= "number" then
            complain(ctx, node, name .. " takes a number")
            return nil
        end
        parsed = {kind = "number", number = value}
    elseif prop.kind == "enum" then
        local index = type(value) == "string" and index_of(ENUMS[prop.name], value)
        if not index then
            complain(ctx, node, name .. " takes one of " .. table.concat(ENUMS[prop.name], ", "))
            return nil
        end
        parsed = {kind = "enum", enum = prop.name, option = value, enumeration = index}
    elseif prop.kind == "size" then
        if type(value) == "number" then
            parsed = {kind = "number", number = value}
        elseif percent then
            parsed = {kind = "percent", number = tonumber(percent)}
        elseif value == "auto" and prop.auto then
            parsed = {kind = "auto"}
        else
            complain(ctx, node, name .. (prop.auto and " takes a number, a percentage or auto" or " takes a number or a percentage"))
            return nil
        end
    elseif prop.kind == "cap" then
        if type(value) == "number" then
            parsed = {kind = "cap", number = value}
        elseif percent then
            parsed = {kind = "cap", percent = tonumber(percent)}
        else
            complain(ctx, node, name .. " takes a number of points or a percentage of the image width")
            return nil
        end
    elseif prop.kind == "image" then
        if type(value) ~= "string" or not value:match("^[%w_%.@%-]+$") then
            complain(ctx, node, name .. " takes an image name")
            return nil
        end
        parsed = {kind = "image", image = value}
    end
    if resolved.override and prop.kind ~= "colour" then
        complain(ctx, node, "only a colour token can be overridable")
        return nil
    end
    parsed.at = node
    return parsed
end

local function parse_block(object, ctx)
    local props = {}
    for _, entry in ipairs(object.entries) do
        if STATES[entry.key] or entry.key == SCALE_KEY then
            complain(ctx, entry, "'" .. entry.key .. "' is not nested here")
        elseif not PROPS[entry.key] then
            complain(ctx, entry, "unknown property '" .. entry.key .. "'")
        else
            local parsed = parse_value(entry.key, PROPS[entry.key], entry.value, ctx)
            if parsed then
                props[entry.key] = parsed
            end
        end
    end
    return props
end

local function parse_style(name, object, ctx)
    local style = {name = name, base = {}, states = {}, scale = {}}
    for _, entry in ipairs(object.entries) do
        if STATES[entry.key] or entry.key == SCALE_KEY then
            if entry.value.kind ~= "object" then
                complain(ctx, entry, "'" .. entry.key .. "' takes an object")
            elseif STATES[entry.key] then
                style.states[entry.key] = parse_block(entry.value, ctx)
            else
                style.scale = parse_block(entry.value, ctx)
            end
        elseif not PROPS[entry.key] then
            complain(ctx, entry, "unknown property '" .. entry.key .. "'")
        else
            local parsed = parse_value(entry.key, PROPS[entry.key], entry.value, ctx)
            if parsed then
                style.base[entry.key] = parsed
            end
        end
    end
    return style
end

local function has_entries(map)
    for _ in pairs(map) do
        return true
    end
    return false
end

local function has_props(style)
    if has_entries(style.base) or has_entries(style.scale) then
        return true
    end
    for _, block in pairs(style.states) do
        if has_entries(block) then
            return true
        end
    end
    return false
end

local function variants_of(style)
    local states = {"normal"}
    for _, state in ipairs(STATE_ORDER) do
        if style.states[state] then
            table.insert(states, state)
        end
    end
    local out = {}
    for _, state in ipairs(states) do
        for _, scale in ipairs(SCALES) do
            local props = merge({}, style.base)
            if state ~= "normal" then
                merge(props, style.states[state])
            end
            if scale == "2x" then
                merge(props, style.scale)
            end
            table.insert(out, {state = state, scale = scale, props = props})
        end
    end
    return out
end

local function finish(variant, ctx)
    local props = variant.props
    local cap, insets, image = props.capLeft, props.capInsets, props.backgroundImage
    if cap and insets then
        complain(ctx, insets.at, "capLeft and capInsets cannot both be set")
    end
    local capped = cap or insets
    if capped and not image then
        complain(ctx, capped.at, (cap and "capLeft" or "capInsets") .. " needs backgroundImage")
    end
    if image then
        local asset = ctx.lookup(image.image)
        if not asset then
            complain(ctx, image.at, "backgroundImage '" .. image.image .. "' has no asset")
        elseif cap and cap.percent then
            props.capLeft = {kind = "number", number = math.floor(asset.width / asset.scale * cap.percent / 100), at = cap.at}
        elseif cap then
            props.capLeft = {kind = "number", number = cap.number, at = cap.at}
        end
    end
end

local function value_text(parsed)
    local kind = parsed.kind
    if kind == "colour" then
        return "UGStyleKindColour", string.format("{.colour = 0x%08Xu}", parsed.colour)
    elseif kind == "number" then
        return "UGStyleKindNumber", "{.number = " .. number_text(parsed.number) .. "}"
    elseif kind == "percent" then
        return "UGStyleKindPercent", "{.number = " .. number_text(parsed.number) .. "}"
    elseif kind == "auto" then
        return "UGStyleKindAuto", "{.number = 0}"
    elseif kind == "enum" then
        return "UGStyleKindEnum", "{.enumeration = " .. enum_constant(parsed.enum, parsed.option) .. "}"
    elseif kind == "offset" then
        return "UGStyleKindOffset", "{.offset = {" .. number_text(parsed.width) .. ", " .. number_text(parsed.height) .. "}}"
    elseif kind == "insets" then
        return "UGStyleKindInsets", "{.insets = {" .. number_text(parsed.top) .. ", " .. number_text(parsed.left) .. ", " .. number_text(parsed.bottom) .. ", " .. number_text(parsed.right) .. "}}"
    elseif kind == "image" then
        return "UGStyleKindImage", '{.image = "' .. parsed.image .. '"}'
    end
end

function compile_styles(text, file, lookup)
    local ctx = {file = file, errors = {}, lookup = lookup, tokens = {}}
    local module = reader.parse_styles(text, file)
    for _, entry in ipairs(module.tokens and module.tokens.entries or {}) do
        ctx.tokens[entry.key] = entry
    end
    local compiled = {variants = {}}
    local overrides = {}
    for _, entry in ipairs(module.styles.entries) do
        if not entry.key:match("^[%a_][%w_]*$") then
            complain(ctx, entry, "style names are identifiers")
        elseif entry.value.kind ~= "object" then
            complain(ctx, entry, "style '" .. entry.key .. "' takes an object")
        else
            local style = parse_style(entry.key, entry.value, ctx)
            if not has_props(style) then
                complain(ctx, entry, "style '" .. entry.key .. "' sets no property")
            end
            for _, variant in ipairs(variants_of(style)) do
                finish(variant, ctx)
                local entries = {}
                for _, prop in ipairs(sorted_keys(variant.props)) do
                    local parsed = variant.props[prop]
                    if parsed.override then
                        overrides[parsed.override] = true
                    end
                    table.insert(entries, {prop = prop, parsed = parsed})
                end
                local suffix = style.name .. "_" .. variant.state .. "_" .. variant.scale
                table.insert(compiled.variants, {symbol = "UGStyle_" .. suffix, entries_symbol = "UGStyleEntries_" .. suffix, entries = entries})
            end
        end
    end
    if #ctx.errors > 0 then
        return nil, ctx.errors
    end
    compiled.overrides = sorted_keys(overrides)
    return compiled
end

function emit_styles_header(compiled)
    local out = {'#import "UGStyleTypes.h"', "", "typedef enum {"}
    for _, name in ipairs(sorted_keys(PROPS)) do
        table.insert(out, "    UGStyleProp_" .. name .. ",")
    end
    table.insert(out, "} UGStyleProp;")
    table.insert(out, "")
    table.insert(out, "enum {")
    for _, name in ipairs(sorted_keys(ENUMS)) do
        for _, option in ipairs(ENUMS[name]) do
            table.insert(out, "    " .. enum_constant(name, option) .. ",")
        end
    end
    table.insert(out, "};")
    if #compiled.overrides > 0 then
        table.insert(out, "")
        table.insert(out, "enum {")
        for _, name in ipairs(compiled.overrides) do
            table.insert(out, "    UGStyleOverride_" .. name .. ",")
        end
        table.insert(out, "};")
    end
    table.insert(out, "")
    for _, variant in ipairs(compiled.variants) do
        table.insert(out, "extern const UGStyleVariant " .. variant.symbol .. ";")
    end
    return table.concat(out, "\n") .. "\n"
end

function emit_styles_source(compiled)
    local out = {'#import "UGStyles.h"', ""}
    for _, variant in ipairs(compiled.variants) do
        if #variant.entries == 0 then
            table.insert(out, "const UGStyleVariant " .. variant.symbol .. " = {NULL, 0};")
        else
            table.insert(out, "static const UGStyleEntry " .. variant.entries_symbol .. "[] = {")
            for _, item in ipairs(variant.entries) do
                local kind, value = value_text(item.parsed)
                local override = item.parsed.override and ("UGStyleOverride_" .. item.parsed.override) or "-1"
                table.insert(out, "    {UGStyleProp_" .. item.prop .. ", " .. kind .. ", " .. value .. ", " .. override .. "},")
            end
            table.insert(out, "};")
            table.insert(out, "const UGStyleVariant " .. variant.symbol .. " = {" .. variant.entries_symbol .. ", " .. #variant.entries .. "};")
        end
        table.insert(out, "")
    end
    return table.concat(out, "\n")
end

local PATH_NUMBERS = "^%s*(%a)([^%a]*)()"

function parse_path(text)
    local ops = {}
    local x, y, start_x, start_y = 0, 0, 0, 0
    local pos = 1
    while not text:match("^%s*$", pos) do
        local command, args, after = text:match(PATH_NUMBERS, pos)
        if not command then
            return nil, "the path is commands and numbers, found text at " .. pos
        end
        if not PATH_ARITY[command] then
            return nil, "only absolute commands M, L, C, Z, H and V are allowed, found '" .. command .. "'"
        end
        local values = {}
        for token in args:gmatch("[^%s,]+") do
            local number = tonumber(token)
            if not number then
                return nil, "'" .. token .. "' is not a number"
            end
            table.insert(values, number)
        end
        if #values ~= PATH_ARITY[command] then
            return nil, command .. " takes " .. PATH_ARITY[command] .. " numbers"
        end
        if #ops == 0 and command ~= "M" then
            return nil, "the path starts with M"
        end
        if command == "M" then
            x, y = values[1], values[2]
            start_x, start_y = x, y
            table.insert(ops, {op = "move", x = x, y = y})
        elseif command == "L" or command == "H" or command == "V" then
            if command ~= "V" then
                x = values[1]
            end
            if command ~= "H" then
                y = values[command == "V" and 1 or 2]
            end
            table.insert(ops, {op = "line", x = x, y = y})
        elseif command == "C" then
            table.insert(ops, {op = "curve", x1 = values[1], y1 = values[2], x2 = values[3], y2 = values[4], x = values[5], y = values[6]})
            x, y = values[5], values[6]
        else
            table.insert(ops, {op = "close"})
            x, y = start_x, start_y
        end
        pos = after
    end
    if #ops == 0 then
        return nil, "the path is empty"
    end
    return ops
end

function emit_path(name, text)
    if not name:match("^[%a_][%w_]*$") then
        return nil, "path names are identifiers"
    end
    local ops, message = parse_path(text)
    if not ops then
        return nil, message
    end
    local lines = {"CGPathRef UGStylePath_" .. name .. "(void) {", "    CGMutablePathRef path = CGPathCreateMutable();"}
    for _, op in ipairs(ops) do
        if op.op == "move" then
            table.insert(lines, string.format("    CGPathMoveToPoint(path, NULL, %s, %s);", number_text(op.x), number_text(op.y)))
        elseif op.op == "line" then
            table.insert(lines, string.format("    CGPathAddLineToPoint(path, NULL, %s, %s);", number_text(op.x), number_text(op.y)))
        elseif op.op == "curve" then
            table.insert(lines, string.format("    CGPathAddCurveToPoint(path, NULL, %s, %s, %s, %s, %s, %s);", number_text(op.x1), number_text(op.y1), number_text(op.x2), number_text(op.y2), number_text(op.x), number_text(op.y)))
        else
            table.insert(lines, "    CGPathCloseSubpath(path);")
        end
    end
    table.insert(lines, "    return path;")
    table.insert(lines, "}")
    return table.concat(lines, "\n") .. "\n"
end
