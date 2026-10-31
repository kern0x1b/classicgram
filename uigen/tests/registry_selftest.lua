local ROOT = path.absolute(path.join(os.scriptdir(), "..", ".."))
local checker = import("spec.checker", {rootdir = path.join(ROOT, "uigen")})
local registry = import("spec.registry", {rootdir = path.join(ROOT, "uigen")})
local dts = import("spec.dts", {rootdir = path.join(ROOT, "uigen")})
local copy = import("generator.copy", {rootdir = path.join(ROOT, "uigen")})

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

local plugins = registry.load_plugins(path.join(ROOT, "uigen", "tests", "fixtures", "plugin_bubble.json"))
local kinds, errors = registry.check_plugins(plugins, checker.load_catalog(CATALOG_PATH), "plugin_bubble.json")
expect(#errors == 0, "the bubble plugin is valid", table.concat(errors, "; "))
expect(kinds.Bubble and kinds.Bubble.class == "AcmeBubbleView", "Bubble maps to AcmeBubbleView")
expect(kinds.Bubble.props.onLongPress == "event:none", "an event becomes an event:none prop")
expect(kinds.Bubble.props.tailPath == "path", "a path prop keeps its type")

local catalog = checker.load_catalog(CATALOG_PATH)
for kind, entry in pairs(kinds) do
    catalog.kinds[kind] = entry
end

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
    {{kind = "Bubble", class = "AcmeBubbleView", props = {}, events = {}, slots = {}}, "has no 'children'"},
    {{kind = "Bubble", class = "AcmeBubbleView", props = {}, events = {}, slots = {}, children = "none", colour = "red"}, "has the unknown key 'colour'"},
    {{kind = "bubble", class = "AcmeBubbleView", props = {}, events = {}, slots = {}, children = "none"}, "kind must be an upper camel name"},
    {{kind = "Text", class = "AcmeText", props = {}, events = {}, slots = {}, children = "none"}, "kind Text is a catalog kind"},
    {{kind = "Bubble", class = "tg bubble", props = {}, events = {}, slots = {}, children = "none"}, "class must be a class name"},
    {{kind = "Bubble", class = "AcmeBubbleView", props = {}, events = {}, slots = {}, children = "many"}, "children must be none, elements, text or template"},
    {{kind = "Bubble", class = "AcmeBubbleView", props = {onLongPress = "text"}, events = {"onLongPress"}, slots = {}, children = "none"}, "event onLongPress is also a prop"},
    {{kind = "Bubble", class = "AcmeBubbleView", props = {}, events = {"longPress"}, slots = {}, children = "none"}, "event names are on"},
    {{kind = "Bubble", class = "AcmeBubbleView", props = {}, events = {}, slots = {"tail"}, children = "none"}, "slot tail needs prop tailStyle of type style"},
    {{kind = "Bubble", class = "AcmeBubbleView", props = {x = "colour"}, events = {}, slots = {}, children = "none"}, "Bubble.x has type 'colour'"},
}
for _, case in ipairs(plugin_refusals) do
    local messages = plugin_errors(case[1])
    expect(contains(messages, case[2]), "refuses " .. case[2], table.concat(messages, "; "))
end

local twice = plugin_errors({kind = "Bubble", class = "AcmeBubbleView", props = {}, events = {}, slots = {}, children = "none"})
local _, duplicate_errors = registry.check_plugins({plugins[1], plugins[1]}, checker.load_catalog(CATALOG_PATH), "test.json")
expect(#twice == 0 and contains(duplicate_errors, "kind Bubble is registered twice"), "a kind registered twice is refused", table.concat(duplicate_errors, "; "))

local COMPLETE = [[
@implementation AcmeBubbleView
+ (instancetype)newWithProps:(AcmeProps *)props {
    return nil;
}
- (void)applyStyles:(AcmeStyleSet *)styles {
}
- (CGSize)sizeThatFits:(CGSize)size {
    return size;
}
- (void)setEvent:(NSString *)name handler:(void (^)(id payload))handler {
}
@end
]]
expect(#registry.missing_selectors(COMPLETE, "Acme") == 0, "a class implementing the four selectors has none missing")
local declared = registry.missing_selectors("- (void)applyStyles:(AcmeStyleSet *)styles;\n", "Acme")
expect(#declared == 4 and declared[2] == "- (void)applyStyles:(AcmeStyleSet *)styles", "a declaration is not an implementation", table.concat(declared, "; "))

local header = registry.emit_registry_header()
expect(has(header, "Class UGPluginClassForKind(NSString *kind);"), "the registry header declares UGPluginClassForKind")
local source = registry.emit_registry_source(plugins)
expect(has(source, '#import "AcmeBubbleView.h"'), "the registry imports the plugin class header")
expect(has(source, 'if ([kind isEqualToString:@"Bubble"]) {'), "the registry matches the kind")
expect(has(source, "return [AcmeBubbleView class];"), "the registry returns the class")
expect(has(copy.rewrite_text(source, "Acme"), "Class AcmePluginClassForKind(NSString *kind) {"), "the registry symbol is renamed at copy time")

io.write(string.format("registry self-test: %d checks, %d failures\n", checks, failures))
if failures > 0 then
    raise("registry self-test failed")
end
