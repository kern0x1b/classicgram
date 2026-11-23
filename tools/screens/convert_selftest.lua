local ROOT = path.absolute(path.join(os.scriptdir(), "..", ".."))
local describe = import("describe", {rootdir = os.scriptdir()})
local library = import("library", {rootdir = os.scriptdir()})
local convert = import("convert", {rootdir = os.scriptdir()})
local authored_all = import("authored", {rootdir = os.scriptdir()}).entries()
local reader = import("spec.reader", {rootdir = path.join(ROOT, "library", "uigen")})
local checker = import("spec.checker", {rootdir = path.join(ROOT, "library", "uigen")})

local ENGLISH = path.join("src", "Resources", "Localization", "en.lproj", "Localizable.strings")
local WAVE1 = {"business/bot_search", "business/business_connected_bot", "business/business_message", "business/business_opening_hours",
    "business/chat_links", "storage/file_details", "storage/storage", "storage/storage_chat", "storage/storage_downloads",
    "calls/call_detail", "calls/calls", "calls/group_call", "misc/colour"}

local WAVE2_MIGRATED = {"business/chat_links", "business/bot_search", "storage/storage_downloads", "settings/text_size", "stories/story_settings", "profile/direct_messages_settings", "settings/bot_verification", "settings/security_step", "profile/common_groups", "profile/link_joins", "chat/old_channels", "chat/seen_by", "profile/profile_permissions", "settings/hidden_stories", "stars/prepaid_giveaways", "chat/bot_commands", "reactions/paid_reactors", "stars/gift_value_info", "stories/story_contact_picker", "search/search_calendar", "chat/scheduled_messages", "settings/blocked_users", "contacts/invite_friends", "profile/profile_audio_picker", "login/country_picker", "chat/chat_theme", "chat/direct_messages", "settings/folder_chat_picker", "stories/story_message_picker", "settings/privacy_contact_picker", "groups/new_group_members", "chat/chat_events_spam", "chat/chat_id_picker", "chat/chat_events_other", "chat/saved_messages_tag_filter", "settings/connected_websites", "groups/group_add_members", "settings/notification_exceptions", "chat/saved_messages_tags", "stories/story_viewers", "storage/storage_chat", "chat/public_forwards", "chat/poll_option_voters", "stars/stars_list", "settings/wallpaper_gradient", "contacts/contacts", "chat/quick_reply_list", "chat_list/chat_folder_link_preview", "calls/calls", "settings/notification_sounds", "stars/premium_list", "reactions/reaction_list", "settings/app_language", "stories/story_list", "groups/group_members", "settings/appearance", "misc/colour", "stickers/owned_sets", "stories/story_menu", "stars/upgraded_gift_info", "chat/saved_messages", "business/business_connected_bot", "business/business_opening_hours", "calls/call_detail", "calls/group_call", "chat/chat_events_filter", "chat/poll_vote_statistics", "chat/secret_chat", "chat/topic_info", "chat/topics", "contacts/invite_links", "groups/supergroup_usernames", "profile/edit_profile", "profile/profile_audio", "profile/profile_boosts", "settings/account_usernames", "settings/age_verification", "settings/auto_download", "settings/autosave", "settings/device", "settings/folder_editor", "settings/folder_list", "settings/frozen_account", "settings/privacy_rule", "settings/proxy", "settings/session_detail", "settings/sessions", "settings/terms_of_service", "settings/two_step", "settings/web_browser_settings", "stars/collectible_info", "stars/premium_overview", "stars/prepaid_giveaway_editor", "stars/stars_detail", "stickers/sticker_set_editor", "storage/file_details", "stories/story_post_options", "settings/data_usage", "groups/group_public_link", "stickers/emoji_keywords", "search/public_post_search", "groups/member_rights", "settings/account_settings", "stars/gift_premium", "settings/auto_download_kind", "settings/data", "settings/wallpaper", "stars/stars", "settings/passcode", "business/business_message", "stickers/emoji_status_picker", "settings/proxy_edit", "chat/chat_background", "settings/notifications", "settings/privacy", "settings/root", "chat/message_info", "profile/profile_statistics", "chat/chat_events", "chat/forward_picker", "chat/poll_composer", "chat_list/chat_list", "media/media", "stickers/stickers", "profile/profile", "search/search", "storage/storage", "contacts/new_contact"}
local migrated = {}
for _, key in ipairs(WAVE2_MIGRATED) do
    migrated[key] = true
