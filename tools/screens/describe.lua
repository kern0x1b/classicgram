local tdlib_schema = import("tools.tdlib.schema", {rootdir = path.join(os.scriptdir(), "..", "..")})
local tdlib_model = import("tools.tdlib.model", {rootdir = path.join(os.scriptdir(), "..", "..")})

local KINDS = {"value", "disclosure", "switch", "action", "destructive", "link", "choice", "subtitle", "avatar", "image", "text", "component"}

local KIND_FIELDS = {
    value = {value = true, copy = true, checked = true, destructive_title = true, disclosure = true, action = true, enabled = true, busy = true},
    disclosure = {action = true, value = true, destructive_title = true, title_style = true, detail_style = true},
    switch = {on = true, action = true, disabled = true, title_style = true},
    action = {action = true, enabled = true},
    destructive = {action = true, enabled = true},
    link = {action = true, tone = true, checked = true},
    choice = {choice = true},
    subtitle = {subtitle = true, action = true, title_style = true, detail_style = true, detail_lines = true, disclosure = true, checked = true, destructive_title = true},
    avatar = {avatar = true, subtitle = true, action = true, title_style = true, detail_style = true, detail_lines = true, disclosure = true, checked = true, destructive_title = true},
    image = {image = true, subtitle = true, action = true, title_style = true, detail_style = true, detail_lines = true, disclosure = true, checked = true, destructive_title = true},
    text = {value = true, changed = true, placeholder = true, keyboard = true, secure = true, numeric = true, email = true,
        limit = true, returns = true, fill = true, submit = true, focus = true, disabled = true, prefix = true,
        sanitize = true, debounce = true, exact = true},
    component = {slot = true, height = true, action = true},
}

local TEXT_STYLES = {default = "Default", system = "System", bold17 = "Bold17", regular15 = "Regular15", regular12 = "Regular12", regular16 = "Regular16"}
local MAX_DETAIL_LINES = 3

local LINK_TONES = {accent = "Accent", info = "Info"}

local ROW_FIELDS = {id = true, kind = true, title = true, visible = true}
local SECTION_FIELDS = {id = true, header = true, footer = true, footer_positive = true, footer_negative = true, rich_footer = true, rows = true, dynamic = true, visible = true,
    untitled_header = true, untitled_footer = true, reorder = true, remove = true, status = true, more = true, header_slot = true}
local MORE_FIELDS = {available = true, action = true}
local RICH_FOOTER_FIELDS = {source = true, link = true}
local STATUS_FIELDS = {loading = true, loading_text = true, failed = true, failed_text = true, empty_text = true}
local SCREEN_FIELDS = {style = true, typed = true, title = true, copied = true, sections = true, fidelity = true, done = true, editable = true,
    left = true, right = true, left_items = true, right_items = true, search = true, reveal_checked = true, intro = true,
    refresh = true, section_list = true, table_header = true,
    section_index = true, segmented = true, bottom_button = true, empty_state = true, data_source = true}
local SEGMENTED_FIELDS = {items = true, selected = true, select = true, placement = true, style = true, divided = true,
    background = true, inset = true, shown_above = true, touch = true}
local SEGMENTED_PLACEMENTS = {header = true, top = true, bar = true}
local SEGMENTED_BACKGROUNDS = {
    plate = "TGSegmentedBarBackgroundPlate",
    list = "TGSegmentedBarBackgroundList",
    scope = "TGSegmentedBarBackgroundScope",
}
local SEGMENTED_STYLES = {
    buttonGroup = "TGSegmentedStyleButtonGroup",
    scopePlates = "TGSegmentedStyleScopePlates",
    pillTabs = "TGSegmentedStylePillTabs",
}
local BOTTOM_BUTTON_FIELDS = {title = true, action = true, enabled = true, visible = true, destructive = true, positive = true}
local EMPTY_STATE_FIELDS = {title = true, text = true, image = true, button = true}
local EMPTY_BUTTON_FIELDS = {title = true, action = true}
local BAR_FIELDS = {title = true, action = true, enabled = true, busy = true, visible = true, bold = true}
local REFRESH_FIELDS = {action = true}
local STYLE_FIELDS = {source = true}
local SEARCH_FIELDS = {placeholder = true, changed = true, submitted = true, status = true, visible = true}
local REMOVE_FIELDS = {setter = true, title = true}
local MOVE = "^[a-z][A-Za-z0-9]*:[a-z][A-Za-z0-9]*:$"
local TEXT_FIELDS = {key = true, args = true}
local ARG_FIELDS = {format = true, source = true, missing = true}
local ARG_HINTS = {count = "%ld", text = "%@", date = "%@", relative = "%@"}
local ARG_PATTERNS = {count = "^%%l[du]$", text = "^%%@$", date = "^%%@$", relative = "^%%@$"}
local ARG_SIGNATURES = {count = "count", text = "value", date = "timestamp", relative = "timestamp"}
local TIMED_MISSING = {
    date = "a date needs the text to show when the date is missing",
    relative = "a relative time needs the text to show when the time is missing",
}
local REQUEST_FIELDS = {request = true, confirm = true, prompt = true, on_success = true, on_failure = true, alert = true}
local CONFIRM_FIELDS = {title = true, message = true, button = true}
local PROMPT_FIELDS = {title = true, message = true, placeholder = true, button = true, keyboard = true, initial = true}
local KEYBOARDS = {text = "Text", number = "Number"}
local TEXT_KEYBOARDS = {text = "Text", number = "Number", email = "Email"}
local SLOTS = {
    location_map = {data = "TGTableLocationMapData", minimum_height = 44, fields = {
        {name = "latitude", signature = "coordinate"},
        {name = "longitude", signature = "coordinate"},
    }},
    chart = {data = "TGTableChartData", minimum_height = 44, fields = {
        {name = "points", signature = "points"},
        {name = "leftDate", signature = "value"},
        {name = "rightDate", signature = "value"},
    }},
    disk_usage = {data = "TGTableDiskUsageData", minimum_height = 8, fields = {
        {name = "total", signature = "bytes"},
        {name = "free", signature = "bytes"},
        {name = "telegramBytes", signature = "optional_bytes"},
    }},
    profile = {data = "TGTableProfileHeaderData", minimum_height = 60, fields = {
        {name = "name", signature = "value"},
        {name = "status", signature = "value"},
        {name = "avatar", signature = "image"},
    }},
    call_summary = {data = "TGTableCallSummaryData", minimum_height = 60, fields = {
        {name = "title", signature = "value"},
        {name = "status", signature = "value"},
        {name = "live", signature = "bool"},
    }},
    story_preview = {data = "TGTableStoryPreviewData", minimum_height = 124, fields = {
        {name = "preview", signature = "image"},
    }},
}
local SANITIZERS = {username = "TGTableTextSanitizerUsername"}
local DEBOUNCE_FIELDS = {action = true, delay = true}
local MAX_DEBOUNCE_DELAY = 5
local PREFIX_FORBIDDEN = '[%c"\\]'
local CHOICE_FIELDS = {current = true, options = true, choose = true}
local NAVIGATION_FIELDS = {url = true, screen = true}
local OPTION_FIELDS = {title = true, value = true}
local SUCCESS_POLICIES = {reload = "TGTableRequestPolicyReload", pop = "TGTableRequestPolicyPop",
    alert = "TGTableRequestPolicyAlert"}
local FAILURE_POLICIES = {reload = "TGTableRequestPolicyReload", pop = "TGTableRequestPolicyPop",
    alert = "TGTableRequestPolicyAlert"}
local PRESET_FIELDS = {"separator", "alignment", "link_highlight", "appear", "untitled_header", "untitled_footer", "row_height"}
local UIKIT = "uikit"
local SOURCE_FIELDS = {source = true}
local AVATAR_FIELDS = {source = true, chat = true}

local FIDELITY_VALUES = {
    separator = {grouped = "TGTableSeparatorGrouped", none = "TGTableSeparatorNone", system = "TGTableSeparatorSystem"},
    alignment = {leading = "TGTableAlignmentLeading", system = "TGTableAlignmentSystem"},
    link_highlight = {white = "TGTableLinkHighlightWhite", system = "TGTableLinkHighlightSystem"},
    appear = {reload = "TGTableAppearReload", keep = "TGTableAppearKeep"},
}

local IDENTIFIER = "^[a-z][a-z0-9_]*$"
local GETTER = "^[a-z][A-Za-z0-9]*$"
local ACTION = "^[a-z][A-Za-z0-9]*$"
local SETTER = "^[a-z][A-Za-z0-9]*:$"
local LOCALIZATION_KEY = "^[%w%._]+$"

