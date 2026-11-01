import("core.base.json")
import("schema", {rootdir = path.join(os.scriptdir(), "..", "tdlib")})
import("media", {rootdir = os.scriptdir()})
import("request_table", {rootdir = os.scriptdir()})

local REAL_BUNDLE = "com%.kern0x1b%.telegram"
local DEMO_BUNDLE = "com.kern0x1b.telegram.demo"

local PRIMITIVES = {int32 = "int32", int53 = "int53", int64 = "int64", double = "double", string = "string", bytes = "bytes", Bool = "bool"}
local ESCAPES = {['"'] = '\\"', ["\\"] = "\\\\", ["\n"] = "\\n", ["\r"] = "\\r", ["\t"] = "\\t"}

local function scenario_files(projectdir)
    local files = os.files(path.join(projectdir, "demo", "scenario", "*.jsonl"))
    table.sort(files)
    return files
end

local function objc_string(line)
    return '@"' .. line:gsub("\\", "\\\\"):gsub('"', '\\"') .. '"'
end

local function json_string(text)
    return '"' .. (text:gsub('[\0-\31"\\]', function(c)
        return ESCAPES[c] or string.format("\\u%04x", c:byte())
    end)) .. '"'
end

local function fail(where, message)
    raise("demo scenario %s: %s", where, message)
end

local function default_value(token)
    if token:find("^vector<") then
        return "[]"
    end
    local primitive = PRIMITIVES[token]
    if primitive == "int64" then
        return '"0"'
    elseif primitive == "string" or primitive == "bytes" then
        return '""'
    elseif primitive == "bool" then
        return "false"
    elseif primitive then
        return "0"
    end
    return nil
end

local write_object

local function write_typed(value, token, where, ctors)
    local element = token:match("^vector<(.+)>$")
    if element then
        if type(value) ~= "table" or value["@type"] ~= nil then
            fail(where, "expected an array of " .. element)
        end
        local items = {}
        for index = 1, #value do
            items[index] = write_typed(value[index], element, string.format("%s[%d]", where, index), ctors)
        end
        return "[" .. table.concat(items, ",") .. "]"
    end
    local primitive = PRIMITIVES[token]
    if primitive == "bool" then
        if type(value) ~= "boolean" then
            fail(where, "expected a boolean")
        end
        return tostring(value)
    elseif primitive == "string" or primitive == "bytes" then
        if type(value) ~= "string" then
            fail(where, "expected a string")
        end
        return json_string(value)
    elseif primitive == "int64" then
        if type(value) ~= "string" or not value:find("^%-?%d+$") then
            fail(where, "int64 must be a decimal string")
        end
        return json_string(value)
    elseif primitive == "double" then
        if type(value) ~= "number" then
            fail(where, "expected a number")
        end
        return string.format("%.17g", value)
    elseif primitive then
        if type(value) ~= "number" or math.floor(value) ~= value then
            fail(where, "expected an integer")
        end
        return string.format("%d", value)
    end
    if type(value) ~= "table" or type(value["@type"]) ~= "string" then
        fail(where, "expected a TDLib object")
    end
    return write_object(value, where, ctors, token)
end