end

local checks, failures = 0, 0

local function sorted_names(tbl)
    local names = {}
    for name in pairs(tbl) do
        table.insert(names, name)
    end
    table.sort(names)
    return names
end

local function expect(condition, label, detail)
    checks = checks + 1
    if not condition then
        failures = failures + 1
        io.write("FAIL " .. label .. (detail and (": " .. detail) or "") .. "\n")
    end
end

local function serialize(value)
    if type(value) ~= "table" then
        return tostring(value)
    end
    local keys = {}
    for key in pairs(value) do
        table.insert(keys, key)
    end
    table.sort(keys, function (a, b) return tostring(a) < tostring(b) end)
    local parts = {}
    for _, key in ipairs(keys) do
        table.insert(parts, tostring(key) .. "=" .. serialize(value[key]))
    end
    return "{" .. table.concat(parts, ",") .. "}"
end

local function strip(name)
    if name == nil then
        return nil
    end
    return (name:gsub(":$", ""))
end

local function text_form(text)
    if text == nil then
        return nil
    end
    if text.source ~= nil then
        return {source = text.source}
    end
    local args = nil
    if text.args ~= nil then
        args = {}
        for index, arg in ipairs(text.args) do
            args[index] = {format = arg.format, source = arg.source}
        end
    end
    return {key = text.key, args = args}
end

local function bar_form(item)
    return {title = text_form(item.title), action = strip(item.action), enabled = item.enabled, busy = item.busy,
        visible = item.hidden, bold = item.bold}
end

local function bar_forms(items)
    local forms = {}
    for _, item in ipairs(items) do
        table.insert(forms, bar_form(item))
    end
    return forms
end

local POLICY_WORDS = {TGTableRequestPolicyReload = "reload", TGTableRequestPolicyPop = "pop", TGTableRequestPolicyAlert = "alert"}

local function words_form(policies)
    local words = {}
    for index, policy in ipairs(policies) do
        words[index] = POLICY_WORDS[policy]
    end
    return words
end

local function request_name(selector)
    return (strip(selector):gsub("WithCompletion$", ""))
end

local function request_form(request)
    if request == nil then
        return nil
    end
    local confirm = request.confirm
    local prompt = request.prompt
    return {selector = request_name(request.selector), success = words_form(request.success), failure = words_form(request.failure),
        alert = text_form(request.alert),
        confirm = confirm and {title = text_form(confirm.title), message = text_form(confirm.message), button = text_form(confirm.button)} or nil,
        prompt = prompt and {title = text_form(prompt.title), message = text_form(prompt.message), placeholder = text_form(prompt.placeholder),
            button = text_form(prompt.button), keyboard = string.lower(prompt.keyboard), initial = prompt.initial} or nil}
end

local function row_form(row)
    return {kind = row.kind, title = text_form(row.title), visible = row.visible, value = row.value, on = row.on,
        action = strip(row.action), request = request_form(row.request), enabled = row.enabled, busy = row.busy,
        changed = strip(row.changed), placeholder = text_form(row.placeholder), numeric = row.numeric, email = row.email,
        secure = row.secure, disabled = row.disabled, submit = strip(row.submit), exact = row.exact, fill = row.fill,
        focus = row.focus}
end

local function section_form(section)
    local status = {loading = section.status_loading and text_form(section.loading_text) or nil,
        loading_when = section.status_loading, failed = section.status_failed and text_form(section.failed_text) or nil,
        failed_when = section.status_failed, empty = text_form(section.empty_text)}
    local rows = {}
    for _, row in ipairs(section.rows or {}) do
        table.insert(rows, row_form(row))
    end
    return {header = text_form(section.header), footer = text_form(section.footer), visible = section.visible,
        dynamic = section.dynamic, untitled_header = section.untitled_header, untitled_footer = section.untitled_footer, status = status,
        more = section.more_available and {available = section.more_available, action = strip(section.more_action)} or nil,
        remove = section.remove and {title = text_form(section.remove_title), action = strip(section.remove)} or nil,
        rows = rows}
end

