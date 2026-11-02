local ROOT = path.absolute(path.join(os.scriptdir(), "..", ".."))
local emit = import("editor.emit", {rootdir = path.join(ROOT, "uigen")})
local validator = import("editor.validate", {rootdir = path.join(ROOT, "uigen")})
local json = import("core.base.json")

local EDITOR = path.join(ROOT, "uigen", "editor")

local checks, failures = 0, 0

local function expect(condition, label, detail)
    checks = checks + 1
    if not condition then
        failures = failures + 1
        io.write("FAIL " .. label .. (detail and (": " .. detail) or "") .. "\n")
    end
end

local function has(text, piece)
    return text:find(piece, 1, true) ~= nil
end

local problems = emit.stale(EDITOR)
expect(#problems == 0, "the editor files are the current emitted output", table.concat(problems, "; "))

local dts_text = io.readfile(path.join(EDITOR, "uigen.d.ts"))
expect(has(dts_text, "export interface ViewProps extends CommonProps {"), "a View kind has its own props, apart from the common props")
expect(has(dts_text, "| { pick: boolean }"), "the pick event is in the event object")
expect(has(dts_text, "off?: EventHandler"), "a navigate event takes off beside it")
expect(has(dts_text, "export const Screen: (props: ScreenProps) => JSX.Element;"), "the components are exported values")
expect(has(dts_text, "export interface ScreenContract {"), "the screen contract is declared")
expect(has(dts_text, "targets?: Record<string, { class: string; init: string[]; params: string[]; result: { selector: string; args: string[] } }>;"), "a target names its class, init, params and result")
expect(has(dts_text, "declare const dto: Record<string, any>;"), "the spec bindings are declared")

local function manifest_with(changes)
    local m = {uigen = 1, app = "Acme", generator = "objc", legacy = {"AcmeLocationPickerViewController"}, screens = {venue = {["$ref"] = "screens/group/venue.tsx"}}}
    for key, value in pairs(changes) do
        if value == false then
            m[key] = nil
        else
            m[key] = value
        end
    end
    return m
end

local function options_with(changes)
    local o = {prefix = "UG", fidelityModule = "tokens.fidelity", output = "build/x"}
    for key, value in pairs(changes) do
        if value == false then
            o[key] = nil
        else
            o[key] = value
        end
    end
    return o
end

local manifest_schema = json.decode(io.readfile(path.join(EDITOR, "uigen.manifest.schema.json")))
local options_schema = json.decode(io.readfile(path.join(EDITOR, "uigen.schema.json")))

local function accepts(schema, value, label)
    local errors = validator.validate(schema, json.decode(json.encode(value)))
    expect(#errors == 0, label, table.concat(errors, "; "))
end

local function refuses(schema, value, label, fragment)
    local errors = validator.validate(schema, json.decode(json.encode(value)))
    local found = false
    for _, message in ipairs(errors) do
        found = found or has(message, fragment)
    end
    expect(found, label, #errors == 0 and "accepted" or table.concat(errors, "; "))
end

accepts(manifest_schema, manifest_with({}), "a minimal manifest is accepted")
refuses(manifest_schema, manifest_with({uigen = 2}), "a format version other than 1 is refused", "should be 1")
refuses(manifest_schema, manifest_with({app = ""}), "an empty app name is refused", "shorter than 1")
refuses(manifest_schema, manifest_with({generator = "kotlin"}), "an unknown generator is refused", "should be one of objc, swift")
refuses(manifest_schema, manifest_with({screens = {}}), "a manifest with no screen is refused", "needs at least 1 entries")
refuses(manifest_schema, manifest_with({screens = {Venue = {["$ref"] = "screens/group/venue.tsx"}}}), "a screen id that is not lower_snake_case is refused", "is not a valid name")
refuses(manifest_schema, manifest_with({screens = {venue = {["$ref"] = "x.tsx", file = "y"}}}), "a screen entry takes only $ref", "is not an option of this file")
refuses(manifest_schema, manifest_with({screens = false}), "a manifest without screens is refused", "is missing 'screens'")
refuses(manifest_schema, manifest_with({legacy = {"not a class"}}), "a legacy name that is not a class is refused", "does not match")
refuses(manifest_schema, manifest_with({bogus = 1}), "an unknown manifest key is refused", "is not an option of this file")

accepts(options_schema, options_with({generator = "swift", typeMappings = {text = "NSString *"}}), "options with a generator and a type mapping are accepted")
accepts(options_schema, options_with({fidelityModule = false}), "a config file may leave a default out")
refuses(options_schema, options_with({prefix = 3}), "a prefix that is not a string is refused", "should be string")
refuses(options_schema, options_with({generator = "kotlin"}), "an unknown generator in the config is refused", "should be one of objc, swift")
refuses(options_schema, options_with({typeMappings = {text = 1}}), "a type mapping to a non-string is refused", "should be string")
refuses(options_schema, options_with({fidelity = {}}), "fidelity is an override, not a config key", "is not an option of this file")

io.write(string.format("uigen editor self-test: %d check(s), %d failure(s)\n", checks, failures))
if failures > 0 then
    raise("%s", "uigen editor self-test failed")
end