write_object = function(node, where, ctors, expected)
    local name = node["@type"]
    local ctor = type(name) == "string" and ctors[name]
    if not ctor or ctor.section ~= "types" then
        fail(where, "unknown constructor " .. tostring(name))
    end
    if expected and ctor.result ~= expected and ctor.name ~= expected then
        fail(where, name .. " is not a " .. expected)
    end
    local known = {["@type"] = true}
    for _, field in ipairs(ctor.fields) do
        known[field.name] = true
    end
    for key in pairs(node) do
        if not known[key] then
            fail(where, name .. " has no field " .. tostring(key))
        end
    end
    local parts = {json_string("@type") .. ":" .. json_string(name)}
    for _, field in ipairs(ctor.fields) do
        local field_where = where .. "." .. field.name
        local text
        if node[field.name] == nil then
            text = default_value(field.type)
        else
            text = write_typed(node[field.name], field.type, field_where, ctors)
        end
        if text then
            parts[#parts + 1] = json_string(field.name) .. ":" .. text
        end
    end
    return "{" .. table.concat(parts, ",") .. "}"
end

local function scenario_lines(projectdir, ctors)
    local lines_by_name = {}
    for _, file in ipairs(scenario_files(projectdir)) do
        local basename = path.basename(file)
        local name = (basename:gsub("%.jsonl$", ""))
        local lines = {}
        local number = 0
        for line in io.readfile(file):gmatch("[^\n]+") do
            number = number + 1
            local where = string.format("%s:%d", basename, number)
            local node = json.decode(line)
            if type(node) ~= "table" then
                fail(where, "not a JSON object")
            end
            lines[#lines + 1] = write_object(node, where, ctors)
        end
        lines_by_name[name] = lines
    end
    return lines_by_name
end

local function scenario_source(lines_by_name)
    local names = {}
    for name in pairs(lines_by_name) do
        names[#names + 1] = name
    end
    table.sort(names)
    local out = {
        "#import <Foundation/Foundation.h>",
        "",
        "NSArray<NSString *> *TGDemoScenarioLines(NSString *name) {",
    }
    for _, name in ipairs(names) do
        out[#out + 1] = '    if ([name isEqualToString:@"' .. name .. '"]) {'
        out[#out + 1] = "        return @["
        for _, line in ipairs(lines_by_name[name]) do
            out[#out + 1] = "            " .. objc_string(line) .. ","
        end
        out[#out + 1] = "        ];"
        out[#out + 1] = "    }"
    end
    out[#out + 1] = "    return nil;"
    out[#out + 1] = "}"
    return table.concat(out, "\n") .. "\n"
end

local function entitlements_source(projectdir)
    local text = io.readfile(path.join(projectdir, "src", "Resources", "entitlements.plist"))
    return (text:gsub(REAL_BUNDLE, DEMO_BUNDLE))
end

local DEMO_URL_TYPES = [[<key>CFBundleURLTypes</key>
	<array>
		<dict>
			<key>CFBundleTypeRole</key>
			<string>Editor</string>
			<key>CFBundleURLName</key>
			<string>com.kern0x1b.telegram.demo.devrun</string>
			<key>CFBundleURLSchemes</key>
			<array>
				<string>telegramdemo</string>
			</array>
		</dict>
	</array>]]

local function plist_string(text, key, value)
    local head = "<key>" .. key .. "</key>\n\t<string>"
    local start = text:find(head, 1, true)
    local stop = start and text:find("</string>", start, true)
    if not stop then
        raise("demo Info.plist: " .. key .. " is not where the generator expects it")
    end
    return text:sub(1, start - 1) .. head .. value .. text:sub(stop)
end

local function info_plist_source(projectdir)
    local text = io.readfile(path.join(projectdir, "src", "Resources", "Info.plist"))
    local closing = "\n\t</array>"
    local start = text:find("<key>CFBundleURLTypes</key>", 1, true)
    local stop = start and text:find(closing, start, true)
    if not stop then
        raise("demo Info.plist: the CFBundleURLTypes array is not where the generator expects it")
    end
    local source = text:sub(1, start - 1) .. DEMO_URL_TYPES .. text:sub(stop + #closing)
    source = plist_string(source, "CFBundleExecutable", "TelegramDemo")
    return plist_string(source, "CFBundleName", "TelegramDemo")
end

local function write_if_changed(file, content)
    if not (os.isfile(file) and io.readfile(file, {encoding = "binary"}) == content) then
        io.writefile(file, content, {encoding = "binary"})
    end
end

local function holds_directory(keep, relative)
    for name in pairs(keep) do
        if name:sub(1, #relative) == relative then
            return true
        end
    end
    return false
end

local function prune(dir, keep, prefix)
    for _, file in ipairs(os.files(path.join(dir, "*"))) do
        if not keep[prefix .. path.filename(file)] then
            os.rm(file)
        end
    end
    for _, sub in ipairs(os.dirs(path.join(dir, "*"))) do
        local relative = prefix .. path.filename(sub) .. "/"
        if holds_directory(keep, relative) then
            prune(sub, keep, relative)
        else
            os.rm(sub)
        end
    end
end

function outputs(projectdir)
    local parsed = schema.parse(io.readfile(path.join(projectdir, "tdlib", "td_api.tl")))
    local files = {
        ["TGDemoScenario.m"] = scenario_source(scenario_lines(projectdir, parsed.by_name)),
        ["tg_demo_requests.m"] = request_table.source(projectdir),
        ["entitlements.plist"] = entitlements_source(projectdir),
        ["Info.plist"] = info_plist_source(projectdir),
    }
    for name, content in pairs(media.contents(projectdir)) do
        files["media/" .. name] = content
    end
    return files
end

function generate(projectdir, outdir)
    local files = outputs(projectdir)
    os.mkdir(outdir)
    prune(outdir, files, "")
    for relative, content in pairs(files) do
        local file = path.join(outdir, relative)
        os.mkdir(path.directory(file))
        write_if_changed(file, content)
    end
end