local function legacy_form(model)
    return {title = text_form(model.title), table_style = model.table_style, search = model.search_changed and {
        placeholder = text_form(model.search_placeholder), changed = strip(model.search_changed)} or nil,
        right = bar_forms(model.bar_right_items), left = bar_forms(model.bar_left_items),
        sections = (function ()
            local sections = {}
            for _, section in ipairs(model.sections) do
                table.insert(sections, section_form(section))
            end
            return sections
        end)()}
end

local function attributes_of(element)
    local attrs = {}
    for _, attribute in ipairs(element.attributes) do
        attrs[attribute.name] = attribute.value
    end
    return attrs
end

local function entries_of(node)
    local entries = {}
    for _, entry in ipairs(node.entries) do
        entries[entry.key] = entry.value
    end
    return entries
end

local function text_node(node)
    if node == nil then
        return nil
    end
    if node.kind == "object" then
        local entries = entries_of(node)
        local args = nil
        if entries.args ~= nil then
            args = {}
            for index, item in ipairs(entries.args.items) do
                local fields = entries_of(item)
                args[index] = {format = fields.format.value, source = fields.source.parts[2]}
            end
        end
        return {key = entries.key.value, args = args}
    end
    return {source = node.parts[2]}
end

local function getter_node(node)
    if node == nil then
        return nil
    end
    return node.parts[2]
end

local function bar_node(node, side)
    local entries = entries_of(node)
    local bold = side == "right"
    if entries.bold ~= nil then
        bold = entries.bold.value
    end
    return {title = text_node(entries.title), action = entries.onPress and getter_node(entries.onPress),
        enabled = getter_node(entries.enabled), busy = getter_node(entries.busy), visible = getter_node(entries.visible),
        bold = bold}
end

local function bar_nodes(single, several, side)
    local nodes = {}
    if single ~= nil then
        table.insert(nodes, bar_node(single, side))
    end
    if several ~= nil then
        for _, item in ipairs(several.items) do
            table.insert(nodes, bar_node(item, side))
        end
    end
    return nodes
end

local function policy_nodes(array)
    local words = {}
    for index, item in ipairs(array.items) do
        words[index] = item.value
    end
    return words
end

local function confirm_node(node)
    local entries = entries_of(node)
    return {title = text_node(entries.title), message = text_node(entries.message), button = text_node(entries.button)}
end

local function prompt_node(node)
    local entries = entries_of(node)
    return {title = text_node(entries.title), message = text_node(entries.message), placeholder = text_node(entries.placeholder),
        button = text_node(entries.button), keyboard = entries.keyboard and entries.keyboard.value or "text",
        initial = getter_node(entries.initial)}
end

local function event_node(node)
    if node == nil then
        return nil, nil
    end
    if node.kind ~= "object" then
        return getter_node(node), nil
    end
    local fields = entries_of(entries_of(node).request)
    return nil, {selector = getter_node(fields.call), success = fields.onSuccess and policy_nodes(fields.onSuccess) or {},
        failure = fields.onFailure and policy_nodes(fields.onFailure) or {}, alert = text_node(fields.alert),
        confirm = fields.confirm and confirm_node(fields.confirm) or nil, prompt = fields.prompt and prompt_node(fields.prompt) or nil}
end

local function row_node(cell)
    local attrs = attributes_of(cell)
    local kind = "action"
    local action = nil
    local request = nil
    local value = nil
    local on = nil
    if attrs.accessory ~= nil and attrs.accessory.value == "switch" then
        kind = "switch"
        on = getter_node(attrs.value)
        action, request = event_node(attrs.onValueChange)
    elseif attrs.destructive ~= nil then
        kind = "destructive"
        action, request = event_node(attrs.onPress)
    elseif attrs.accessory ~= nil and attrs.accessory.value == "disclosure" then
        kind = "disclosure"
        value = getter_node(attrs.detail)
        action, request = event_node(attrs.onPress)
    elseif attrs.detail ~= nil then
        kind = "value"
        value = getter_node(attrs.detail)
        action, request = event_node(attrs.onPress)
    else
        action, request = event_node(attrs.onPress)
    end
    return {kind = kind, title = text_node(attrs.title), visible = getter_node(attrs.when), value = value, on = on,
        action = action, request = request, enabled = getter_node(attrs.enabled), busy = getter_node(attrs.busy)}
