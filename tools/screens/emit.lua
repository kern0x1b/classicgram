local DECLARATIONS = {
    value = "- (NSString *)%s;",
    count = "- (NSInteger)%s;",
    bytes = "- (long long)%s;",
    optional_bytes = "- (NSNumber *)%s;",
    timestamp = "- (long long)%s;",
    user_id = "- (int64_t)%s;",
    chat_id = "- (int64_t)%s;",
    image = "- (UIImage *)%s;",
    bool = "- (BOOL)%s;",
    coordinate = "- (double)%s;",
    array = "- (NSArray *)%s;",
    points = "- (NSArray *)%s;",
    sections = "- (NSArray *)%s;",
    index_titles = "- (NSArray *)%s;",
    titles = "- (NSArray *)%s;",
    action = "- (void)%s;",
    request = "- (void)%s(void (^)(BOOL success))completion;",
    controller = "- (UIViewController *)%s;",
    attributed_text = "- (NSAttributedString *)%s;",
    table_style = "- (TGTableStyle)%s;",
}

local function objc_string(text)
    local escaped = text:gsub("\\", "\\\\"):gsub('"', '\\"'):gsub("\n", "\\n")
    return '@"' .. escaped .. '"'
end

local function accessor(value)
    return "TGStr_" .. (value.key:gsub("%.", "_"))
end

local function getter(name)
    local subject, property = name:match("^(%w+)%.(%w+)$")
    if subject then
        return "[source " .. subject .. "]." .. property
    end
    return "[source " .. name .. "]"
end

local function flag(value)
    if value == nil or value == false then
        return "NO"
    end
    if value == true then
        return "YES"
    end
    return getter(value)
end

local function is_set(value)
    return value ~= nil and value ~= false
end

local FORMAT_FUNCTIONS = {date = "TGTableFormatDate", relative = "TGTableFormatRelative"}

local function argument(arg)
    if arg.format == "count" then
        return "(long)" .. getter(arg.source)
    end
    if FORMAT_FUNCTIONS[arg.format] then
        return FORMAT_FUNCTIONS[arg.format] .. "(" .. getter(arg.source) .. ", " .. accessor(arg.missing) .. "())"
    end
    return getter(arg.source)
end

local function sentence(value)
    if value.args == nil then
        return accessor(value) .. "()"
    end
    local values = {}
    for _, arg in ipairs(value.args) do
        table.insert(values, argument(arg))
    end
    return accessor(value) .. "(" .. table.concat(values, ", ") .. ")"
end

local function text(value)
    if value == nil then
        return "nil"
    end
    if value.source then
        return "[source " .. value.source .. "]"
    end
    return sentence(value)
end

local function fidelity_expression(fidelity)
    return string.format("TGTableFidelityMake(%s, %s, %s, %s, %s, %s, %s)",
        fidelity.separator, fidelity.alignment, fidelity.link_highlight, fidelity.appear,
        fidelity.untitled_header, fidelity.untitled_footer, fidelity.row_height)
end

local function declaration(entry)
    if entry.signature == "typed" then
        return "- (nonnull " .. entry.class .. " *)" .. entry.name .. ";"
    end
    if entry.signature == "setter" then
        return "- (void)" .. entry.name .. "(BOOL)on;"
    end
    if entry.signature == "request_setter" then
        return "- (void)" .. entry.name .. "(BOOL)on completion:(void (^)(BOOL success))completion;"
    end
    if entry.signature == "request_text" then
        return "- (void)" .. entry.name .. "(NSString *)value completion:(void (^)(BOOL success))completion;"
    end
    if entry.signature == "integer_setter" then
        return "- (void)" .. entry.name .. "(NSInteger)value;"
    end
    if entry.signature == "text_setter" then
        return "- (void)" .. entry.name .. "(NSString *)text;"
    end
    if entry.signature == "link_setter" then
        return "- (void)" .. entry.name .. "(NSDictionary *)link;"
    end
    if entry.signature == "move" then
        local first, second = entry.name:match("^(%w+):(%w+):$")
        return "- (void)" .. first .. ":(NSInteger)from " .. second .. ":(NSInteger)to;"
    end
    return string.format(DECLARATIONS[entry.signature], entry.name)
