local ROOT = path.absolute(path.join(os.scriptdir(), "..", ".."))
local checker = import("spec.checker", {rootdir = path.join(ROOT, "uigen")})
local registry = import("spec.registry", {rootdir = path.join(ROOT, "uigen")})
local dts = import("spec.dts", {rootdir = path.join(ROOT, "uigen")})

local checks, failures = 0, 0

local function expect(condition, label, detail)
    checks = checks + 1
    if not condition then
        failures = failures + 1
        io.write("FAIL " .. label .. (detail and (": " .. detail) or "") .. "\n")
    end
end

local function attempt(fn, a, b, c)
    local result, failure
    try {
        function () result = fn(a, b, c) end,
        catch {
            function (err) failure = tostring(err or "failed") end
        }
    }
    if failure then
        return false, failure
    end
    return true, result
end

local function has(text, fragment)
    return text:find(fragment, 1, true) ~= nil
end

local function contains(messages, fragment)
    for _, message in ipairs(messages) do
        if message:find(fragment, 1, true) then
            return true
        end
    end
    return false
end

local CATALOG_PATH = path.join(ROOT, "uigen", "schema", "catalog.json")
local BASE = '{content: {t: "text", on: "bool"}}'

local function screen(contract, body)
    return "export const contract: ScreenContract = " .. contract .. ";\nexport default (\n  <Screen title=\"Test\">" .. body .. "</Screen>\n);\n"
end

local function check_with(catalog, source)
    local ok, report = attempt(checker.check_source, source, "bubble.tsx", catalog)
    if ok then
        return report
    end
    return nil, report
end

local function plugin_errors(plugin)
    local _, errors = registry.check_plugins({plugin}, checker.load_catalog(CATALOG_PATH), "test.json")
    return errors
end

local function bubble(overrides)
    local entry = {kind = "Bubble", class = "AcmeBubbleView", factory = "bubbleWithOutgoing:", args = {"outgoing"}, props = {outgoing = "bool", tailPath = "path", tailStyle = "style", text = "text", onLongPress = "event:none"}, children = "none"}
    for key, value in pairs(overrides or {}) do
        entry[key] = value
    end
    return entry
end