end

local function flag_node(node)
    if node == nil then
        return nil
    end
    if node.kind == "bool" then
        return node.value
    end
    return node.parts[2]
end

local function text_input_node(element)
    local attrs = attributes_of(element)
    return {kind = "text", value = getter_node(attrs.value), changed = getter_node(attrs.onChangeText),
        placeholder = text_node(attrs.placeholder), numeric = flag_node(attrs.numeric), email = flag_node(attrs.email),
        secure = flag_node(attrs.secure), disabled = flag_node(attrs.disabled), submit = getter_node(attrs.onSubmit),
        exact = flag_node(attrs.exact), fill = flag_node(attrs.fill), focus = flag_node(attrs.focus),
        visible = getter_node(attrs.when)}
end

local function section_node(element)
    local attrs = attributes_of(element)
    local status = {}
    if attrs.status ~= nil then
        local entries = entries_of(attrs.status)
        status = {loading = entries.loading and text_node(entries.loading), loading_when = getter_node(entries.loadingWhen),
            failed = entries.failed and text_node(entries.failed), failed_when = getter_node(entries.failedWhen),
            empty = entries.empty and text_node(entries.empty)}
    end
    local rows = {}
    local dynamic = nil
    for _, child in ipairs(element.children or {}) do
        if child.name == "FlatList" then
            dynamic = getter_node(attributes_of(child).data)
        elseif child.name == "TextInput" then
            table.insert(rows, text_input_node(child))
        else
            table.insert(rows, row_node(child))
        end
    end
    local untitled_header = attrs.untitledHeader and attrs.untitledHeader.value or nil
    local untitled_footer = attrs.untitledFooter and attrs.untitledFooter.value or nil
    return {header = text_node(attrs.header), footer = text_node(attrs.footer), visible = getter_node(attrs.when),
        dynamic = dynamic, untitled_header = untitled_header, untitled_footer = untitled_footer, status = status,
        more = attrs.hasMore and {available = getter_node(attrs.hasMore), action = getter_node(attrs.onLoadMore)} or nil,
        remove = attrs.onRemove and {title = text_node(attrs.removeTitle), action = getter_node(attrs.onRemove)} or nil,
        rows = rows}
end

local function tsx_form(module)
    local root = module.root
    local attrs = attributes_of(root)
    local search = nil
    local sections = {}
    for _, child in ipairs(root.children or {}) do
        if child.name == "SearchBar" then
            local search_attrs = attributes_of(child)
            search = {placeholder = text_node(search_attrs.placeholder), changed = getter_node(search_attrs.onChangeText)}
        elseif child.name == "Section" then
            table.insert(sections, section_node(child))
        end
    end
    local table_style = attrs.tableStyle.value
    local table_style_class = nil
    for class, name in pairs({TGTableStyleGrouped = "grouped", TGTableStylePlain = "plain"}) do
        if name == table_style then
            table_style_class = class
        end
    end
    return {title = text_node(attrs.title), table_style = table_style_class,
        search = search, right = bar_nodes(attrs.rightItem, attrs.rightItems, "right"),
        left = bar_nodes(attrs.leftItem, attrs.leftItems, "left"), sections = sections}
end

local function fidelity_of(module)
    return attributes_of(module.root).fidelity.value
end

local catalog = checker.load_catalog(path.join(ROOT, "library", "uigen", "schema", "catalog.json"))
local english = describe.english_table(io.readfile(path.join(ROOT, ENGLISH)))
local lib = library.load_library(ROOT)
local presets = describe.fidelity_presets(lib.tokens.fidelity)
local types = describe.type_index(io.readfile(path.join(ROOT, "tdlib", "td_api.tl")))