end

local function policy_expression(policies)
    if #policies == 0 then
        return "TGTableRequestPolicyNone"
    end
    local expression = table.concat(policies, " | ")
    if #policies > 1 then
        return "(" .. expression .. ")"
    end
    return expression
end

local function request_block(row)
    local request = row.request
    local outcome = string.format("[weakScreen finishRequestWithSuccess:success successPolicy:%s failurePolicy:%s errorText:%s]",
        policy_expression(request.success), policy_expression(request.failure),
        text(request.alert))
    if row.kind == "switch" then
        return "^(BOOL on) { [weakSource " .. request.selector .. "on completion:^(BOOL success) { " .. outcome .. "; }]; }"
    end
    if request.prompt ~= nil then
        local prompt = request.prompt
        return "^{ [weakScreen promptWithTitle:" .. (prompt.title and sentence(prompt.title) or "nil")
            .. " message:" .. text(prompt.message)
            .. " placeholder:" .. (prompt.placeholder and sentence(prompt.placeholder) or "nil")
            .. " keyboard:TGTableKeyboard" .. prompt.keyboard
            .. " initial:" .. (prompt.initial and getter(prompt.initial) or "nil")
            .. " button:" .. sentence(prompt.button)
            .. " perform:^(NSString *value) { [weakSource " .. request.selector .. "value completion:^(BOOL success) { "
            .. outcome .. "; }]; }]; }"
    end
    local call = "[weakSource " .. request.selector .. "^(BOOL success) { " .. outcome .. "; }]"
    if request.confirm == nil then
        return "^{ " .. call .. "; }"
    end
    local confirm = request.confirm
    return "^{ [weakScreen confirmWithTitle:" .. (confirm.title and sentence(confirm.title) or "nil")
        .. " message:" .. (confirm.message and sentence(confirm.message) or "nil") .. " button:" .. sentence(confirm.button)
        .. " perform:^{ " .. call .. "; }]; }"
end

local function block(row)
    if row.request then
        return request_block(row)
    end
    if row.navigation then
        if row.navigation.kind == "url" then
            return "^{ [weakScreen openURL:[weakSource " .. row.navigation.selector .. "]]; }"
        end
        return "^{ [weakScreen pushController:[weakSource " .. row.navigation.selector .. "]]; }"
    end
    if row.kind == "switch" then
        return "^(BOOL on) { [weakSource " .. row.action .. "on]; }"
    end
    return "^{ [weakSource " .. row.action .. "]; }"
end

local function guard(condition, statement)
    if condition then
        return "if (" .. getter(condition) .. ") " .. statement
    end
    return statement
end

local function value_expression(row)
    if row.format == "bytes" then
        return "TGMediaFormatBytes(" .. getter(row.value) .. ")"
    end
    if FORMAT_FUNCTIONS[row.format] then
        return FORMAT_FUNCTIONS[row.format] .. "(" .. getter(row.value) .. ", " .. accessor(row.missing) .. "())"
    end
    if row.format == "on_off" then
        return "(" .. getter(row.value) .. " ? TGStr_Common_On() : TGStr_Common_Off())"
    end
    return getter(row.value)
end

local function options_expression(options)
    local values = {}
    for _, option in ipairs(options) do
        table.insert(values, string.format("[TGTableOption optionWithTitle:%s value:%d]", sentence(option.title), option.value))
    end
    return "@[" .. table.concat(values, ", ") .. "]"
end

local function move_call(name)
    local first, second = name:match("^(%w+):(%w+):$")
    return first .. ":from " .. second .. ":to"
end

local function slot_data_expression(slot)
    local arguments = {}
    for index, field in ipairs(slot.slot_fields) do
        local label = index == 1 and ("dataWith" .. field.name:sub(1, 1):upper() .. field.name:sub(2)) or field.name
        table.insert(arguments, label .. ":" .. getter(field.getter))
    end
    return string.format("[%s %s]", slot.data_class, table.concat(arguments, " "))
end

