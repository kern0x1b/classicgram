import("describe", {rootdir = os.scriptdir()})
import("emit", {rootdir = os.scriptdir()})
import("library", {rootdir = os.scriptdir()})

local SAMPLE_TEXT = {key = "Common.Done"}
local SAMPLE_GETTER = {value = "galleryValue", visible = "galleryFlag", enabled = "galleryFlag", on = "galleryFlag",
    dynamic = "galleryRows", sections = "gallerySections", index_titles = "galleryIndexTitles",
    segment_items = "gallerySegments", segment_selected = "gallerySegment"}
local SAMPLE_TONES = {"accent", "info"}

local function sorted_params(component)
    local names = {}
    for name in pairs(component.params) do
        table.insert(names, name)
    end
    table.sort(names)
    return names
end

local function optional_params(component)
    local found = {}
    local function walk(node)
        if type(node) == "string" and node:sub(-1) == "?" then
            found[node:sub(2, -2)] = true
        elseif type(node) == "table" then
            for _, value in pairs(node) do
                walk(value)
            end
        end
    end
    walk(component.template)
    return found
end

local function dimensions(component)
    local optional = optional_params(component)
    local result = {}
    for _, name in ipairs(sorted_params(component)) do
        local kind = component.params[name]
        if optional[name] then
            table.insert(result, {param = name, values = {false, true}})
        elseif kind == "boolean" then
            table.insert(result, {param = name, values = {false, true}})
        elseif kind == "tone" then
            table.insert(result, {param = name, values = SAMPLE_TONES})
        end
    end
    return result
end

local function states(component)
    local combined = {{}}
    for _, dimension in ipairs(dimensions(component)) do
        local next_states = {}
        for _, state in ipairs(combined) do
            for _, value in ipairs(dimension.values) do
                local extended = {}
                for key, chosen in pairs(state) do
                    extended[key] = chosen
                end
                extended[dimension.param] = value
                table.insert(next_states, extended)
            end
        end
        combined = next_states
    end
    return combined
end

local function sample(component, name, kind, choice, serial)
    if kind == "identifier" then
        return "gallery_" .. name .. "_" .. serial
    end
    if kind == "localized" or kind == "text" then
        return SAMPLE_TEXT
    end
    if kind == "getter" then
        return SAMPLE_GETTER[name]
    end
    if kind == "setter" then
        return "gallerySetFlag:"
    end
    if kind == "action" then
        return "galleryAction"
    end
    if kind == "tone" or kind == "boolean" then
        return choice[name]
    end
    return nil
end

local function invocation(name, component, choice, serial)
    local node = {component = name}
    local optional = optional_params(component)
    for _, param in ipairs(sorted_params(component)) do
        local kind = component.params[param]
        if kind == "rows" then
            node[param] = {{component = "value_row", id = "gallery_inner_" .. serial, title = SAMPLE_TEXT,
                value = SAMPLE_GETTER.value, copy = false}}
        elseif optional[param] then
            if choice[param] then
                node[param] = sample(component, param, kind, choice, serial)
            end
        else
            node[param] = sample(component, param, kind, choice, serial)
        end
    end
    return node
end