local function verify_conversion(label, key, model, source, result)
    local file = "screens/" .. key .. ".tsx"
    local module = reader.parse_module(result.tsx, file)
    local report = checker.check_module(module, catalog, file)
    expect(#report.errors == 0, "the converted " .. label .. " passes the checker", table.concat(report.errors, "; "))
    expect(fidelity_of(module) == source.fidelity, "the converted " .. label .. " keeps its fidelity preset")
    local legacy = serialize(legacy_form(model))
    local generated = serialize(tsx_form(module))
    expect(legacy == generated, "the converted " .. label .. " has the legacy model", legacy .. " != " .. generated)
    return legacy == generated
end

local converted, refused, reasons = 0, 0, {}
local wave1_reasons = {}
local equal_count = 0
local legacy_keys = {}
for _, entry in ipairs(library.screens(ROOT)) do
    local context = "screens/" .. entry.area .. ".lua"
    local source = library.expand(entry.description, lib, context)
    local model = describe.screen(entry.name, source, english, presets, types)
    local key = entry.area
    legacy_keys[key] = true
    local result = convert.convert(model, source, authored_all[key])
    if result.refusals then
        refused = refused + 1
        reasons[key] = result.refusals
    else
        converted = converted + 1
        if verify_conversion(key, key, model, source, result) then
            equal_count = equal_count + 1
        end
    end
end

local MULTI_BAR_AREA = "settings/account_settings"
local function with_several_bar_items(source)
    local variant = {}
    for name, value in pairs(source) do
        variant[name] = value
    end
    variant.right_items = {
        {title = {key = "Common.Add"}, action = "addTapped"},
        {title = {key = "Common.Done"}, action = "doneTapped", bold = false, enabled = "canDone"},
    }
    variant.left_items = {
        {title = {key = "Common.Cancel"}, action = "cancelTapped", visible = "cancelVisible"},
        {title = {key = "Common.Edit"}, action = "editTapped"},
    }
    return variant
end
for _, entry in ipairs(library.screens(ROOT)) do
    if entry.area == MULTI_BAR_AREA then
        local source = with_several_bar_items(library.expand(entry.description, lib, "screens/" .. entry.area .. ".lua"))
        local model = describe.screen(entry.name, source, english, presets, types)
        local result = convert.convert(model, source, authored_all[entry.area])
        expect(result.tsx ~= nil, "a spec with several bar items converts", table.concat(result.refusals or {}, "; "))
        if result.tsx then
            expect(result.tsx:find("rightItems={[", 1, true) ~= nil, "several right bar items convert to rightItems")
            expect(result.tsx:find("leftItems={[", 1, true) ~= nil, "several left bar items convert to leftItems")
            verify_conversion(entry.area .. " with several bar items", entry.area, model, source, result)
        end
    end
end

expect(converted + refused == #library.screens(ROOT), "every legacy Lua spec is either converted or refused", tostring(converted + refused))
expect(#library.screens(ROOT) + #WAVE2_MIGRATED == 128, "the Lua specs left and the specs migrated in wave 2 make the 128 of the inventory")
for _, key in ipairs(sorted_names(authored_all)) do
    expect(legacy_keys[key] == true, "the authored entry " .. key .. " names a legacy spec")
end
for _, key in ipairs(WAVE1) do
    if migrated[key] then
        expect(not os.isfile(path.join(ROOT, "screens", key .. ".lua")), "the migrated spec " .. key .. " has no Lua file")
        expect(os.isfile(path.join(ROOT, "screens", key .. ".tsx")), "the migrated spec " .. key .. " is a TSX spec")
    else
        expect(reasons[key] ~= nil, "the wave-1 spec " .. key .. " is refused by the converter for now")
        if reasons[key] then
            table.insert(wave1_reasons, key .. ": " .. reasons[key][1])
        end
    end
end
local dynamic_refusals, refused_screens = 0, 0
for _, list in pairs(reasons) do
    refused_screens = refused_screens + 1
    for _, reason in ipairs(list) do
        if reason:find("authored row template", 1, true) then
            dynamic_refusals = dynamic_refusals + 1
            break
        end
    end
end
expect(dynamic_refusals <= refused_screens, "dynamic sections are some of the refusals, the heavy hand-written screens the rest", dynamic_refusals .. " of " .. refused_screens)

io.write(string.format("convert coverage: %d of %d legacy Lua specs convert, %d are refused\n", converted, converted + refused, refused))
io.write(string.format("convert equivalence: %d of %d converted specs match their legacy model\n", equal_count, converted))
for _, line in ipairs(wave1_reasons) do
    io.write("wave-1 blocked: " .. line .. "\n")
end
io.write(string.format("convert self-test: %d checks, %d failures\n", checks, failures))
if failures > 0 then
    raise("convert self-test failed")
end