local function factory_expression(row)
    local id = objc_string(row.id)
    local title = text(row.title)
    if row.kind == "choice" then
        return string.format("[TGTableRow choiceRowWithIdentifier:%s title:%s current:%s options:%s choose:^(NSInteger value) { [weakSource %svalue]; }]",
            id, title, getter(row.choice.current), options_expression(row.choice.options), row.choice.choose)
    end
    if row.kind == "link" then
        return string.format("[TGTableRow linkRowWithIdentifier:%s title:%s tone:TGTableRowTone%s action:%s]",
            id, title, row.tone, block(row))
    end
    if row.kind == "value" then
        local expression = string.format("[TGTableRow valueRowWithIdentifier:%s title:%s detail:%s copyable:%s]",
            id, title, value_expression(row), row.copy and "YES" or "NO")
        if row.action then
            expression = string.format("[%s tappedWith:^{ [weakSource %s]; }]", expression, row.action)
        end
        if row.enabled then
            expression = string.format("[%s enabledWhen:%s]", expression, getter(row.enabled))
        end
        if row.busy then
            expression = string.format("[%s busyWhen:%s]", expression, getter(row.busy))
        end
        return expression
    end
    if row.kind == "disclosure" then
        return string.format("[TGTableRow disclosureRowWithIdentifier:%s title:%s detail:%s action:%s]",
            id, title, row.value and value_expression(row) or "nil", block(row))
    end
    if row.kind == "switch" then
        local expression = string.format("[TGTableRow switchRowWithIdentifier:%s title:%s on:%s changed:%s]",
            id, title, getter(row.on), block(row))
        if is_set(row.disabled) then
            expression = string.format("[%s disabledWhen:%s]", expression, flag(row.disabled))
        end
        return expression
    end
    if row.kind == "component" then
        local expression = string.format("[TGTableRow componentRowWithIdentifier:%s height:%d data:%s]",
            id, row.height, slot_data_expression(row))
        if row.action then
            expression = string.format("[%s tappedWith:^{ [weakSource %s]; }]", expression, row.action)
        end
        return expression
    end
    if row.kind == "text" then
        local expression = string.format("[TGTableRow textRowWithIdentifier:%s title:%s text:%s placeholder:%s numeric:%s secure:%s changed:^(NSString *text) { [weakSource %stext]; }]",
            id, title, getter(row.value), row.placeholder and text(row.placeholder) or "nil",
            flag(row.numeric), flag(row.secure), row.changed)
        if is_set(row.email) then
            expression = string.format("[%s emailKeyboardWhen:%s]", expression, flag(row.email))
        end
        if is_set(row.disabled) then
            expression = string.format("[%s disabledWhen:%s]", expression, flag(row.disabled))
        end
        if row.prefix then
            expression = string.format("[%s prefixedWith:%s]", expression, objc_string(row.prefix))
        end
        if row.exact then
            expression = string.format("[%s withoutCorrection]", expression)
        end
        if row.sanitizer then
            expression = string.format("[%s sanitizedWith:%s]", expression, row.sanitizer)
        end
        if row.debounce then
            expression = string.format("[%s debouncedWithDelay:%s action:^{ [weakSource %s]; }]",
                expression, string.format("%g", row.debounce_delay), row.debounce)
        end
        if row.limit then
            expression = string.format("[%s limitedToLength:%d]", expression, row.limit)
        end
        if row.returns_next then
            expression = string.format("[%s returningToNext]", expression)
        end
        if row.fill then
            expression = string.format("[%s fillingRow]", expression)
        end
        if row.submit then
            expression = string.format("[%s submittingWith:^{ [weakSource %s]; }]", expression, row.submit)
        end
        if row.focus then
            expression = string.format("[%s focusingOnShow]", expression)
        end
        return expression
    end
    if row.kind == "subtitle" then
        local action = (row.action or row.request or row.navigation) and block(row) or "nil"
        return string.format("[TGTableRow subtitleRowWithIdentifier:%s title:%s subtitle:%s action:%s]",
            id, title, text(row.subtitle), action)
    end
    if row.kind == "image" then
        local action = (row.action or row.request or row.navigation) and block(row) or "nil"
        return string.format("[TGTableRow imageRowWithIdentifier:%s title:%s subtitle:%s image:[source %s] action:%s]",
            id, title, text(row.subtitle), row.image, action)
    end
    if row.kind == "avatar" then
        local action = (row.action or row.request or row.navigation) and block(row) or "nil"
        if row.avatar_chat then
            return string.format("[TGTableRow chatAvatarRowWithIdentifier:%s title:%s subtitle:%s chatId:[source %s] action:%s]",
                id, title, text(row.subtitle), row.avatar, action)
        end
        return string.format("[TGTableRow avatarRowWithIdentifier:%s title:%s subtitle:%s userId:[source %s] action:%s]",
            id, title, text(row.subtitle), row.avatar, action)
    end
    local enabled = row.enabled and getter(row.enabled) or "YES"
    local factory = row.kind == "destructive" and "destructiveRowWithIdentifier" or "actionRowWithIdentifier"
    return string.format("[TGTableRow %s:%s title:%s enabled:%s action:%s]",
        factory, id, title, enabled, block(row))