local function description(lib)
    local sections, serial = {}, 0
    local names = {}
    for name in pairs(lib.components) do
        table.insert(names, name)
    end
    table.sort(names)
    for _, name in ipairs(names) do
        local component = lib.components[name]
        if component.kind == "section" then
            for _, choice in ipairs(states(component)) do
                serial = serial + 1
                table.insert(sections, invocation(name, component, choice, serial))
            end
        else
            local rows = {}
            for _, choice in ipairs(states(component)) do
                serial = serial + 1
                table.insert(rows, invocation(name, component, choice, serial))
            end
            table.insert(sections, {id = "component_" .. name, header = SAMPLE_TEXT, rows = rows})
        end
    end
    table.insert(sections, {id = "formats", header = SAMPLE_TEXT, rows = {
        {id = "gallery_date", kind = "value", title = SAMPLE_TEXT,
            value = {source = "galleryDate", format = "date", missing = SAMPLE_TEXT}},
        {id = "gallery_relative", kind = "value", title = SAMPLE_TEXT,
            value = {source = "galleryDate", format = "relative", missing = SAMPLE_TEXT}},
        {id = "gallery_subtitle", kind = "subtitle", title = SAMPLE_TEXT, subtitle = SAMPLE_TEXT},
        {id = "gallery_subtitle_action", kind = "subtitle", title = SAMPLE_TEXT,
            subtitle = {source = "galleryValue"}, action = "galleryPickSubtitle"},
        {id = "gallery_subtitle_styled", kind = "subtitle", title = SAMPLE_TEXT, subtitle = {source = "galleryValue"},
            title_style = "bold17", detail_style = "system", detail_lines = 2, disclosure = true, action = "galleryPickSubtitle"},
        {id = "gallery_subtitle_small", kind = "subtitle", title = SAMPLE_TEXT, subtitle = SAMPLE_TEXT,
            title_style = "regular15", detail_style = "regular12"},
        {id = "gallery_text", kind = "text", title = SAMPLE_TEXT, value = SAMPLE_GETTER.value,
            changed = "gallerySetText:", placeholder = SAMPLE_TEXT},
        {id = "gallery_checked", kind = "value", title = SAMPLE_TEXT, value = SAMPLE_GETTER.value, checked = SAMPLE_GETTER.on},
        {id = "gallery_avatar", kind = "avatar", title = SAMPLE_TEXT, subtitle = {source = "galleryValue"},
            avatar = {source = "galleryUserId"}, action = "galleryPickSubtitle"},
        {id = "gallery_chat_avatar", kind = "avatar", title = SAMPLE_TEXT, subtitle = {source = "galleryValue"},
            avatar = {source = "galleryChatId", chat = true}},
        {id = "gallery_image", kind = "image", title = SAMPLE_TEXT, subtitle = {source = "galleryValue"},
            image = {source = "galleryImage"}},
        {id = "gallery_number", kind = "disclosure", title = SAMPLE_TEXT, value = SAMPLE_GETTER.value,
            action = {request = "gallerySetNumber:", on_success = {}, on_failure = {}, prompt = {
                title = SAMPLE_TEXT, message = {source = "galleryValue"}, placeholder = SAMPLE_TEXT,
                button = SAMPLE_TEXT, keyboard = "number", initial = "galleryValue"}}},
    }})
    table.insert(sections, {id = "editing", header = SAMPLE_TEXT, dynamic = SAMPLE_GETTER.dynamic,
        reorder = "galleryMoveRowFrom:to:", remove = {setter = "galleryRemoveRowAt:", title = SAMPLE_TEXT},
        more = {available = SAMPLE_GETTER.on, action = "galleryLoadMore"},
        status = {loading = SAMPLE_GETTER.on, loading_text = SAMPLE_TEXT, failed = SAMPLE_GETTER.on,
            failed_text = SAMPLE_TEXT, empty_text = SAMPLE_TEXT}})
    return {
        style = "grouped",
        fidelity = "settings_grouped",
        title = SAMPLE_TEXT,
        copied = SAMPLE_TEXT,
        editable = true,
        left = {title = SAMPLE_TEXT, action = "galleryLeftBarTapped", enabled = SAMPLE_GETTER.enabled},
        search = {placeholder = SAMPLE_TEXT, changed = "gallerySetText:", submitted = "galleryRefresh",
            status = SAMPLE_GETTER.value},
        refresh = {action = "galleryRefresh"},
        reveal_checked = true,
        sections = sections,
        section_list = SAMPLE_GETTER.sections,
        section_index = SAMPLE_GETTER.index_titles,
        segmented = {items = SAMPLE_GETTER.segment_items, selected = SAMPLE_GETTER.segment_selected,
            select = "gallerySelectSegment:", touch = "up", style = "buttonGroup"},
        bottom_button = {title = "galleryBottomTitle", action = "galleryBottomPressed", enabled = SAMPLE_GETTER.enabled,
            visible = SAMPLE_GETTER.on},
    }
end

