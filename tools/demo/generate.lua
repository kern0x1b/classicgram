import("core.base.json")
import("schema", {rootdir = path.join(os.scriptdir(), "..", "tdlib")})
import("media", {rootdir = os.scriptdir()})
import("typed", {rootdir = os.scriptdir()})
import("answers", {rootdir = path.join(os.scriptdir(), "..", "tdlib", "fake")})
import("compose", {rootdir = os.scriptdir()})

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

local function is_object_type(token)
    return not token:find("^vector<") and not PRIMITIVES[token]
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
        if node[field.name] ~= nil then
            parts[#parts + 1] = json_string(field.name) .. ":" .. write_typed(node[field.name], field.type, field_where, ctors)
        elseif not is_object_type(field.type) then
            fail(field_where, "is missing; a primitive or vector field needs an explicit value")
        end
    end
    return "{" .. table.concat(parts, ",") .. "}"
end

local function file_ids(node, out)
    if type(node) ~= "table" then
        return out
    end
    if node["@type"] == "file" then
        out[#out + 1] = node.id
    end
    for _, child in pairs(node) do
        file_ids(child, out)
    end
    return out
end

local function scenario_lines(projectdir, ctors)
    local lines_by_name = {}
    local facts = {sessions = 0, session_ids = {}, sticker_file_ids = {}}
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
            if name == "account" and node["@type"] == "session" then
                facts.sessions = facts.sessions + 1
                facts.session_ids[#facts.session_ids + 1] = tonumber(node.id)
            elseif name == "account" and node["@type"] == "accountTtl" then
                facts.account_ttl_days = node.days
            end
            if name == "stickers" then
                file_ids(node, facts.sticker_file_ids)
            end
        end
        lines_by_name[name] = lines
    end
    if not facts.account_ttl_days then
        fail("account.jsonl", "has no accountTtl object")
    end
    if #facts.session_ids < 2 then
        fail("account.jsonl", "has fewer than two sessions")
    end
    table.sort(facts.sticker_file_ids)
    if #facts.sticker_file_ids < 2 then
        fail("stickers.jsonl", "has fewer than two files")
    end
    facts.second_session_id = facts.session_ids[2]
    facts.sticker_file_id = facts.sticker_file_ids[1]
    facts.sticker_download_file_id = facts.sticker_file_ids[2]
    return lines_by_name, facts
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

local function camel(key)
    local joined = key:gsub("(%a)(%w*)", function(first, rest)
        return first:upper() .. rest
    end)
    return (joined:gsub("_", ""))
end

local function manifest_source(manifest)
    local scalars = {}
    for key, value in pairs(manifest) do
        if type(value) == "number" then
            scalars[#scalars + 1] = key
        end
    end
    table.sort(scalars)
    local header = {
        "#ifndef TG_DEMO_MANIFEST_H",
        "#define TG_DEMO_MANIFEST_H",
        "",
        "#include <stdbool.h>",
        "",
        "typedef struct {",
        "    long long chat_id;",
        "    long long messages;",
        "    long long unread;",
        "    long long read_message_id;",
        "    long long last_message_id;",
        "    long long pinned_message_id;",
        "    long long members;",
        "    bool archived;",
        "    bool folder;",
        "    bool pinned;",
        "} TGDemoManifestChat;",
        "",
        "typedef struct {",
        "    long long topic_id;",
        "    long long messages;",
        "} TGDemoManifestSavedTopic;",
        "",
    }
    local source = {'#include "MANIFEST.h"', ""}
    for _, key in ipairs(scalars) do
        local name = "TGDemoManifest" .. camel(key)
        header[#header + 1] = string.format("extern const long long %s;", name)
        source[#source + 1] = string.format("const long long %s = %d;", name, manifest[key])
    end
    header[#header + 1] = "extern const TGDemoManifestChat TGDemoManifestChats[];"
    source[#source + 1] = "const TGDemoManifestChat TGDemoManifestChats[] = {"
    for _, chat in ipairs(manifest.chats) do
        source[#source + 1] = string.format("    {%d, %d, %d, %d, %d, %d, %d, %s, %s, %s},", chat.id, chat.messages, chat.unread, chat.read_message_id, chat.last_message_id, chat.pinned_message_id, chat.members, tostring(chat.archived), tostring(chat.folder), tostring(chat.pinned))
    end
    source[#source + 1] = "};"
    header[#header + 1] = "extern const TGDemoManifestSavedTopic TGDemoManifestSavedTopics[];"
    source[#source + 1] = "const TGDemoManifestSavedTopic TGDemoManifestSavedTopics[] = {"
    for _, topic in ipairs(manifest.saved_topics) do
        source[#source + 1] = string.format("    {%d, %d},", topic.id, topic.messages)
    end
    source[#source + 1] = "};"
    header[#header + 1] = "extern const long long TGDemoManifestIdentities[];"
    source[#source + 1] = "const long long TGDemoManifestIdentities[] = {"
    for _, id in ipairs(manifest.identities) do
        source[#source + 1] = string.format("    %d,", id)
    end
    source[#source + 1] = "};"
    header[#header + 1] = "#endif"
    return table.concat(header, "\n") .. "\n", table.concat(source, "\n") .. "\n"
end

function outputs(projectdir)
    local parsed = schema.parse(io.readfile(path.join(projectdir, "tdlib", "td_api.tl")))
    local lines_by_name, facts = scenario_lines(projectdir, parsed.by_name)
    local manifest = compose.world().manifest
    manifest.identity_count = #manifest.identities
    manifest.session_count = facts.sessions
    manifest.account_ttl_days = facts.account_ttl_days
    manifest.second_session_id = facts.second_session_id
    manifest.sticker_file_id = facts.sticker_file_id
    manifest.sticker_download_file_id = facts.sticker_download_file_id
    local total = 0
    for name, lines in pairs(lines_by_name) do
        manifest["scenario_" .. name .. "_lines"] = #lines
        total = total + #lines
    end
    manifest.scenario_total_lines = total
    local manifest_header, manifest_implementation = manifest_source(manifest)
    local files = {
        ["TGDemoScenario.m"] = scenario_source(lines_by_name),
        ["entitlements.plist"] = entitlements_source(projectdir),
        ["Info.plist"] = info_plist_source(projectdir),
        ["MANIFEST.h"] = manifest_header,
        ["MANIFEST.m"] = manifest_implementation,
    }
    for name, content in pairs(media.contents(projectdir)) do
        files["media/" .. name] = content
    end
    local typed_files = typed.outputs(projectdir)
    for name, content in pairs(typed_files) do
        files[name] = content
    end
    for name, content in pairs(answers.outputs(projectdir)) do
        files[name] = content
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
