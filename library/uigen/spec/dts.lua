local json = import("core.base.json")
local reader = import("reader", {rootdir = os.scriptdir()})
local sorted_keys = reader.sorted_keys

local CONTRACT = json.decode(io.readfile(path.join(os.scriptdir(), "..", "schema", "contract.json")))
local SECTION_OF = {load = "load", save = "save", derived = "derived", sheets = "sheet", list = "list", lists = "list", targets = "target"}
local MAP_KEYS = {derived = true, sheets = true, lists = true, targets = true}
local SHAPES = {content = "Record<string, ContentType | { list: \"item\" }>", item = "Record<string, ContentType>", choices = "Record<string, unknown>"}

local TS_CONTENT = {text = "string", bool = "boolean", int = "number", int64 = "number", double = "number"}
local TS_PROP = {text = "TextValue", bool = "boolean", number = "number", string = "string", path = "string", style = "StyleValue", list = "ReadonlyArray<unknown>", object = "Record<string, unknown>", objects = "ReadonlyArray<Record<string, unknown>>", binding = "unknown", status = "{ loading?: TextValue; failed?: TextValue; empty?: TextValue; loadingWhen?: boolean; failedWhen?: boolean }", sheet = "{ title: TextValue; options: unknown; onSelect: EventHandler }"}
local TS_PAYLOAD = {none = "", string = "payload: string", bool = "payload: boolean", number = "payload: number", point = "index: number, point: unknown", image = "payload: unknown", link = "payload: Record<string, unknown>"}
local TS_RESULT = {text = "string", bool = "boolean", int = "number", int64 = "number", double = "number", object = "unknown"}

function ts_prop(ptype)
    if ptype:sub(1, 5) == "enum:" then
        local options = {}
        for option in ptype:sub(6):gmatch("[^|]+") do
            table.insert(options, '"' .. option .. '"')
        end
        return table.concat(options, " | ")
    end
    if ptype:sub(1, 7) == "choice:" then
        local options = {}
        for option in ptype:sub(8):gmatch("[^|]+") do
            table.insert(options, '"' .. option .. '"')
        end
        table.insert(options, "unknown")
        return table.concat(options, " | ")
    end
    if ptype:sub(1, 6) == "event:" then
        return "EventValue"
    end
    if ptype:sub(1, 7) == "object:" then
        return "unknown"
    end
    if ptype:sub(1, 6) == "keyed:" then
        local fields = {}
        for option in ptype:sub(7):gmatch("[^|]+") do
            table.insert(fields, option .. "?: TextValue")
        end
        return "{ " .. table.concat(fields, "; ") .. " }"
    end
    if ptype == "float" or ptype == "int64" then
        return "number"
    end
    return TS_PROP[ptype]
end

function ts_field(ftype, screen)
    if type(ftype) == "table" then
        return screen .. "Item[]"
    end
    return TS_CONTENT[ftype]
end

function section_type(name)
    local fields = {}
    for _, field in ipairs(sorted_keys(CONTRACT.sections[name])) do
        local spec = CONTRACT.sections[name][field]
        table.insert(fields, field .. (spec.required and "" or "?") .. ": " .. spec.type)
    end
    return "{ " .. table.concat(fields, "; ") .. " }"
end

function contract_lines()
    local content = {}
    for _, name in ipairs(sorted_keys(CONTRACT.content)) do
        table.insert(content, '"' .. name .. '"')
    end
    local lines = {"  export type ContentType = " .. table.concat(content, " | ") .. ";", "  export interface ScreenContract {"}
    for _, key in ipairs(CONTRACT.keys) do
        local shape = SHAPES[key]
        if not shape then
            shape = section_type(SECTION_OF[key])
            if MAP_KEYS[key] then
                shape = "Record<string, " .. shape .. ">"
            end
        end
        table.insert(lines, "    " .. key .. "?: " .. shape .. ";")
    end
    table.insert(lines, "  }")
    return lines
end