end

local function row_expression(row)
    local expression = factory_expression(row)
    if row.styled ~= nil then
        expression = string.format("[%s styledWithTitleStyle:TGTableTextStyle%s detailStyle:TGTableTextStyle%s detailLines:%d disclosed:%s]",
            expression, row.styled.title, row.styled.detail, row.styled.lines, row.styled.disclosed and "YES" or "NO")
    end
    if row.checked ~= nil then
        expression = string.format("[%s checkedWhen:%s]", expression, getter(row.checked))
    end
    if row.destructive_title ~= nil then
        expression = string.format("[%s destructiveTitleWhen:%s]", expression, getter(row.destructive_title))
    end
    return expression
end

local function add(lines, line)
    table.insert(lines, line)
end

function header(model)
    local lines = {'#import "TGTableScreen.h"', ""}
    for _, typed_class in ipairs(model.typed_classes) do
        add(lines, "@class " .. typed_class .. ";")
    end
    if #model.typed_classes > 0 then
        add(lines, "")
    end
    add(lines, "@protocol " .. model.source .. " <NSObject>")
    for _, entry in ipairs(model.selectors) do
        add(lines, declaration(entry))
    end
    add(lines, "@end")
    add(lines, "")
    if model.style_getter then
        add(lines, "TGTableStyle " .. model.style_function .. "(id<" .. model.source .. "> source);")
    else
        add(lines, "TGTableStyle " .. model.style_function .. "(void);")
    end
    add(lines, "TGTableScreen *" .. model.build .. "(id<" .. model.source .. "> source);")
    add(lines, "")
    return table.concat(lines, "\n")
end

local function emit_bar_items(lines, side, items)
    if #items == 0 then
        return
    end
    local names = {}
    for index, item in ipairs(items) do
        local variable = side .. "BarItem" .. index
        names[index] = variable
        add(lines, string.format("\tTGTableBarItem *%s = [TGTableBarItem barItem];", variable))
        if item.title then
            add(lines, string.format("\t%s.title = %s;", variable, text(item.title)))
            add(lines, string.format("\t%s.action = ^{ [weakSource %s]; };", variable, item.action))
        end
        if item.enabled then
            add(lines, string.format("\t%s.enabled = [weakSource %s];", variable, item.enabled))
        end
        if item.hidden then
            add(lines, string.format("\t%s.hidden = ![weakSource %s];", variable, item.hidden))
        end
        if item.busy then
            add(lines, string.format("\t%s.busy = [weakSource %s];", variable, item.busy))
        end
        if type(item.bold) == "string" then
            add(lines, string.format("\t%s.bold = [weakSource %s];", variable, item.bold))
        else
            add(lines, string.format("\t%s.bold = %s;", variable, item.bold and "YES" or "NO"))
        end
    end
    add(lines, string.format("\tscreen.%sBarItems = @[ %s ];", side, table.concat(names, ", ")))
end

