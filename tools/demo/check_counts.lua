local compose = import("compose", {rootdir = os.scriptdir()})
local ROOT = path.join(os.scriptdir(), "..", "..")
local TESTS = path.join(ROOT, "tests", "demo")

local PROTOCOL = {
    [-1] = "no index",
    [0] = "no id, or the start of a history",
    [1] = "one item, or the first index",
    [2] = "a chat move announces two positions: the one it leaves and the one it arrives at",
    [200] = "HTTP status",
    [400] = "HTTP status",
    [403] = "HTTP status",
    [404] = "HTTP status",
    [500] = "HTTP status",
    [501] = "HTTP status",
}

local PROTOCOL_KEYS = {option_ids = "the index of a poll option"}

local function code_only(line)
    local out = {}
    local in_string = false
    local escaped = false
    for index = 1, #line do
        local c = line:sub(index, index)
        if in_string then
            if escaped then
                escaped = false
            elseif c == "\\" then
                escaped = true
            elseif c == '"' then
                in_string = false
                out[#out + 1] = '"'
            end
        elseif c == '"' then
            in_string = true
            out[#out + 1] = '"'
        else
            out[#out + 1] = c
        end
    end
    return table.concat(out)
end

local function integers(line)
    local found = {}
    local start = 1
    while true do
        local first, last = line:find("%d+", start)
        if not first then
            break
        end
        local token = line:sub(first, last)
        local before = line:sub(first - 1, first - 1)
        local after = line:sub(last + 1, last + 1)
        local negative = before == "-" and not line:sub(first - 2, first - 2):match("[%w%)%]_]")
        local start_of_token = negative and first - 1 or first
        local left = line:sub(start_of_token - 1, start_of_token - 1)
        if not left:match("[%w_%.]") and not after:match("[%w%.]") then
            found[#found + 1] = tonumber((negative and "-" or "") .. token)
        end
        start = last + 1
    end
    return found
end

local function literal_failures(name, text, identities)
    local found = {}
    local number = 0
    for line in (text .. "\n"):gmatch("(.-)\n") do
        number = number + 1
        for _, value in ipairs(integers(code_only(line))) do
            if not PROTOCOL[value] and not identities[value] then
                found[#found + 1] = string.format("%s:%d hard-codes %d; read it from the MANIFEST (TGDemoManifest...)", name, number, value)
            end
        end
    end
    return found
end

local function json_failures(name, text)
    local found = {}
    local number = 0
    for line in (text .. "\n"):gmatch("(.-)\n") do
        number = number + 1
        local ids = {}
        for key, value in line:gmatch('\\"([%w_]+_ids?)\\":%[?(%-?%d+)') do
            ids[#ids + 1] = {key = key, value = value}
        end
        for key, value in line:gmatch('\\"([%w_]+_id)\\":\\"(%-?%d+)\\"') do
            ids[#ids + 1] = {key = key, value = value}
        end
        for _, entry in ipairs(ids) do
            if entry.value ~= "0" and not PROTOCOL_KEYS[entry.key] then
                found[#found + 1] = string.format("%s:%d writes the literal %s into the request key %s; name it in the MANIFEST and write {name} in the request", name, number, entry.value, entry.key)
            end
        end
    end
    return found
end

local identities = {}
for _, id in ipairs(compose.world().manifest.identities) do
    identities[id] = true
end

local failures = {}
for _, file in ipairs(os.files(path.join(TESTS, "*.m"))) do
    local text = io.readfile(file)
    for _, message in ipairs(literal_failures(path.filename(file), text, identities)) do
        failures[#failures + 1] = message
    end
    for _, message in ipairs(json_failures(path.filename(file), text)) do
        failures[#failures + 1] = message
    end
end

local planted = literal_failures("planted.m", 'TGTestExpectEqualInteger(&outcome, count, 13, "x");\nTGTestExpectEqualInteger(&outcome, id, 1000002, "x");\nTGTestExpectTrue(&outcome, elapsed >= 0.04, "x");\n', identities)
if #planted ~= 1 then
    failures[#failures + 1] = string.format("the lint self-test found %d of 1 planted count", #planted)
end

local planted_json = json_failures("planted.m", [[TGDemoSend(client, @"{\"chat_id\":1000002,\"from_message_id\":0,\"option_ids\":[1]}");]] .. "\n" .. [[TGDemoSend(client, @"{\"user_id\":{anna_id}}");]] .. "\n")
if #planted_json ~= 1 then
    failures[#failures + 1] = string.format("the JSON self-test found %d of 1 planted world id", #planted_json)
end

if #failures > 0 then
    for _, message in ipairs(failures) do
        print("demo counts check: " .. message)
    end
    os.exit(1)
end

print("demo counts check: scenario tests take every count and world id from the MANIFEST")