function emit_uigen(catalog)
    local out = {}
    local function line(text)
        table.insert(out, text)
    end
    line('declare module "uigen" {')
    line("  export type TextValue = string | { key: string; args?: Array<{ format: 'text'; source: string }> };")
    line("  export type StyleValue = unknown;")
    line("  export interface ActionRef { readonly action: string }")
    line("  export type EventHandler = (payload: any) => void;")
    local events = {}
    for _, name in ipairs(sorted_keys(CONTRACT.events)) do
        table.insert(events, CONTRACT.events[name])
    end
    line("  export type EventObject = " .. table.concat(events, " | ") .. ";")
    line("  export type EventValue = EventHandler | ActionRef | EventObject;")
    line("  export type LoadResult<T> = { ok: true; value: T } | { ok: false; error: string };")
    line("  export type SaveResult = { ok: true } | { ok: false; error: string };")
    line("  export interface CommonProps { style?: StyleValue; when?: boolean; children?: unknown }")
    for _, text in ipairs(contract_lines()) do
        line(text)
    end
    for _, name in ipairs(sorted_keys(catalog.kinds)) do
        local kind = catalog.kinds[name]
        local required = {}
        for _, prop in ipairs(kind.required or {}) do
            required[prop] = true
        end
        line("  export interface " .. name .. "Props extends CommonProps {")
        for _, prop in ipairs(sorted_keys(kind.props or {})) do
            line("    " .. prop .. (required[prop] and "" or "?") .. ": " .. ts_prop(kind.props[prop]) .. ";")
        end
        line("  }")
    end
    for _, name in ipairs(sorted_keys(catalog.kinds)) do
        line("  export const " .. name .. ": (props: " .. name .. "Props) => JSX.Element;")
    end
    line("  export namespace JSX {")
    line("    export interface Element {}")
    line("    export interface IntrinsicElements {")
    for _, name in ipairs(sorted_keys(catalog.kinds)) do
        line("      " .. name .. ": " .. name .. "Props;")
    end
    line("    }")
    line("  }")
    line("}")
    line('declare module "uigen/jsx-runtime" { export { JSX } from "uigen"; }')
    line("declare const dto: Record<string, any>;")
    line("declare const item: Record<string, any>;")
    line("declare const delegate: Record<string, (...args: any[]) => void>;")
    line('declare const actions: Record<string, import("uigen").ActionRef>;')
    line('declare const styles: Record<string, import("uigen").StyleValue>;')
    line("declare const tokens: Record<string, any>;")
    return table.concat(out, "\n") .. "\n"
end

function emit_screen(report, screen)
    local out = {}
    local function line(text)
        table.insert(out, text)
    end
    line('import type { ActionRef, EventHandler, LoadResult, SaveResult } from "uigen";')
    line("export interface " .. screen .. "Item {")
    for _, field in ipairs(sorted_keys(report.item)) do
        line("  " .. field .. ": " .. ts_field(report.item[field], screen) .. ";")
    end
    line("}")
    line("export interface " .. screen .. "Content {")
    for _, field in ipairs(sorted_keys(report.content)) do
        line("  " .. field .. ": " .. ts_field(report.content[field], screen) .. ";")
    end
    line("}")
    local members = {}
    for _, bridge in ipairs(report.bridges) do
        local params = {}
        for _, arg in ipairs(bridge.args or {}) do
            table.insert(params, arg .. ": " .. ts_field(report.content[arg], screen))
        end
        local returns
        if bridge.kind == "load" then
            returns = "LoadResult<" .. screen .. "Content>"
        elseif bridge.kind == "save" then
            returns = "SaveResult"
        else
            returns = ts_field(report.content[bridge.field], screen)
        end
        members[bridge.name] = bridge.name .. "(" .. table.concat(params, ", ") .. "): " .. returns .. ";"
    end
    for _, name in ipairs(sorted_keys(report.delegates)) do
        local delegate = report.delegates[name]
        local params = {}
        if delegate.payload == "result" then
            for index, arg in ipairs(delegate.args) do
                params[index] = arg .. ": " .. TS_RESULT[report.content[arg]]
            end
        else
            params[1] = TS_PAYLOAD[delegate.payload]
        end
        members[name] = name .. "(" .. table.concat(params, ", ") .. "): void;"
    end
    line("export interface " .. screen .. "Bridge {")
    for _, name in ipairs(sorted_keys(members)) do
        line("  " .. members[name])
    end
    line("}")
    line("declare global {")
    line("  const dto: " .. screen .. "Content;")
    line("  const delegate: " .. screen .. "Bridge;")
    local actions = {}
    for _, name in ipairs(sorted_keys(report.actions)) do
        table.insert(actions, name .. ": ActionRef")
    end
    line("  const actions: { " .. table.concat(actions, "; ") .. " };")
    line("  const item: " .. screen .. "Item & { selected: boolean };")
    line("  const styles: Record<string, unknown>;")
    line("  const tokens: Record<string, unknown>;")
    line("}")
    return table.concat(out, "\n") .. "\n"
end