function implementation(model)
    local imports = {'#import "TGByteFormat.h"', '#import "TGStrings.h"', '#import "TGTableBarItem.h"', '#import "TGTableFormat.h"',
        '#import "TGTableOption.h"', '#import "TGTableRow.h"', '#import "TGTableScreen.h"', '#import "TGTableSection.h"'}
    for _, data_class in ipairs(model.slot_classes) do
        table.insert(imports, '#import "' .. data_class .. '.h"')
    end
    for _, typed_class in ipairs(model.typed_classes) do
        table.insert(imports, '#import "' .. typed_class .. '.h"')
    end
    table.sort(imports)
    table.insert(imports, 1, '#import "' .. model.class .. '.h"')
    local lines = imports
    local style_signature = "TGTableStyle " .. model.style_function .. "(void)"
    local style_value = model.table_style
    if model.style_getter then
        style_signature = "TGTableStyle " .. model.style_function .. "(id<" .. model.source .. "> source)"
        style_value = "[source " .. model.style_getter .. "]"
    end
    for _, line in ipairs({
        "",
        style_signature .. " {",
        "\treturn " .. style_value .. ";",
        "}",
        "",
        "TGTableScreen *" .. model.build .. "(id<" .. model.source .. "> source) {",
    }) do
        add(lines, line)
    end
    if model.blocks then
        add(lines, "\t__weak id<" .. model.source .. "> weakSource = source;")
    end
    add(lines, string.format("\tTGTableScreen *screen = [TGTableScreen screenWithTitle:%s copiedText:%s fidelity:%s];",
        text(model.title), text(model.copied), fidelity_expression(model.fidelity)))
    if model.requests then
        add(lines, "\t__weak TGTableScreen *weakScreen = screen;")
    end
    if model.closes then
        add(lines, "\tscreen.closesWithDone = YES;")
    end
    if model.editable then
        add(lines, "\tscreen.editable = YES;")
    end
    if model.editable_left then
        add(lines, "\tscreen.editableLeft = YES;")
    end
    emit_bar_items(lines, "left", model.bar_left_items)
    emit_bar_items(lines, "right", model.bar_right_items)
    if model.reveals_checked then
        add(lines, "\tscreen.revealsChecked = YES;")
    end
    if model.refresh_action then
        add(lines, "\tscreen.refreshAction = ^{ [weakSource " .. model.refresh_action .. "]; };")
    end
    if model.intro then
        add(lines, "\tscreen.intro = " .. text(model.intro) .. ";")
    end
    if model.table_header then
        add(lines, "\tscreen.tableHeaderSlotData = " .. slot_data_expression(model.table_header) .. ";")
        add(lines, string.format("\tscreen.tableHeaderSlotHeight = %d;", model.table_header.height))
    end
    if model.search_changed then
        if model.search_placeholder then
            add(lines, "\tscreen.searchPlaceholder = " .. text(model.search_placeholder) .. ";")
        end
        add(lines, "\tscreen.searchChanged = ^(NSString *text) { [weakSource " .. model.search_changed .. "text]; };")
        if model.search_submitted then
            add(lines, "\tscreen.searchSubmitted = ^{ [weakSource " .. model.search_submitted .. "]; };")
        end
        if model.search_status then
            add(lines, "\tscreen.searchStatus = " .. getter(model.search_status) .. ";")
        end
        if model.search_hidden then
            add(lines, "\tscreen.searchHidden = ![source " .. model.search_hidden .. "];")
        end
    end
    if model.segmented then
        add(lines, "\tscreen.segmentedTitles = " .. getter(model.segmented.items) .. ";")
        add(lines, "\tscreen.segmentedSelected = " .. getter(model.segmented.selected) .. ";")
        add(lines, "\tscreen.segmentedAction = ^(NSInteger value) { [weakSource " .. model.segmented.select .. "value]; };")
        if model.segmented.top then
            add(lines, "\tscreen.segmentedInTop = YES;")
        end
        if model.segmented.bar then
            add(lines, "\tscreen.segmentedInBar = YES;")
            add(lines, "\tscreen.segmentedBarBackground = " .. model.segmented.background .. ";")
            add(lines, "\tscreen.segmentedBarInset = " .. tostring(model.segmented.inset) .. ";")
            if model.segmented.shown_above then
                add(lines, "\tscreen.segmentedShownAbove = " .. tostring(model.segmented.shown_above) .. ";")
            end
        end
        add(lines, "\tscreen.segmentedStyle = " .. model.segmented.style .. ";")
        if model.segmented.divided then
            add(lines, "\tscreen.segmentedDivided = YES;")
        end
        if model.segmented.touch_down then
            add(lines, "\tscreen.segmentedTouchDown = YES;")
        end
    end
    if model.bottom_button then
        add(lines, "\tscreen.bottomButtonTitle = " .. getter(model.bottom_button.title) .. ";")
        add(lines, "\tscreen.bottomButtonAction = ^{ [weakSource " .. model.bottom_button.action .. "]; };")
        if model.bottom_button.enabled then
            add(lines, "\tscreen.bottomButtonEnabled = " .. getter(model.bottom_button.enabled) .. ";")
        end
        if model.bottom_button.hidden then
            add(lines, "\tscreen.bottomButtonHidden = ![source " .. model.bottom_button.hidden .. "];")
        end
        if model.bottom_button.destructive then
            add(lines, "\tscreen.bottomButtonDestructive = [source " .. model.bottom_button.destructive .. "];")
        end
        if model.bottom_button.positive then
            add(lines, "\tscreen.bottomButtonPositive = [source " .. model.bottom_button.positive .. "];")
        end
    end
    if model.empty_state then
        add(lines, "\tscreen.emptyTitle = " .. getter(model.empty_state.title) .. ";")
        if model.empty_state.text then
            add(lines, "\tscreen.emptyText = " .. getter(model.empty_state.text) .. ";")
        end
        if model.empty_state.image then
            add(lines, "\tscreen.emptyImage = " .. getter(model.empty_state.image) .. ";")
        end
        if model.empty_state.button_title then
            add(lines, "\tscreen.emptyButtonTitle = " .. getter(model.empty_state.button_title) .. ";")
            add(lines, "\tscreen.emptyButtonAction = ^{ [weakSource " .. model.empty_state.button_action .. "]; };")
        end
    end
    for _, section in ipairs(model.sections) do
        add(lines, string.format("\tTGTableSection *%s = [TGTableSection sectionWithIdentifier:%s header:%s footer:%s];",
            section.variable, objc_string(section.id), text(section.header), text(section.footer)))
        if section.header_slot then
            add(lines, "\t" .. section.variable .. ".headerSlotData = " .. slot_data_expression(section.header_slot) .. ";")
            add(lines, string.format("\t%s.headerSlotHeight = %d;", section.variable, section.header_slot.height))
        end
        if section.untitled_header then
            add(lines, "\t[" .. section.variable .. " overrideUntitledHeaderHeight:" .. section.untitled_header .. "];")
        end
        if section.untitled_footer then
            add(lines, "\t[" .. section.variable .. " overrideUntitledFooterHeight:" .. section.untitled_footer .. "];")
        end
        if section.status_loading then
            add(lines, "\t" .. section.variable .. ".loading = " .. getter(section.status_loading) .. ";")
            add(lines, "\t" .. section.variable .. ".loadingFooter = " .. text(section.loading_text) .. ";")
        end
        if section.status_failed then
            add(lines, "\t" .. section.variable .. ".loadFailed = " .. getter(section.status_failed) .. ";")
            add(lines, "\t" .. section.variable .. ".loadFailedFooter = " .. text(section.failed_text) .. ";")
        end
        if section.empty_text then
            add(lines, "\t" .. section.variable .. ".emptyFooter = " .. text(section.empty_text) .. ";")
        end
        if section.footer_positive then
            add(lines, "\t" .. section.variable .. ".footerPositive = " .. getter(section.footer_positive) .. ";")
        end
        if section.footer_negative then
            add(lines, "\t" .. section.variable .. ".footerNegative = " .. getter(section.footer_negative) .. ";")
        end
        if section.rich_footer then
            add(lines, "\t" .. section.variable .. ".richFooter = " .. getter(section.rich_footer) .. ";")
            add(lines, "\t" .. section.variable .. ".richFooterLink = ^(NSDictionary *link) { [weakSource " .. section.rich_footer_link .. "link]; };")
        end
        if section.more_available then
            add(lines, "\t" .. section.variable .. ".hasMore = " .. getter(section.more_available) .. ";")
            add(lines, "\t" .. section.variable .. ".loadMoreAction = ^{ [weakSource " .. section.more_action .. "]; };")
        end
        if section.dynamic then
            add(lines, "\t[" .. section.variable .. " addRows:" .. getter(section.dynamic) .. "];")
            if section.reorder then
                add(lines, "\t" .. section.variable .. ".reorderAction = ^(NSInteger from, NSInteger to) { [weakSource " .. move_call(section.reorder) .. "]; };")
            end
            if section.remove then
                add(lines, "\t" .. section.variable .. ".removeAction = ^(NSInteger value) { [weakSource " .. section.remove .. "value]; };")
                add(lines, "\t" .. section.variable .. ".removeTitle = " .. text(section.remove_title) .. ";")
            end
        else
            for _, row in ipairs(section.rows) do
                add(lines, "\t" .. guard(row.visible, "[" .. section.variable .. " addRow:" .. row_expression(row) .. "];"))
            end
        end
        add(lines, "\t" .. guard(section.visible, "[screen addSection:" .. section.variable .. "];"))
    end
    if model.section_list then
        add(lines, "\tfor (TGTableSection *section in " .. getter(model.section_list) .. ") {")
        add(lines, "\t\t[screen addSection:section];")
        add(lines, "\t}")
    end
    if model.section_index then
        add(lines, "\tscreen.sectionIndexTitles = " .. getter(model.section_index) .. ";")
    end
    add(lines, "\treturn screen;")
    add(lines, "}")
    add(lines, "")
    return table.concat(lines, "\n")