local SIGNATURE_NAMES = {
    table_style = "a table style getter",
    typed = "a getter returning a typed TDLib object of the data source",
    value = "a text getter",
    count = "an integer getter",
    request = "a request with a completion",
    request_setter = "a setter with a completion",
    request_text = "a text setter with a completion",
    bytes = "a byte count getter",
    optional_bytes = "a byte count getter that returns nil while the count is not known",
    timestamp = "a timestamp getter, seconds since 1970",
    user_id = "a user id getter",
    chat_id = "a chat id getter",
    image = "an image getter",
    text_setter = "a text setter",
    attributed_text = "an attributed text getter",
    link_setter = "a setter taking one link dictionary, ending in a colon like openLink:",
    bool = "a BOOL getter",
    array = "a rows getter",
    points = "a chart points getter",
    action = "an action",
    setter = "a BOOL setter",
    integer_setter = "an integer setter",
    move = "a method moving a row from one index to another",
    controller = "a view controller getter",
    coordinate = "a latitude or longitude getter",
    sections = "a getter returning the sections of the screen",
    index_titles = "a getter returning the section index titles",
    titles = "a getter returning the segment titles",
}

local ESCAPES = {n = "\n", t = "\t", ['"'] = '"', ["\\"] = "\\"}

local function unescape(text)
    return (text:gsub("\\(.)", function (character)
        return ESCAPES[character] or character
    end))
end

local function sorted_keys(tbl)
    local keys = {}
    for key in pairs(tbl) do
        table.insert(keys, key)
    end
    table.sort(keys, function (a, b)
        return tostring(a) < tostring(b)
    end)
    return keys
end

local function is_list(value)
    return type(value) == "table" and #value > 0
end

local function check_fields(context, tbl, allowed)
    for _, key in ipairs(sorted_keys(tbl)) do
        if not allowed[key] then
            raise(context .. ": unknown field '" .. tostring(key) .. "'")
        end
    end
end

function english_table(text)
    local strings = {}
    for line in text:gmatch("[^\n]+") do
        local key, value = line:match('^%s*"(.-)"%s*=%s*"(.*)";%s*$')
        if key then
            strings[key] = unescape(value)
        end
    end
    return strings
end


local function metric(context, setting, value)
    if value == UIKIT then
        return "TGTableFidelityUIKit"
    end
    if type(value) ~= "number" or value < 0 then
        raise(context .. ": " .. setting .. " must be a height in points or uikit, got '" .. tostring(value) .. "'")
    end
    return string.format("%g", value)
end

function fidelity_presets(tokens)
    if type(tokens) ~= "table" then
        raise("tokens/fidelity.lua must return the fidelity presets")
    end
    local presets = {}
    for _, name in ipairs(sorted_keys(tokens)) do
        local preset = tokens[name]
        local context = "fidelity preset '" .. name .. "'"
        if type(preset) ~= "table" then
            raise(context .. " must be a table of settings")
        end
        check_fields(context, preset, {separator = true, alignment = true, link_highlight = true, appear = true,
            untitled_header = true, untitled_footer = true, row_height = true})
        local model = {}
        for _, setting in ipairs(PRESET_FIELDS) do
            if preset[setting] == nil then
                raise(context .. ": " .. setting .. " must be stated")
            end
        end
        for _, setting in ipairs({"separator", "alignment", "link_highlight", "appear"}) do
            if FIDELITY_VALUES[setting][preset[setting]] == nil then
                raise(context .. ": " .. setting .. " must be " ..
                    table.concat(sorted_keys(FIDELITY_VALUES[setting]), " or ") .. ", got '" .. tostring(preset[setting]) .. "'")
            end
            model[setting] = FIDELITY_VALUES[setting][preset[setting]]
        end
        model.untitled_header = metric(context, "untitled_header", preset.untitled_header)
        model.untitled_footer = metric(context, "untitled_footer", preset.untitled_footer)
        model.row_height = metric(context, "row_height", preset.row_height)
        presets[name] = model
    end
    return presets
end

local function selector(context, field, value, pattern, what)
    if type(value) ~= "string" or not value:match(pattern) then
        raise(context .. ": " .. field .. " must name " .. what .. ", got '" .. tostring(value) .. "'")
    end
    return value
end

local function register(registry, context, name, signature, class)
    local known = registry[name]
    if known and known.signature ~= signature then
        raise(context .. ": selector '" .. name .. "' is used as " .. SIGNATURE_NAMES[known.signature] ..
            " and as " .. SIGNATURE_NAMES[signature])
    end
    if known and known.class ~= class then
        raise(context .. ": typed '" .. name .. "' is used as " .. tostring(known.class) .. " and as " .. tostring(class))
    end
    registry[name] = {name = name, signature = signature, class = class}
    return name
end