local function move_stub(name)
    local first, second = name:match("^(%w+):(%w+):$")
    return "- (void)" .. first .. ":(NSInteger)from " .. second .. ":(NSInteger)to {"
end

local function stub_source(model)
    local lines = {
        '#import "TGGalleryScreenStub.h"',
        "",
        "@implementation TGGalleryScreenStub",
        "",
    }
    for _, entry in ipairs(model.selectors) do
        local declaration = entry.signature == "setter" and ("- (void)" .. entry.name .. "(BOOL)on {")
            or entry.signature == "action" and ("- (void)" .. entry.name .. " {")
            or entry.signature == "value" and ("- (NSString *)" .. entry.name .. " {")
            or entry.signature == "count" and ("- (NSInteger)" .. entry.name .. " {")
            or entry.signature == "bool" and ("- (BOOL)" .. entry.name .. " {")
            or entry.signature == "timestamp" and ("- (long long)" .. entry.name .. " {")
            or entry.signature == "user_id" and ("- (int64_t)" .. entry.name .. " {")
            or entry.signature == "chat_id" and ("- (int64_t)" .. entry.name .. " {")
            or entry.signature == "image" and ("- (UIImage *)" .. entry.name .. " {")
            or entry.signature == "request_text" and ("- (void)" .. entry.name .. "(NSString *)value completion:(void (^)(BOOL success))completion {")
            or entry.signature == "text_setter" and ("- (void)" .. entry.name .. "(NSString *)text {")
            or entry.signature == "integer_setter" and ("- (void)" .. entry.name .. "(NSInteger)value {")
            or entry.signature == "move" and move_stub(entry.name)
            or ("- (NSArray *)" .. entry.name .. " {")
        local result = entry.signature == "value" and '\treturn @"Sample";'
            or entry.signature == "count" and "\treturn 1;"
            or entry.signature == "bool" and "\treturn YES;"
            or entry.signature == "array" and "\treturn @[];"
            or entry.signature == "sections" and "\treturn @[];"
            or entry.signature == "index_titles" and "\treturn nil;"
            or entry.signature == "titles" and "\treturn @[];"
            or entry.signature == "timestamp" and "\treturn 0;"
            or entry.signature == "user_id" and "\treturn 0;"
            or entry.signature == "chat_id" and "\treturn 0;"
            or entry.signature == "image" and "\treturn nil;"
            or entry.signature == "request_text" and "\tcompletion(YES);"
            or nil
        table.insert(lines, declaration)
        if result then
            table.insert(lines, result)
        end
        table.insert(lines, "}")
        table.insert(lines, "")
    end
    table.insert(lines, "@end")
    table.insert(lines, "")
    return table.concat(lines, "\n")
end

local function stub_header()
    return table.concat({'#import "TGGalleryScreen.h"', "", "@interface TGGalleryScreenStub : NSObject <TGGalleryScreenSource>", "@end", ""}, "\n")
end

function outputs(root)
    local lib = library.load_library(root)
    library.add_fixtures(lib, root)
    local english = describe.english_table(io.readfile(path.join(root, "src", "Resources", "Localization", "en.lproj", "Localizable.strings")))
    local presets = describe.fidelity_presets(lib.tokens.fidelity)
    local source = library.expand(description(lib), lib, "gallery")
    local model = describe.screen("gallery", source, english, presets)
    local files = {}
    files["TGGalleryScreen.h"] = emit.header(model)
    files["TGGalleryScreen.m"] = emit.implementation(model)
    files["TGGalleryScreenStub.h"] = stub_header()
    files["TGGalleryScreenStub.m"] = stub_source(model)
    return files, #model.sections
end

function generate(root, out_dir)
    local files, sections = outputs(root)
    os.mkdir(out_dir)
    for file, content in pairs(files) do
        io.writefile(path.join(out_dir, file), content)
    end
    return sections
end

function main(out_dir)
    local root = path.absolute(path.join(os.scriptdir(), "..", ".."))
    local target = path.absolute(out_dir or path.join(root, "build", "generated", "gallery"))
    print(string.format("generated the gallery with %d section(s) into %s", generate(root, target), target))
end