end

function controller_header(model)
    local controller = model.class .. "Controller"
    local lines = {'#import "TGTableScreenController.h"', ""}
    if model.data_source then
        add(lines, "@class " .. model.data_source .. ";")
        add(lines, "")
    end
    add(lines, "@interface " .. controller .. " : TGTableScreenController")
    add(lines, "")
    if model.data_source then
        add(lines, "@property (nonatomic, strong, readonly) " .. model.data_source .. " *source;")
        add(lines, "")
    end
    add(lines, "- (instancetype)init;")
    add(lines, "")
    add(lines, "@end")
    add(lines, "")
    return table.concat(lines, "\n")
end

function controller_implementation(model)
    local controller = model.class .. "Controller"
    local lines = {'#import "' .. controller .. '.h"', '#import "' .. model.class .. '.h"'}
    if model.data_source then
        table.insert(lines, '#import "' .. model.data_source .. '.h"')
    end
    add(lines, "")
    add(lines, "@implementation " .. controller)
    add(lines, "")
    if model.data_source then
        add(lines, "- (instancetype)init {")
        add(lines, "\t" .. model.data_source .. " *source = [[" .. model.data_source .. " alloc] init];")
        add(lines, "\tself = [super initWithBuilder:^{ return " .. model.build .. "(source); } style:" .. model.style_function .. "()];")
        add(lines, "\tif (self) {")
        add(lines, "\t\t_source = source;")
        add(lines, "\t\tsource.controller = (id)self;")
        add(lines, "\t}")
        add(lines, "\treturn self;")
        add(lines, "}")
    else
        local source = "id<" .. model.source .. ">"
        add(lines, "- (instancetype)init {")
        add(lines, "\t__block __weak " .. source .. " source = nil;")
        add(lines, "\tself = [super initWithBuilder:^{ return " .. model.build .. "(source); } style:" .. model.style_function .. "()];")
        add(lines, "\tif (!self)")
        add(lines, "\t\treturn nil;")
        add(lines, "\tsource = (" .. source .. ")self;")
        add(lines, "\treturn self;")
        add(lines, "}")
    end
    add(lines, "")
    add(lines, "@end")
    add(lines, "")
    return table.concat(lines, "\n")
end