local plugins = registry.load_plugins(path.join(ROOT, "uigen", "tests", "fixtures", "plugin_bubble.json"))
local kinds, errors = registry.check_plugins(plugins, checker.load_catalog(CATALOG_PATH), "plugin_bubble.json")
expect(#errors == 0, "the bubble plugin is valid", table.concat(errors, "; "))
expect(kinds.Bubble and kinds.Bubble.class == "AcmeBubbleView", "Bubble maps to AcmeBubbleView")
expect(kinds.Bubble.factory == "bubbleWithOutgoing:" and kinds.Bubble.args[1] == "outgoing", "the factory and its args are kept")
expect(kinds.Bubble.props.onLongPress == "event:none", "an event prop keeps its type")
expect(kinds.Bubble.props.tailPath == "path", "a path prop keeps its type")

local typed = {kind = "Seekbar", class = "AcmeSeekView", factory = "seekbarWithTitle:", args = {"title"}, props = {title = "text", onSeek = "event:interval", onOpen = "event:url"}, events = {onSeek = {property = "seekAction"}, onOpen = {property = "openAction"}}, eventOrder = {"onSeek", "onOpen"}, children = "none"}
expect(#plugin_errors(typed) == 0, "an event with an interval and a url payload is valid", table.concat(plugin_errors(typed), "; "))
local unknown = bubble({kind = "Seekbar", props = {outgoing = "bool", onSeek = "event:nosuch"}, events = {onSeek = {property = "seekAction"}}, eventOrder = {"onSeek"}})
expect(#plugin_errors(unknown) > 0, "an event with an unknown payload is refused")

local row = {kind = "Block", class = "AcmeBlockData", factory = "dataWithItem:linkAction:", args = {"item"}, props = {item = "object:AcmeItem", onLink = "event:url"}, rowEvents = {"onLink"}, placement = "row", children = "none"}
expect(#plugin_errors(row) == 0, "a row event is a trailing factory label", table.concat(plugin_errors(row), "; "))
local labelled = {kind = "Block", class = "AcmeBlockData", factory = "dataWithItem:", args = {"item"}, props = {item = "object:AcmeItem", onLink = "event:url"}, rowEvents = {"onLink"}, placement = "row", children = "none"}
expect(#plugin_errors(labelled) > 0, "a row event needs its own factory label")
local notEvent = {kind = "Block", class = "AcmeBlockData", factory = "dataWithItem:linkAction:", args = {"item"}, props = {item = "object:AcmeItem", onLink = "text"}, rowEvents = {"onLink"}, placement = "row", children = "none"}
expect(#plugin_errors(notEvent) > 0, "a row event names an event prop")
local both = {kind = "Block", class = "AcmeBlockData", factory = "dataWithItem:linkAction:", args = {"item"}, props = {item = "object:AcmeItem", onLink = "event:url"}, rowEvents = {"onLink"}, events = {onLink = {property = "linkAction"}}, eventOrder = {"onLink"}, placement = "row", children = "none"}
expect(#plugin_errors(both) > 0, "a row event is not also an events entry")
local header = {kind = "Block", class = "AcmeBlockData", factory = "dataWithItem:linkAction:", args = {"item"}, props = {item = "object:AcmeItem", onLink = "event:url"}, rowEvents = {"onLink"}, placement = "tableHeader", children = "none"}
expect(#plugin_errors(header) > 0, "row events need a row placement")

local catalog = registry.merged_catalog(checker.load_catalog(CATALOG_PATH), kinds)

local ts = dts.emit_uigen(catalog)
expect(has(ts, "tailPath?: string;"), "a path prop is a string in the .d.ts", "no tailPath line")

local good = screen(BASE, '<Bubble outgoing={true} text="hi" tailPath="M 0 0 L 6 0 L 0 10 Z" tailStyle={styles.tailOutgoing} onLongPress={delegate.longPressed} />')
local report, failure = check_with(catalog, good)
expect(report ~= nil, "a Bubble with a path, a style and an event checks", failure)
if report then
    expect(#report.errors == 0, "the Bubble screen has no errors", table.concat(report.errors, "; "))
    expect(report.delegates.longPressed and report.delegates.longPressed.payload == "none", "onLongPress records a none delegate")
end

local refusals = {
    {'<Bubble tailPath="Q 1 2" />', "only absolute commands M, L, C, Z, H and V are allowed, found 'Q'"},
    {'<Bubble tailPath={5} />', "expects a path string"},
    {'<Bubble bogus="x" />', "bogus"},
}
for _, case in ipairs(refusals) do
    local bad_report, bad_failure = check_with(catalog, screen(BASE, case[1]))
    local messages = bad_report and bad_report.errors or {bad_failure}
    expect(contains(messages, case[2]), "refuses " .. case[1], table.concat(messages, "; "))
end

local plugin_refusals = {
    {(function () local entry = bubble() entry.children = nil return entry end)(), "has no 'children'"},
    {bubble({colour = "red"}), "has the unknown key 'colour'"},
    {bubble({kind = "bubble"}), "kind must be an upper camel name"},
    {bubble({kind = "Text"}), "kind Text is a catalog kind"},
    {bubble({class = "tg bubble"}), "class must be a class name"},
    {bubble({children = "many"}), "children must be none, elements, text or template"},
    {bubble({factory = "bubbleWithOutgoing"}), "factory is a selector whose labels are the args"},
    {bubble({factory = "bubbleWithOutgoing:text:"}), "factory is a selector whose labels are the args"},
    {bubble({args = {"missing"}}), "arg missing is not a prop"},
    {bubble({props = {outgoing = "bool", colour = "colour"}}), "Bubble.colour has type 'colour'"},
}
for _, case in ipairs(plugin_refusals) do
    local messages = plugin_errors(case[1])
    expect(contains(messages, case[2]), "refuses " .. case[2], table.concat(messages, "; "))
end

local _, duplicate_errors = registry.check_plugins({plugins[1], plugins[1]}, checker.load_catalog(CATALOG_PATH), "test.json")
expect(contains(duplicate_errors, "kind Bubble is registered twice"), "a kind registered twice is refused", table.concat(duplicate_errors, "; "))

local function picker(overrides)
    local entry = {kind = "Picker", class = "AcmePicker", factory = "picker", args = {}, props = {sources = "keyed:camera|library", onPick = "event:image", title = "text"}, children = "elements", childKind = "PickerField", placement = "tableHeader", keyed = {sources = {values = {camera = "AcmeSourceCamera", library = "AcmeSourceLibrary"}, titles = "sourceTitles", types = "sourceTypes"}}, events = {onPick = {property = "pickAction"}}, eventOrder = {"onPick"}}
    for key, value in pairs(overrides or {}) do
        entry[key] = value
    end
    return entry
end

local function picker_field(overrides)
    local entry = {kind = "PickerField", class = "AcmeField", factory = "fieldWithIdentifier:", args = {"title"}, props = {title = "text"}, children = "none", placement = "child", element = "TextInput", into = "fields"}
    for key, value in pairs(overrides or {}) do
        entry[key] = value
    end
    return entry
end

local CATALOG = checker.load_catalog(CATALOG_PATH)
local function plugin_errors_of(list)
    local _, errors = registry.check_plugins(list, CATALOG, "test.json")
    return errors
end
local good_kinds, good_errors = registry.check_plugins({picker(), picker_field()}, CATALOG, "test.json")
expect(#good_errors == 0, "a keyed prop and a child kind are valid", table.concat(good_errors, "; "))
expect(good_kinds.PickerField and good_kinds.PickerField.into == "fields", "a child kind keeps the array it fills")
local merged = registry.merged_catalog(CATALOG, good_kinds)
expect(merged.kinds.Picker and merged.kinds.Picker.childElement == "TextInput", "a parent names the catalog element of its children")
expect(merged.kinds.PickerField == nil, "a child kind is not a catalog kind")
local extra_key = picker({keyed = {sources = {values = {camera = "AcmeSourceCamera", library = "AcmeSourceLibrary", video = "AcmeSourceVideo"}, titles = "sourceTitles", types = "sourceTypes"}}})
expect(#plugin_errors_of({extra_key, picker_field()}) > 0, "a keyed value for an option that is not listed is refused")
local missing_key = picker({keyed = {sources = {values = {camera = "AcmeSourceCamera"}, titles = "sourceTitles", types = "sourceTypes"}}})
expect(#plugin_errors_of({missing_key, picker_field()}) > 0, "a keyed option without a value is refused")
local no_child = picker({childKind = "Missing"})
expect(#plugin_errors_of({no_child, picker_field()}) > 0, "a child kind that is not registered is refused")
local bad_element = picker_field({element = "NoSuchElement"})
expect(#plugin_errors_of({picker(), bad_element}) > 0, "a child element that is not a catalog kind is refused")
local bad_into = picker_field({into = "not a name"})
expect(#plugin_errors_of({picker(), bad_into}) > 0, "a child into names a property")

io.write(string.format("registry self-test: %d checks, %d failures\n", checks, failures))
if failures > 0 then
    raise("registry self-test failed")
end