function type_index(text)
    local parsed = tdlib_schema.parse(text)
    local model = tdlib_model.build(parsed)
    local index = {}
    for class_name, members in pairs(parsed.classes) do
        local objc = model.class_class[class_name]
        index[objc] = {class = objc, single = #members == 1, properties = {}}
        if #members == 1 then
            for _, field in ipairs(members[1].fields) do
                index[objc].properties[tdlib_model.property_name(field.name)] = tdlib_model.parse_type(field.type)
            end
        end
    end
    return index
end

local TYPED_CLASS = "^TD[A-Z][A-Za-z0-9]*$"
local TYPED_PATH = "^([a-z][A-Za-z0-9]*)%.([a-z][A-Za-z0-9]*)$"
local INTEGER_KINDS = {Int32 = true, Int53 = true, Int64 = true}
local TYPED_WANTS = {
    bool = {text = "a Bool", check = function(kind) return kind.primitive == "Bool" end},
    value = {text = "a String", check = function(kind) return kind.primitive == "String" end},
    timestamp = {text = "an int32 or int64 timestamp", check = function(kind) return INTEGER_KINDS[kind.primitive] end},
    bytes = {text = "an int32 or int64 byte count", check = function(kind) return INTEGER_KINDS[kind.primitive] end},
    count = {text = "an int32 or int64 count", check = function(kind) return INTEGER_KINDS[kind.primitive] end},
}

local function typed_of(context, value, types)
    local typed = {}
    if value == nil then
        return typed
    end
    if type(value) ~= "table" then
        raise(context .. ": typed is a table naming each object, like typed = {session = \"TDSession\"}")
    end
    if types == nil then
        raise(context .. ": typed needs the TDLib schema")
    end
    for name, class in pairs(value) do
        if type(name) ~= "string" or not name:match(GETTER) then
            raise(context .. ": a typed name must be lower camel case, got '" .. tostring(name) .. "'")
        end
        if type(class) ~= "string" or not class:match(TYPED_CLASS) then
            raise(context .. " typed " .. name .. ": must name a TDLib class such as \"TDSession\", got '" .. tostring(class) .. "'")
        end
        local info = types[class]
        if info == nil then
            raise(context .. " typed " .. name .. ": '" .. class .. "' is not a TDLib class")
        end
        if not info.single then
            raise(context .. " typed " .. name .. ": '" .. class .. "' has several constructors, a typed object needs one")
        end
        typed[name] = info
    end
    return typed
end

local function is_path(value)
    return type(value) == "string" and value:find(".", 1, true) ~= nil
end

local function typed_path(context, field, value, state, signature)
    local subject, property = value:match(TYPED_PATH)
    if not subject then
        raise(context .. ": " .. field .. " must name a getter or a typed property such as session.deviceModel, got '" .. value .. "'")
    end
    local info = state.typed[subject]
    if info == nil then
        raise(context .. ": " .. field .. " reads '" .. value .. "', but the screen declares no typed '" .. subject ..
            "' (typed = {" .. subject .. " = \"TD...\"})")
    end
    local kind = info.properties[property]
    if kind == nil then
        raise(context .. ": " .. field .. " '" .. value .. "': " .. info.class .. " has no property '" .. property .. "'")
    end
    local wanted = TYPED_WANTS[signature]
    if kind.depth > 0 or not wanted.check(kind) then
        raise(context .. ": " .. field .. " '" .. value .. "' is " .. (kind.depth > 0 and "a vector of " or "") ..
            (kind.primitive or kind.element) .. ", " .. wanted.text .. " is needed")
    end
    register(state.registry, context, subject, "typed", info.class)
    return value
end

local function source_name(context, field, value, state, signature, what)
    if is_path(value) then
        return typed_path(context, field, value, state, signature)
    end
    return register(state.registry, context, selector(context, field, value, GETTER, what), signature)
end

local function flag_of(context, field, value, registry)
    if type(value) == "boolean" then
        return value
    end
    return register(registry, context, selector(context, field, value, GETTER,
        "a BOOL getter of the data source, or true or false"), "bool")
end

local function specifiers(text)
    local found = {}
    for spec in text:gsub("%%%%", ""):gsub("%%%d+%$", "%%"):gmatch("%%[%-%+ #0]*%d*%.?%d*[hlLqjzt]*[%a@]") do
        table.insert(found, spec)
    end
    return found
end

local localized

local function sentence_arguments(context, key, text, args, registry, english)
    local given = args or {}
    if type(given) ~= "table" then
        raise(context .. ": args must be a list of {format = ..., source = ...}")
    end
    local specs = specifiers(text)
    if #specs ~= #given then
        raise(string.format("%s: key '%s' has %d format(s) and %d argument(s), they must match",
            context, key, #specs, #given))
    end
    local result = {}
    for index, arg in ipairs(given) do
        local argument = string.format("%s, argument %d of key '%s'", context, index, key)
        if type(arg) ~= "table" then
            raise(argument .. " must be a table {format = ..., source = ...}")
        end
        check_fields(argument, arg, ARG_FIELDS)
        if ARG_PATTERNS[arg.format] == nil then
            raise(argument .. ": format must be count, text, date or relative, got '" .. tostring(arg.format) .. "'")
        end
        if not specs[index]:match(ARG_PATTERNS[arg.format]) then
            raise(string.format("%s: is %s and needs %s, the text has %s",
                argument, arg.format, ARG_HINTS[arg.format], specs[index]))
        end
        local source = selector(argument, "source", arg.source, GETTER, "a getter of the data source")
        local item = {format = arg.format, source = register(registry, argument, source, ARG_SIGNATURES[arg.format])}
        if TIMED_MISSING[arg.format] then
            if arg.missing == nil then
                raise(argument .. ": " .. TIMED_MISSING[arg.format] .. ", missing = {key = ...}")
            end
            item.missing = localized(argument .. " missing", arg.missing, english, registry)
        elseif arg.missing ~= nil then
            raise(argument .. ": only a date or a relative time takes a missing text")
        end
        table.insert(result, item)
    end
    return result
end

function localized(context, value, english, registry)
    if type(value) ~= "table" then
        raise(context .. ": a localized text must be a table with a key, {key = \"Section.Name\"}")
    end
    check_fields(context, value, TEXT_FIELDS)
    if type(value.key) ~= "string" or not value.key:match(LOCALIZATION_KEY) then
        raise(context .. ": a localized text needs a key such as Section.Name")
    end
    local text = english[value.key]
    if text == nil then
        raise(context .. ": key '" .. value.key .. "' is not in Localizable.strings")
    end
    local result = {key = value.key, english = text}
    local args = sentence_arguments(context, value.key, text, value.args, registry, english)
    if #args > 0 then
        result.args = args
    end
    return result
end

local function has_entries(tbl)
    for _ in pairs(tbl) do
        return true
    end
    return false
end

local function policies(context, name, value, allowed)
    if type(value) ~= "table" or (#value == 0 and has_entries(value)) then
        raise(context .. ": " .. name .. " must be a list of policies, {} for none")
    end
    local names, seen = {}, {}
    for _, policy in ipairs(value) do
        if allowed[policy] == nil then
            raise(context .. ": " .. name .. " takes " .. table.concat(sorted_keys(allowed), " or ") ..
                ", got '" .. tostring(policy) .. "'")
        end
        if seen[policy] then
            raise(context .. ": " .. name .. " repeats '" .. policy .. "'")
        end
        seen[policy] = true
        table.insert(names, allowed[policy])
    end
    return names
end

local function text_source(context, value, registry)
    if type(value) ~= "table" then
        raise(context .. ": a text must be a localized table or a source table")
    end
    if value.source ~= nil then
        check_fields(context, value, SOURCE_FIELDS)
        return {source = register(registry, context, selector(context, "source", value.source, GETTER,
            "a method of the data source"), "value")}
    end
    return nil
end

local function optional_text(context, value, english, registry)
    if value == nil then
        return nil
    end
    local source = text_source(context, value, registry)
    if source then
        return source
    end
    return localized(context, value, english, registry)
end

local function is_text_source(value)
    return type(value) == "table" and value.source ~= nil
end

local function request_action(context, value, state, english, switch)
    check_fields(context .. " action", value, REQUEST_FIELDS)
    local base
    if switch then
        base = selector(context .. " action", "request", value.request, SETTER,
            "a setter taking one BOOL, ending in a colon like setSomething:")
    elseif value.prompt ~= nil then
        base = selector(context .. " action", "request", value.request, SETTER,
            "a setter taking one text, ending in a colon like setSomething:")
    else
        base = selector(context .. " action", "request", value.request, ACTION,
            "an action of the data source with no argument")
    end
    local success = policies(context .. " action", "on_success", value.on_success, SUCCESS_POLICIES)
    local failure = policies(context .. " action", "on_failure", value.on_failure, FAILURE_POLICIES)
    local alerts = false
    for _, policy in ipairs(success) do
        alerts = alerts or policy == "TGTableRequestPolicyAlert"
    end
    for _, policy in ipairs(failure) do
        alerts = alerts or policy == "TGTableRequestPolicyAlert"
    end
    if alerts and value.alert == nil then
        raise(context .. " action: an alert policy needs an alert text, {key = \"Section.Name\"} or {source = \"getter\"}")
    end
    if value.alert ~= nil and not alerts then
        raise(context .. " action: an alert text is given but no policy shows an alert")
    end
    local alert_text = optional_text(context .. " action alert", value.alert, english, state.registry)
    local confirm = nil
    if value.confirm ~= nil then
        if switch then
            raise(context .. " action: a switch cannot confirm, a confirmation is asked before a press")
        end
        check_fields(context .. " confirm", value.confirm, CONFIRM_FIELDS)
        if value.confirm.button == nil then
            raise(context .. " confirm: needs a button, a localized text")
        end
        confirm = {
            message = value.confirm.message ~= nil and localized(context .. " confirm message", value.confirm.message, english, state.registry) or nil,
            button = localized(context .. " confirm button", value.confirm.button, english, state.registry),
        }
        if value.confirm.title ~= nil then
            confirm.title = localized(context .. " confirm title", value.confirm.title, english, state.registry)
        end
    end
    local prompt = nil
    if value.prompt ~= nil then
        if switch then
            raise(context .. " action: a switch cannot prompt, a prompt asks for text before a press")
        end
        if confirm ~= nil then
            raise(context .. " action: a request confirms or prompts, not both")
        end
        check_fields(context .. " prompt", value.prompt, PROMPT_FIELDS)
        if value.prompt.message == nil or value.prompt.button == nil then
            raise(context .. " prompt: needs a message and a button, both localized texts")
        end
        prompt = {
            message = optional_text(context .. " prompt message", value.prompt.message, english, state.registry),
            button = localized(context .. " prompt button", value.prompt.button, english, state.registry),
        }
        if value.prompt.title ~= nil then
            prompt.title = localized(context .. " prompt title", value.prompt.title, english, state.registry)
        end
        if value.prompt.placeholder ~= nil then
            prompt.placeholder = localized(context .. " prompt placeholder", value.prompt.placeholder, english, state.registry)
        end
        prompt.keyboard = KEYBOARDS[value.prompt.keyboard or "text"]
        if prompt.keyboard == nil then
            raise(context .. " prompt: keyboard must be text or number, got '" .. tostring(value.prompt.keyboard) .. "'")
        end
        if value.prompt.initial ~= nil then
            prompt.initial = register(state.registry, context, selector(context .. " prompt", "initial", value.prompt.initial, GETTER,
                "a text getter of the data source"), "value")
        end
    end
    local name
    if switch then
        name = register(state.registry, context, base, "request_setter")
    elseif prompt ~= nil then
        name = register(state.registry, context, base, "request_text")
    else
        name = register(state.registry, context, base .. "WithCompletion:", "request")
    end
    return {selector = name, success = success, failure = failure, alert = alert_text, confirm = confirm, prompt = prompt}
end

local function navigation_action(context, value, state, switch)
    check_fields(context .. " action", value, NAVIGATION_FIELDS)
    if (value.url ~= nil) == (value.screen ~= nil) then
        raise(context .. " action: a navigation names one of url or screen")
    end
    if switch then
        raise(context .. " action: a switch cannot open a URL or push a screen")
    end
    if value.url ~= nil then
        return {navigation = {kind = "url", selector = register(state.registry, context,
            selector(context .. " action", "url", value.url, GETTER, "a text getter of the data source returning the URL"),
            "value")}}
    end
    return {navigation = {kind = "screen", selector = register(state.registry, context,
        selector(context .. " action", "screen", value.screen, GETTER, "a getter of the data source returning a view controller"),
        "controller")}}
end

local function action_of(context, value, state, english, switch)
    if type(value) == "table" then
        if value.url ~= nil or value.screen ~= nil then
            return navigation_action(context, value, state, switch)
        end
        return {request = request_action(context, value, state, english, switch)}
    end
    if switch then
        return {action = register(state.registry, context, selector(context, "action", value, SETTER,
            "a setter taking one BOOL, ending in a colon like setSomething:"), "setter")}
    end
    return {action = register(state.registry, context, selector(context, "action", value, ACTION,
        "an action of the data source with no argument"), "action")}
end

local function assign(model, fields)
    for key, value in pairs(fields) do
        model[key] = value
    end
end

local function screen_title(context, value, english, registry)
    if type(value) == "table" and value.source ~= nil then
        check_fields(context, value, SOURCE_FIELDS)
        return {source = register(registry, context, selector(context, "source", value.source, GETTER,
            "a method of the data source"), "value")}
    end
    return localized(context, value, english, registry)
end

local function fidelity_of(context, value, presets)
    if value == nil then
        raise(context .. ": a screen must name its fidelity preset from tokens/fidelity.lua, how it matches the original")
    end
    if type(value) == "table" then
        raise(context .. ": fidelity is a preset name from tokens/fidelity.lua, a table of settings is not allowed")
    end
    if type(value) ~= "string" then
        raise(context .. ": fidelity must be a preset name, got '" .. tostring(value) .. "'")
    end
    local preset = presets[value]
    if preset == nil then
        raise(context .. ": fidelity preset '" .. value .. "' is not in tokens/fidelity.lua, the presets are " ..
            table.concat(sorted_keys(presets), ", "))
    end
    return preset
end

local function has_link_row(sections)
    for _, section in ipairs(sections) do
        for _, row in ipairs(section.rows or {}) do
            if row.kind == "link" then
                return true
            end
        end
    end
    return false
end

local FORMAT_FIELDS = {source = true, format = true, missing = true}
local FORMAT_SIGNATURES = {bytes = "bytes", on_off = "bool", date = "timestamp", relative = "timestamp"}

local function value_source(context, value, english, registry)
    if type(value) == "string" then
        return value, nil, nil
    end
    if type(value) ~= "table" then
        raise(context .. ": a value is a getter name or {source = \"getter\", format = \"bytes\", \"on_off\", \"date\" or \"relative\"}")
    end
    check_fields(context .. " value", value, FORMAT_FIELDS)
    if value.source == nil or value.format == nil then
        raise(context .. " value: needs a source getter and a format")
    end
    if FORMAT_SIGNATURES[value.format] == nil then
        raise(context .. " value: format must be bytes, on_off, date or relative, got '" .. tostring(value.format) .. "'")
    end
    if TIMED_MISSING[value.format] then
        if value.missing == nil then
            raise(context .. " value: " .. TIMED_MISSING[value.format] .. ", missing = {key = ...}")
        end
        return value.source, value.format, localized(context .. " value missing", value.missing, english, registry)
    end
    if value.missing ~= nil then
        raise(context .. " value: only a date or a relative time takes a missing text")
    end
    return value.source, value.format, nil
end

local function choice_of(context, value, english, registry)
    if type(value) ~= "table" then
        raise(context .. ": a choice row needs a choice table with current, options and choose")
    end
    check_fields(context .. " choice", value, CHOICE_FIELDS)
    if value.current == nil or value.options == nil or value.choose == nil then
        raise(context .. " choice: needs current, options and choose")
    end
    if not is_list(value.options) then
        raise(context .. " choice: options must be a list of {title = ..., value = ...}")
    end
    local choice = {
        current = register(registry, context, selector(context .. " choice", "current", value.current, GETTER,
            "an integer getter of the data source"), "count"),
        choose = register(registry, context, selector(context .. " choice", "choose", value.choose, SETTER,
            "an integer setter taking one integer, ending in a colon like setSomething:"), "integer_setter"),
        options = {},
    }
    local values = {}
    for index, option in ipairs(value.options) do
        local option_context = string.format("%s choice, option %d", context, index)
        if type(option) ~= "table" then
            raise(option_context .. " must be a table {title = ..., value = ...}")
        end
        check_fields(option_context, option, OPTION_FIELDS)
        if type(option.value) ~= "number" or option.value ~= math.floor(option.value) then
            raise(option_context .. ": value must be a whole number, got '" .. tostring(option.value) .. "'")
        end
        if values[option.value] then
            raise(string.format("%s: value %d is used twice", option_context, option.value))
        end
        values[option.value] = true
        table.insert(choice.options, {
            title = localized(option_context .. " title", option.title, english, registry),
            value = option.value,
        })
    end
    return choice
end

local function text_style_of(context, field, value)
    if value == nil then
        return "Default"
    end
    if type(value) ~= "string" or TEXT_STYLES[value] == nil then
        raise(string.format("%s: %s must be default, system, bold17, regular15, regular12 or regular16, got '%s'", context, field, tostring(value)))
    end
    return TEXT_STYLES[value]
end

local function styled_of(context, row)
    if row.title_style == nil and row.detail_style == nil and row.detail_lines == nil and row.disclosure == nil then
        return nil
    end
    local lines = 1
    if row.detail_lines ~= nil then
        if type(row.detail_lines) ~= "number" or row.detail_lines ~= math.floor(row.detail_lines)
            or row.detail_lines < 1 or row.detail_lines > MAX_DETAIL_LINES then
            raise(string.format("%s: detail_lines must be a whole number from 1 to %d, got '%s'", context, MAX_DETAIL_LINES, tostring(row.detail_lines)))
        end
        lines = row.detail_lines
    end
    if row.disclosure ~= nil and type(row.disclosure) ~= "boolean" then
        raise(context .. ": disclosure must be true or false")
    end
    return {
        title = text_style_of(context, "title_style", row.title_style),
        detail = text_style_of(context, "detail_style", row.detail_style),
        lines = lines,
        disclosed = row.disclosure == true,
    }
end

local function slot_fields_of(context, slot_name, source, state)
    local spec = SLOTS[slot_name]
    state.slot_classes[spec.data] = true
    local fields = {}
    for _, field in ipairs(spec.fields) do
        if source[field.name] == nil then
            raise(context .. ": a " .. slot_name .. " slot needs " .. field.name .. " = \"getter\"")
        end
        table.insert(fields, {name = field.name, getter = register(state.registry, context,
            selector(context, field.name, source[field.name], GETTER, SIGNATURE_NAMES[field.signature] .. " of the data source"),
            field.signature)})
    end
    return fields
end

local function header_slot_of(context, label, source, state)
    if type(source) ~= "table" then
        raise(context .. ": " .. label .. " must be a table with slot, height and the slot's getters")
    end
    local slot_name = source.slot
    local spec = SLOTS[slot_name]
    if spec == nil then
        raise(context .. " " .. label .. ": slot must be one of " .. table.concat(sorted_keys(SLOTS), ", ") ..
            ", got '" .. tostring(slot_name) .. "'")
    end
    local allowed = {slot = true, height = true}
    for _, field in ipairs(spec.fields) do
        allowed[field.name] = true
    end
    check_fields(context .. " " .. label, source, allowed)
    local height = source.height
    if type(height) ~= "number" or height < spec.minimum_height or height ~= math.floor(height) then
        raise(string.format("%s %s: height must be a whole number of points, at least %d", context, label, spec.minimum_height))
    end
    return {height = height, data_class = spec.data,
        slot_fields = slot_fields_of(context .. " " .. label, slot_name, source, state)}
end

local function validate_row(screen_name, row, english, state)
    local id = type(row) == "table" and row.id or "?"
    local context = string.format("screen '%s', row '%s'", screen_name, tostring(id))
    if type(row) ~= "table" then
        raise(string.format("screen '%s': a row must be a table", screen_name))
    end
    local kind = row.kind
    local known = false
    for _, candidate in ipairs(KINDS) do
        if candidate == kind then
            known = true
        end
    end
    if not known then
        raise(context .. ": kind must be one of value, disclosure, switch, action, destructive, link, choice, subtitle, avatar, image, text, component")
    end
    local allowed = {}
    for key in pairs(ROW_FIELDS) do
        allowed[key] = true
    end
    for key in pairs(KIND_FIELDS[kind]) do
        allowed[key] = true
    end
    if kind == "destructive" and (row.value ~= nil or row.copy ~= nil or row.on ~= nil) then
        raise(context .. ": a destructive action is the red plate and shows no value, so it takes no value, copy or on")
    end
    if row.tone ~= nil and kind == "destructive" then
        raise(context .. ": a destructive action is the red plate and cannot take a tone, so it cannot be styled as a normal row")
    end
    if row.tone ~= nil and kind ~= "link" then
        raise(context .. ": only a link row takes a tone, a " .. kind .. " row is styled by its kind")
    end
    if kind == "link" then
        if row.tone == nil then
            raise(context .. ": a link row needs a tone, accent or info")
        end
        if row.tone == "destructive" then
            raise(context .. ": a destructive action is the red plate, not a text link")
        end
        if not LINK_TONES[row.tone] then
            raise(context .. ": tone must be accent or info, got '" .. tostring(row.tone) .. "'")
        end
    end
    if kind == "component" then
        local spec = SLOTS[row.slot]
        if spec == nil then
            raise(context .. ": slot must be one of " .. table.concat(sorted_keys(SLOTS), ", ") ..
                ", got '" .. tostring(row.slot) .. "'")
        end
        for _, field in ipairs(spec.fields) do
            allowed[field.name] = true
        end
    end
    check_fields(context, row, allowed)
    if type(row.id) ~= "string" or not row.id:match(IDENTIFIER) then
        raise(string.format("screen '%s': a row id must be lower snake case, got '%s'", screen_name, tostring(row.id)))
    end
    if state.ids[row.id] then
        raise(context .. ": the row id is used twice in this screen")
    end
    state.ids[row.id] = true
    local model = {id = row.id, kind = kind}
    if type(row.title) == "table" and row.title.source ~= nil then
        model.title = text_source(context .. " title", row.title, state.registry)
    elseif row.title ~= nil or (kind ~= "text" and kind ~= "component") then
        model.title = localized(context .. " title", row.title, english, state.registry)
    end
    if row.visible ~= nil then
        model.visible = source_name(context, "visible", row.visible, state, "bool", "a BOOL getter of the data source")
    end
    if kind == "value" then
        if row.value == nil then
            raise(context .. ": a value row needs a value selector")
        end
        local source, format, missing = value_source(context, row.value, english, state.registry)
        model.format = format
        model.missing = missing
        model.value = source_name(context, "value", source, state, format and FORMAT_SIGNATURES[format] or "value",
            "a getter of the data source")
        model.styled = styled_of(context, row)
        if row.copy ~= nil then
            if type(row.copy) ~= "boolean" then
                raise(context .. ": copy must be true or false")
            end
            if row.copy and not state.copied then
                raise(context .. ": a copyable row needs the screen's copied text")
            end
            model.copy = row.copy
            state.copies = state.copies + (row.copy and 1 or 0)
        end
        if row.action ~= nil then
            if row.copy then
                raise(context .. ": a copyable row cannot also be tappable")
            end
            model.action = register(state.registry, context, selector(context, "action", row.action, ACTION,
                "an action of the data source with no argument"), "action")
        end
        if row.enabled ~= nil then
            if row.action == nil then
                raise(context .. ": enabled needs an action, the tap that it enables")
            end
            model.enabled = register(state.registry, context, selector(context, "enabled", row.enabled, GETTER,
                "a BOOL getter of the data source, true while the row can be tapped"), "bool")
        end
        if row.busy ~= nil then
            model.busy = register(state.registry, context, selector(context, "busy", row.busy, GETTER,
                "a BOOL getter of the data source, true while the row shows a spinner in place of its value"), "bool")
        end
    elseif kind == "disclosure" then
        if row.value ~= nil then
            local source, format, missing = value_source(context, row.value, english, state.registry)
            model.format = format
            model.missing = missing
            model.value = register(state.registry, context, selector(context, "value", source, GETTER,
                "a getter of the data source"), format and FORMAT_SIGNATURES[format] or "value")
        end
        model.styled = styled_of(context, row)
        assign(model, action_of(context, row.action, state, english, false))
    elseif kind == "switch" then
        if row.on == nil then
            raise(context .. ": a switch row needs an on selector")
        end
        if row.action == nil then
            raise(context .. ": a switch row has no action selector, the setter that receives the new state")
        end
        model.on = source_name(context, "on", row.on, state, "bool", "a BOOL getter of the data source")
        if row.disabled ~= nil then
            model.disabled = register(state.registry, context, selector(context, "disabled", row.disabled, GETTER,
                "a BOOL getter of the data source, true while the switch cannot be changed"), "bool")
        end
        model.styled = styled_of(context, row)
        assign(model, action_of(context, row.action, state, english, true))
    elseif kind == "choice" then
        model.choice = choice_of(context, row.choice, english, state.registry)
    elseif kind == "link" then
        if row.action == nil then
            raise(context .. ": a link row has no action selector")
        end
        model.tone = LINK_TONES[row.tone]
        assign(model, action_of(context, row.action, state, english, false))
    elseif kind == "avatar" then
        if type(row.avatar) ~= "table" or row.avatar.source == nil then
            raise(context .. ": an avatar row needs avatar = {source = \"getter\"} naming the user id or, with chat = true, the chat id")
        end
        check_fields(context .. " avatar", row.avatar, AVATAR_FIELDS)
        if row.avatar.chat ~= nil and row.avatar.chat ~= true then
            raise(context .. " avatar: chat must be true when it is given")
        end
        model.avatar_chat = row.avatar.chat == true
        model.avatar = register(state.registry, context, selector(context, "avatar", row.avatar.source, GETTER,
            "a method of the data source"), model.avatar_chat and "chat_id" or "user_id")
        model.subtitle = optional_text(context .. " subtitle", row.subtitle, english, state.registry)
        model.styled = styled_of(context, row)
        if row.action ~= nil then
            assign(model, action_of(context, row.action, state, english, false))
        end
    elseif kind == "image" then
        if type(row.image) ~= "table" or row.image.source == nil then
            raise(context .. ": an image row needs image = {source = \"getter\"} naming the image")
        end
        check_fields(context .. " image", row.image, SOURCE_FIELDS)
        model.image = register(state.registry, context, selector(context, "image", row.image.source, GETTER,
            "a method of the data source"), "image")
        model.subtitle = optional_text(context .. " subtitle", row.subtitle, english, state.registry)
        model.styled = styled_of(context, row)
        if row.action ~= nil then
            assign(model, action_of(context, row.action, state, english, false))
        end
    elseif kind == "subtitle" then
        if row.subtitle == nil then
            raise(context .. ": a subtitle row needs a subtitle, a localized text or {source = \"getter\"}")
        end
        model.subtitle = optional_text(context .. " subtitle", row.subtitle, english, state.registry)
        model.styled = styled_of(context, row)
        if row.action ~= nil then
            assign(model, action_of(context, row.action, state, english, false))
        end
    elseif kind == "text" then
        if row.value == nil then
            raise(context .. ": a text row needs a value selector, a getter returning the text")
        end
        if row.changed == nil then
            raise(context .. ": a text row needs a changed selector, the setter that receives each edit")
        end
        model.value = register(state.registry, context, selector(context, "value", row.value, GETTER,
            "a text getter of the data source"), "value")
        model.changed = register(state.registry, context, selector(context, "changed", row.changed, SETTER,
            "a setter taking one text, ending in a colon like setSomething:"), "text_setter")
        model.placeholder = optional_text(context .. " placeholder", row.placeholder, english, state.registry)
        if row.keyboard ~= nil then
            if TEXT_KEYBOARDS[row.keyboard] == nil then
                raise(context .. ": keyboard must be text, number or email, got '" .. tostring(row.keyboard) .. "'")
            end
            if row.numeric ~= nil or row.email ~= nil then
                raise(context .. ": keyboard is a fixed keyboard; numeric and email choose it from a getter, give one or the other")
            end
            model.numeric = row.keyboard == "number"
            model.email = row.keyboard == "email"
        end
        if row.numeric ~= nil then
            model.numeric = flag_of(context, "numeric", row.numeric, state.registry)
        end
        if row.email ~= nil then
            model.email = flag_of(context, "email", row.email, state.registry)
        end
        if row.limit ~= nil then
            if type(row.limit) ~= "number" or row.limit < 1 or row.limit ~= math.floor(row.limit) then
                raise(context .. ": limit must be a whole number of characters, above zero")
            end
            model.limit = row.limit
        end
        if row.returns ~= nil then
            if row.returns ~= "next" and row.returns ~= "done" then
                raise(context .. ": returns must be next or done, got '" .. tostring(row.returns) .. "'")
            end
            model.returns_next = row.returns == "next"
        end
        if row.fill ~= nil then
            if type(row.fill) ~= "boolean" then
                raise(context .. ": fill must be true or false")
            end
            model.fill = row.fill
        end
        if row.focus ~= nil then
            if type(row.focus) ~= "boolean" then
                raise(context .. ": focus must be true or false")
            end
            model.focus = row.focus
        end
        if row.submit ~= nil then
            model.submit = register(state.registry, context, selector(context, "submit", row.submit, ACTION,
                "an action of the data source with no argument"), "action")
        end
        if row.secure ~= nil then
            model.secure = flag_of(context, "secure", row.secure, state.registry)
        end
        if row.disabled ~= nil then
            model.disabled = register(state.registry, context, selector(context, "disabled", row.disabled, GETTER,
                "a BOOL getter of the data source, true while the field is disabled"), "bool")
        end
        if row.prefix ~= nil then
            if type(row.prefix) ~= "string" or row.prefix == "" or row.prefix:find(PREFIX_FORBIDDEN) then
                raise(context .. ": prefix must be a short plain string such as t.me/, with no quotes, backslashes or control characters")
            end
            model.prefix = row.prefix
        end
        if row.exact ~= nil then
            if row.exact ~= true then
                raise(context .. ": exact must be true when it is given, a field with no autocorrection")
            end
            model.exact = true
        end
        if row.sanitize ~= nil then
            if SANITIZERS[row.sanitize] == nil then
                raise(context .. ": sanitize must be username, got '" .. tostring(row.sanitize) .. "'")
            end
            model.sanitizer = SANITIZERS[row.sanitize]
        end
        if row.debounce ~= nil then
            if type(row.debounce) ~= "table" then
                raise(context .. ": debounce must be a table with an action and a delay in seconds")
            end
            check_fields(context .. " debounce", row.debounce, DEBOUNCE_FIELDS)
            if type(row.debounce.delay) ~= "number" or row.debounce.delay <= 0 or row.debounce.delay > MAX_DEBOUNCE_DELAY then
                raise(context .. " debounce: delay must be a number of seconds above zero and at most " .. MAX_DEBOUNCE_DELAY)
            end
            model.debounce_delay = row.debounce.delay
            model.debounce = register(state.registry, context, selector(context .. " debounce", "action", row.debounce.action, ACTION,
                "an action of the data source with no argument"), "action")
        end
        if model.prefix ~= nil and model.fill ~= true then
            raise(context .. ": a prefix sits in a full-width row, so it needs fill = true")
        end
    elseif kind == "component" then
        if model.title ~= nil then
            raise(context .. ": a component row has no title, the component is the whole row")
        end
        local spec = SLOTS[row.slot]
        if type(row.height) ~= "number" or row.height < spec.minimum_height or row.height ~= math.floor(row.height) then
            raise(string.format("%s: height must be a whole number of points, at least %d", context, spec.minimum_height))
        end
        model.height = row.height
        model.data_class = spec.data
        model.slot_fields = slot_fields_of(context, row.slot, row, state)
        if row.action ~= nil then
            assign(model, action_of(context, row.action, state, english, false))
        end
    else
        if row.action == nil then
            raise(context .. ": a " .. kind .. " row has no action selector")
        end
        assign(model, action_of(context, row.action, state, english, false))
        if row.enabled ~= nil then
            model.enabled = register(state.registry, context, selector(context, "enabled", row.enabled, GETTER,
                "a BOOL getter of the data source"), "bool")
        end
    end
    if row.checked ~= nil then
        model.checked = register(state.registry, context, selector(context, "checked", row.checked, GETTER,
            "a BOOL getter of the data source"), "bool")
    end
    if row.destructive_title ~= nil then
        model.destructive_title = register(state.registry, context, selector(context, "destructive_title", row.destructive_title, GETTER,
            "a BOOL getter of the data source, true while the title is drawn in the destructive colour"), "bool")
    end
    return model
end

local function bar_item_of(context, value, english, registry, default_bold)
    if value == nil then
        return nil
    end
    if type(value) ~= "table" then
        raise(context .. " must be a table with a title and an action")
    end
    check_fields(context, value, BAR_FIELDS)
    if value.bold ~= nil and type(value.bold) ~= "boolean" and type(value.bold) ~= "string" then
        raise(context .. ": bold must be true, false or a BOOL getter of the data source, got '" .. tostring(value.bold) .. "'")
    end
    if value.title == nil and value.action == nil and value.busy == nil then
        raise(context .. ": a bar item needs a title and an action, or a busy getter that shows a spinner")
    end
    if (value.title == nil) ~= (value.action == nil) then
        raise(context .. ": a bar item with a title needs an action, and an action needs a title")
    end
    if value.visible ~= nil and value.title == nil then
        raise(context .. ": visible hides a bar item with a title and an action, so the item needs a title")
    end
    local item = {}
    if value.bold == nil then
        item.bold = default_bold
    elseif type(value.bold) == "string" then
        item.bold = register(registry, context, selector(context, "bold", value.bold, GETTER,
            "a BOOL getter of the data source, true while the item is bold"), "bool")
    else
        item.bold = value.bold
    end
    if value.title ~= nil then
        item.title = optional_text(context .. " title", value.title, english, registry)
        item.action = register(registry, context, selector(context, "action", value.action, ACTION,
            "an action of the data source with no argument"), "action")
    end
    if value.visible ~= nil then
        item.hidden = register(registry, context, selector(context, "visible", value.visible, GETTER,
            "a BOOL getter of the data source, true while the item is shown"), "bool")
    end
    if value.busy ~= nil then
        item.busy = register(registry, context, selector(context, "busy", value.busy, GETTER,
            "a BOOL getter of the data source"), "bool")
    end
    if value.enabled ~= nil then
        item.enabled = register(registry, context, selector(context, "enabled", value.enabled, GETTER,
            "a BOOL getter of the data source"), "bool")
    end
    return item
end

local function bar_items_of(context, single, list, default_bold, english, registry)
    if single ~= nil and list ~= nil then
        raise(context .. ": give one bar item or a list of bar items, not both")
    end
    if list == nil then
        local item = bar_item_of(context, single, english, registry, default_bold)
        return item and {item} or {}
    end
    if not is_list(list) then
        raise(context .. " items must be a non-empty list of bar items")
    end
    local items = {}
    for index, value in ipairs(list) do
        items[index] = bar_item_of(context .. " items " .. index, value, english, registry, default_bold)
    end
    return items
end

local function validate_section(screen_name, section, english, state)
    local context = string.format("screen '%s', section '%s'", screen_name, tostring(type(section) == "table" and section.id or "?"))
    if type(section) ~= "table" then
        raise(string.format("screen '%s': a section must be a table", screen_name))
    end
    check_fields(context, section, SECTION_FIELDS)
    if type(section.id) ~= "string" or not section.id:match(IDENTIFIER) then
        raise(string.format("screen '%s': a section id must be lower snake case, got '%s'", screen_name, tostring(section.id)))
    end
    if state.section_ids[section.id] then
        raise(context .. ": the section id is used twice in this screen")
    end
    state.section_ids[section.id] = true
    local model = {
        id = section.id,
        header = optional_text(context .. " header", section.header, english, state.registry),
        footer = optional_text(context .. " footer", section.footer, english, state.registry),
    }
    if section.visible ~= nil then
        model.visible = register(state.registry, context, selector(context, "visible", section.visible, GETTER,
            "a BOOL getter of the data source"), "bool")
    end
    if section.footer_positive ~= nil then
        if type(model.footer) ~= "table" or model.footer.source == nil then
            raise(context .. ": footer_positive needs a footer that is a source, footer = {source = \"getter\"}")
        end
        model.footer_positive = register(state.registry, context, selector(context, "footer_positive", section.footer_positive, GETTER,
            "a BOOL getter of the data source"), "bool")
    end
    if section.footer_negative ~= nil then
        if type(model.footer) ~= "table" or model.footer.source == nil then
            raise(context .. ": footer_negative needs a footer that is a source, footer = {source = \"getter\"}")
        end
        model.footer_negative = register(state.registry, context, selector(context, "footer_negative", section.footer_negative, GETTER,
            "a BOOL getter of the data source"), "bool")
    end
    if section.untitled_header ~= nil then
        if section.header ~= nil and not is_text_source(section.header) then
            raise(context .. ": a section with a header text takes no untitled header height")
        end
        model.untitled_header = metric(context, "untitled_header", section.untitled_header)
    end
    if section.header_slot ~= nil then
        model.header_slot = header_slot_of(context, "header_slot", section.header_slot, state)
    end
    if section.untitled_footer ~= nil then
        if section.footer ~= nil and not is_text_source(section.footer) then
            raise(context .. ": a section with a footer text takes no untitled footer height")
        end
        model.untitled_footer = metric(context, "untitled_footer", section.untitled_footer)
    end
    if section.status ~= nil then
        if type(section.status) ~= "table" then
            raise(context .. ": status must be a table with loading, failed or empty_text")
        end
        check_fields(context .. " status", section.status, STATUS_FIELDS)
        local status = section.status
        if status.loading ~= nil then
            if status.loading_text == nil then
                raise(context .. " status: a loading getter needs loading_text, the footer shown while loading")
            end
            model.status_loading = register(state.registry, context, selector(context .. " status", "loading", status.loading, GETTER,
                "a BOOL getter of the data source"), "bool")
            model.loading_text = optional_text(context .. " status loading", status.loading_text, english, state.registry)
        end
        if status.failed ~= nil then
            if status.failed_text == nil then
                raise(context .. " status: a failed getter needs failed_text, the footer shown when loading failed")
            end
            model.status_failed = register(state.registry, context, selector(context .. " status", "failed", status.failed, GETTER,
                "a BOOL getter of the data source"), "bool")
            model.failed_text = optional_text(context .. " status failed", status.failed_text, english, state.registry)
        end
        if status.empty_text ~= nil then
            model.empty_text = optional_text(context .. " status empty", status.empty_text, english, state.registry)
        end
        if model.status_loading == nil and model.status_failed == nil and model.empty_text == nil then
            raise(context .. " status: a status names a loading, failed or empty footer")
        end
    end
    if section.more ~= nil then
        if type(section.more) ~= "table" then
            raise(context .. ": more must be a table with available and action")
        end
        check_fields(context .. " more", section.more, MORE_FIELDS)
        if section.more.available == nil then
            raise(context .. " more: a load-more section needs an available getter, true while more pages remain")
        end
        if section.more.action == nil then
            raise(context .. " more: a load-more section needs an action selector that loads the next page")
        end
        model.more_available = register(state.registry, context, selector(context .. " more", "available", section.more.available,
            GETTER, "a BOOL getter of the data source"), "bool")
        model.more_action = register(state.registry, context, selector(context .. " more", "action", section.more.action,
            ACTION, "an action of the data source with no argument"), "action")
    end
    if section.rich_footer ~= nil then
        if model.footer ~= nil then
            raise(context .. ": a section takes a footer text or a rich footer, not both")
        end
        if type(section.rich_footer) ~= "table" then
            raise(context .. ": rich_footer must be a table with source and link")
        end
        check_fields(context .. " rich_footer", section.rich_footer, RICH_FOOTER_FIELDS)
        if section.rich_footer.source == nil or section.rich_footer.link == nil then
            raise(context .. " rich_footer: a rich footer needs a source, the attributed text getter, and a link, the setter that receives each tapped link")
        end
        model.rich_footer = register(state.registry, context, selector(context .. " rich_footer", "source", section.rich_footer.source,
            GETTER, "an attributed text getter of the data source"), "attributed_text")
        model.rich_footer_link = register(state.registry, context, selector(context .. " rich_footer", "link", section.rich_footer.link,
            SETTER, "a setter taking one link dictionary, ending in a colon like openLink:"), "link_setter")
    end
    if section.rows ~= nil and section.dynamic ~= nil then
        raise(context .. ": a section takes either rows or dynamic, not both")
    end
    if section.dynamic ~= nil then
        model.dynamic = register(state.registry, context, selector(context, "dynamic", section.dynamic, GETTER,
            "a getter of the data source returning the rows"), "array")
        if section.reorder ~= nil then
            model.reorder = register(state.registry, context, selector(context, "reorder", section.reorder, MOVE,
                "a method of the data source with two keywords taking two row indexes, like moveRowFrom:to:"), "move")
        end
        if section.remove ~= nil then
            check_fields(context .. " remove", section.remove, REMOVE_FIELDS)
            model.remove = register(state.registry, context, selector(context .. " remove", "setter", section.remove.setter, SETTER,
                "a setter of the data source taking one row index, ending in a colon like removeRowAt:"), "integer_setter")
            model.remove_title = optional_text(context .. " remove title", section.remove.title, english, state.registry)
            if model.remove_title == nil then
                raise(context .. " remove: a removable section needs a title for the swipe button")
            end
        end
        return model
    end
    if section.reorder ~= nil or section.remove ~= nil then
        raise(context .. ": reorder and remove act on the rows of a dynamic section, give dynamic = \"getter\"")
    end
    if not is_list(section.rows) then
        raise(context .. ": a section has no rows; give rows or dynamic")
    end
    model.rows = {}
    for _, row in ipairs(section.rows) do
        table.insert(model.rows, validate_row(screen_name, row, english, state))
    end
    return model
end

local function pascal(name)
    local out = {}
    for part in name:gmatch("[^_]+") do
        table.insert(out, part:sub(1, 1):upper() .. part:sub(2))
    end
    return table.concat(out, "")
end

local function camel(name)
    local pascal_name = pascal(name)
    return pascal_name:sub(1, 1):lower() .. pascal_name:sub(2)
end

function screen(name, source, english, presets, types)
    if not name:match(IDENTIFIER) then
        raise(string.format("screens/%s.lua: the file name must be lower snake case", name))
    end
    local context = string.format("screen '%s'", name)
    if type(source) ~= "table" then
        raise(context .. ": description() must return a table")
    end
    check_fields(context, source, SCREEN_FIELDS)
    if type(source.style) == "table" then
        check_fields(context .. " style", source.style, STYLE_FIELDS)
    elseif source.style ~= "grouped" and source.style ~= "plain" then
        raise(context .. ": style must be \"grouped\" or \"plain\", or {source = getter} for a style the data source picks, got '" ..
            tostring(source.style) .. "'")
    end
    if source.done ~= nil and type(source.done) ~= "boolean" then
        raise(context .. ": done must be true or false, got '" .. tostring(source.done) .. "'")
    end
    if source.editable ~= nil and source.editable ~= true and source.editable ~= false and source.editable ~= "left" then
        raise(context .. ": editable must be true, false or left, got '" .. tostring(source.editable) .. "'")
    end
    if source.data_source ~= nil and (type(source.data_source) ~= "string" or not source.data_source:match("^TG%u%w*DataSource$")) then
        raise(context .. ": data_source must name the data source class, TG<Name>DataSource, got '" .. tostring(source.data_source) .. "'")
    end
    local fidelity = fidelity_of(context, source.fidelity, presets)
    local registry = {}
    local style_getter = nil
    if type(source.style) == "table" then
        style_getter = register(registry, context .. " style", selector(context .. " style", "source", source.style.source, GETTER,
            "a getter of the data source returning the table style"), "table_style")
    end
    local copied = source.copied ~= nil and localized(context .. " copied", source.copied, english, registry) or nil
    if source.sections ~= nil and type(source.sections) ~= "table" then
        raise(context .. ": sections must be a list of sections")
    end
    if not is_list(source.sections) and source.section_list == nil then
        raise(context .. ": a screen needs at least one section or a section_list getter")
    end
    local state = {ids = {}, section_ids = {}, registry = registry, copied = copied ~= nil, copies = 0, slot_classes = {},
        typed = typed_of(context, source.typed, types)}
    local title = screen_title(context .. " title", source.title, english, state.registry)
    local class = "TG" .. pascal(name) .. "Screen"
    local model = {
        name = name,
        class = class,
        source = class .. "Source",
        build = class .. "Build",
        stem = camel(name),
        title = title,
        copied = copied,
        fidelity = fidelity,
        closes = source.done == true,
        editable = source.editable == true or source.editable == "left",
        editable_left = source.editable == "left",
        table_style = source.style == "plain" and "TGTableStylePlain" or "TGTableStyleGrouped",
        style_getter = style_getter,
        style_function = class .. "Style",
        data_source = source.data_source,
        sections = {},
    }
    for _, section in ipairs(source.sections or {}) do
        table.insert(model.sections, validate_section(name, section, english, state))
    end
    if fidelity.link_highlight == "TGTableLinkHighlightWhite" and not has_link_row(model.sections) then
        raise(context .. ": a white link highlight needs a link row, the highlight of the original")
    end
    for _, section in ipairs(model.sections) do
        section.variable = camel(section.id) .. "Section"
    end
    if state.copies > 0 and not copied then
        raise(context .. ": copyable rows need the screen's copied text")
    end
    if copied and state.copies == 0 then
        raise(context .. ": a copied text is given but no row copies")
    end
    if source.reveal_checked ~= nil then
        if type(source.reveal_checked) ~= "boolean" then
            raise(context .. ": reveal_checked must be true or false, got '" .. tostring(source.reveal_checked) .. "'")
        end
        if source.reveal_checked then
            local can_reveal = false
            for _, section in ipairs(model.sections) do
                if section.dynamic then
                    can_reveal = true
                end
                for _, row in ipairs(section.rows or {}) do
                    if row.checked then
                        can_reveal = true
                    end
                end
            end
            if not can_reveal then
                raise(context .. ": reveal_checked needs a checked row to scroll to")
            end
        end
        model.reveals_checked = source.reveal_checked
    end
    if source.search ~= nil then
        if type(source.search) ~= "table" then
            raise(context .. ": search must be a table with changed and an optional placeholder")
        end
        check_fields(context .. " search", source.search, SEARCH_FIELDS)
        if source.search.changed == nil then
            raise(context .. " search: a search needs a changed selector, the setter that receives each query")
        end
        model.search_changed = register(registry, context .. " search", selector(context .. " search", "changed",
            source.search.changed, SETTER, "a setter taking one text, ending in a colon like setQuery:"), "text_setter")
        model.search_placeholder = optional_text(context .. " search placeholder", source.search.placeholder, english, registry)
        if source.search.submitted ~= nil then
            model.search_submitted = register(registry, context .. " search", selector(context .. " search", "submitted", source.search.submitted,
                ACTION, "an action of the data source with no argument, run when the search key is pressed"), "action")
        end
        if source.search.status ~= nil then
            model.search_status = register(registry, context .. " search", selector(context .. " search", "status", source.search.status,
                GETTER, "a text getter of the data source, shown under the search bar"), "value")
        end
        if source.search.visible ~= nil then
            model.search_hidden = register(registry, context .. " search", selector(context .. " search", "visible", source.search.visible,
                GETTER, "a BOOL getter of the data source, true while the search bar is shown"), "bool")
        end
    end
    if source.intro ~= nil then
        if source.search ~= nil then
            raise(context .. ": an intro and a search both take the table header, give intro or search, not both")
        end
        model.intro = localized(context .. " intro", source.intro, english, registry)
    end
    if source.table_header ~= nil then
        model.table_header = header_slot_of(context, "table_header", source.table_header, state)
    end
    if source.refresh ~= nil then
        if type(source.refresh) ~= "table" then
            raise(context .. ": refresh must be a table with an action, the method run when the table is pulled down")
        end
        check_fields(context .. " refresh", source.refresh, REFRESH_FIELDS)
        if source.refresh.action == nil then
            raise(context .. " refresh: a refresh needs an action selector")
        end
        model.refresh_action = register(registry, context .. " refresh", selector(context .. " refresh", "action",
            source.refresh.action, ACTION, "an action of the data source with no argument"), "action")
    end
    model.bar_left_items = bar_items_of(context .. " left", source.left, source.left_items, false, english, registry)
    model.bar_right_items = bar_items_of(context .. " right", source.right, source.right_items, true, english, registry)
    if #model.bar_left_items > 0 and source.done == true then
        raise(context .. ": a left bar item replaces the done button, give done or left, not both")
    end
    if #model.bar_right_items > 0 and source.editable == true then
        raise(context .. ": a right bar item replaces the edit button, give editable or right, not both")
    end
    if #model.bar_left_items > 0 and source.editable == "left" then
        raise(context .. ": a left bar item replaces the edit button, give editable left or left, not both")
    end
    if source.section_list ~= nil then
        model.section_list = register(registry, context, selector(context, "section_list", source.section_list, GETTER,
            "a getter of the data source returning the sections"), "sections")
    end
    if source.section_index ~= nil then
        model.section_index = register(registry, context, selector(context, "section_index", source.section_index, GETTER,
            "a getter of the data source returning the index titles"), "index_titles")
    end
    if source.segmented ~= nil then
        if type(source.segmented) ~= "table" then
            raise(context .. ": segmented must be a table with items, selected and select")
        end
        check_fields(context .. " segmented", source.segmented, SEGMENTED_FIELDS)
        local segmented = source.segmented
        if segmented.items == nil or segmented.selected == nil or segmented.select == nil or segmented.style == nil then
            raise(context .. " segmented: a segmented bar needs items, selected, select and style")
        end
        local style_symbol = SEGMENTED_STYLES[segmented.style]
        if style_symbol == nil then
            raise(context .. " segmented: style must be buttonGroup, scopePlates or pillTabs, got '" .. tostring(segmented.style) .. "'")
        end
        if segmented.divided ~= nil and type(segmented.divided) ~= "boolean" then
            raise(context .. " segmented: divided must be true or false")
        end
        if segmented.divided == true and segmented.style ~= "scopePlates" then
            raise(context .. " segmented: divided only applies to scopePlates")
        end
        if segmented.touch ~= "down" and segmented.touch ~= "up" then
            raise(context .. " segmented: touch must be down or up, got '" .. tostring(segmented.touch) .. "'")
        end
        local placement = segmented.placement or "header"
        if not SEGMENTED_PLACEMENTS[placement] then
            raise(context .. " segmented: placement must be header, top or bar, got '" .. tostring(placement) .. "'")
        end
        local in_bar = placement == "bar"
        if in_bar then
            if SEGMENTED_BACKGROUNDS[segmented.background] == nil then
                raise(context .. " segmented: a bar needs background plate, list or scope, got '" .. tostring(segmented.background) .. "'")
            end
            if type(segmented.inset) ~= "number" or segmented.inset < 0 then
                raise(context .. " segmented: a bar needs an inset of zero points or more")
            end
        elseif segmented.background ~= nil or segmented.inset ~= nil or segmented.shown_above ~= nil then
            raise(context .. " segmented: background, inset and shown_above only apply to a bar placement")
        end
        if segmented.shown_above ~= nil and (type(segmented.shown_above) ~= "number"
            or segmented.shown_above < 0 or segmented.shown_above ~= math.floor(segmented.shown_above)) then
            raise(context .. " segmented: shown_above must be a whole number of segments zero or more")
        end
        model.segmented = {
            items = register(registry, context .. " segmented", selector(context .. " segmented", "items", segmented.items, GETTER,
                "a getter of the data source returning the segment titles"), "titles"),
            selected = register(registry, context .. " segmented", selector(context .. " segmented", "selected", segmented.selected, GETTER,
                "an integer getter of the data source returning the selected segment"), "count"),
            select = register(registry, context .. " segmented", selector(context .. " segmented", "select", segmented.select, SETTER,
                "a setter taking one integer, ending in a colon like selectTab:"), "integer_setter"),
            top = placement == "top",
            bar = in_bar,
            background = SEGMENTED_BACKGROUNDS[segmented.background],
            inset = segmented.inset,
            shown_above = segmented.shown_above,
            touch_down = segmented.touch == "down",
            style = style_symbol,
            divided = segmented.divided == true,
        }
    end
    if source.bottom_button ~= nil then
        if type(source.bottom_button) ~= "table" then
            raise(context .. ": bottom_button must be a table with title, action and an optional enabled")
        end
        check_fields(context .. " bottom_button", source.bottom_button, BOTTOM_BUTTON_FIELDS)
        local bottom = source.bottom_button
        if bottom.title == nil or bottom.action == nil then
            raise(context .. " bottom_button: a bottom button needs a title getter and an action")
        end
        model.bottom_button = {
            title = register(registry, context .. " bottom_button", selector(context .. " bottom_button", "title", bottom.title, GETTER,
                "a text getter of the data source returning the title of the button"), "value"),
            action = register(registry, context .. " bottom_button", selector(context .. " bottom_button", "action", bottom.action, ACTION,
                "an action of the data source with no argument"), "action"),
        }
        if bottom.enabled ~= nil then
            model.bottom_button.enabled = register(registry, context .. " bottom_button", selector(context .. " bottom_button", "enabled",
                bottom.enabled, GETTER, "a BOOL getter of the data source, true while the button is enabled"), "bool")
        end
        if bottom.visible ~= nil then
            model.bottom_button.hidden = register(registry, context .. " bottom_button", selector(context .. " bottom_button", "visible",
                bottom.visible, GETTER, "a BOOL getter of the data source, true while the button is shown"), "bool")
        end
        if bottom.destructive ~= nil then
            model.bottom_button.destructive = register(registry, context .. " bottom_button", selector(context .. " bottom_button", "destructive",
                bottom.destructive, GETTER, "a BOOL getter of the data source, true while the button removes something"), "bool")
        end
        if bottom.positive ~= nil then
            model.bottom_button.positive = register(registry, context .. " bottom_button", selector(context .. " bottom_button", "positive",
                bottom.positive, GETTER, "a BOOL getter of the data source, true while the button adds something"), "bool")
        end
    end
    if source.empty_state ~= nil then
        if type(source.empty_state) ~= "table" then
            raise(context .. ": empty_state must be a table with title, an optional text, an optional image and an optional button")
        end
        check_fields(context .. " empty_state", source.empty_state, EMPTY_STATE_FIELDS)
        local empty = source.empty_state
        if empty.title == nil then
            raise(context .. " empty_state: an empty state needs a title getter")
        end
        model.empty_state = {
            title = register(registry, context .. " empty_state", selector(context .. " empty_state", "title", empty.title, GETTER,
                "a text getter of the data source returning the title shown while there is nothing to list"), "value"),
        }
        if empty.text ~= nil then
            model.empty_state.text = register(registry, context .. " empty_state", selector(context .. " empty_state", "text", empty.text, GETTER,
                "a text getter of the data source returning the text under the title"), "value")
        end
        if empty.image ~= nil then
            model.empty_state.image = register(registry, context .. " empty_state", selector(context .. " empty_state", "image", empty.image, GETTER,
                "an image getter of the data source returning the picture shown above the title, or nil for none"), "image")
        end
        if empty.button ~= nil then
            if type(empty.button) ~= "table" then
                raise(context .. " empty_state: button must be a table with title and action")
            end
            check_fields(context .. " empty_state button", empty.button, EMPTY_BUTTON_FIELDS)
            if empty.button.title == nil or empty.button.action == nil then
                raise(context .. " empty_state: a button needs a title getter and an action")
            end
            model.empty_state.button_title = register(registry, context .. " empty_state button", selector(context .. " empty_state button", "title",
                empty.button.title, GETTER, "a text getter of the data source returning the title of the button"), "value")
            model.empty_state.button_action = register(registry, context .. " empty_state button", selector(context .. " empty_state button", "action",
                empty.button.action, ACTION, "an action of the data source with no argument"), "action")
        end
    end
    model.selectors = {}
    model.typed_classes = {}
    for _, key in ipairs(sorted_keys(state.registry)) do
        table.insert(model.selectors, state.registry[key])
        if state.registry[key].class then
            table.insert(model.typed_classes, state.registry[key].class)
        end
    end
    model.slot_classes = sorted_keys(state.slot_classes)
    model.blocks = #model.bar_left_items > 0 or #model.bar_right_items > 0 or model.search_changed ~= nil or model.refresh_action ~= nil
        or model.bottom_button ~= nil or model.segmented ~= nil or model.empty_state ~= nil
    model.requests = false
    for _, section in ipairs(model.sections) do
        if section.reorder or section.remove or section.more_action then
            model.blocks = true
        end
        for _, row in ipairs(section.rows or {}) do
            if row.action or row.request or row.choice or row.navigation or row.submit or row.changed or row.debounce then
                model.blocks = true
            end
            if row.request or row.navigation then
                model.requests = true
            end
        end
    end
    return model
end

