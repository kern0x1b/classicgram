local json = import("core.base.json")
local media = import("media", {rootdir = os.scriptdir()})
local generate = import("generate", {rootdir = os.scriptdir()})
local ROOT = path.join(os.scriptdir(), "..", "..")
local MEDIA = path.join(ROOT, "demo", "media")
local SCENARIO = path.join(ROOT, "demo", "scenario")
local GENERATED = path.join(ROOT, "build", "generated", "demo")
local SCRATCH = path.join(ROOT, "build", "scratch", "demo-generate-check")
local STALE = {"media/avatar_1000001.png", "media/group_2000001.png", "media/photo_1.png", "retired/old.m", "Info.bak"}
local BUDGET = 1500000
local POOLS = {avatar = true, photo = true}

local failures = {}

local function fail(message)
    failures[#failures + 1] = message
end

local function jpeg_dimensions(bytes)
    if bytes:byte(1) ~= 0xFF or bytes:byte(2) ~= 0xD8 then
        return nil
    end
    local position = 3
    while position + 8 <= #bytes do
        if bytes:byte(position) ~= 0xFF then
            return nil
        end
        local marker = bytes:byte(position + 1)
        local length = bytes:byte(position + 2) * 256 + bytes:byte(position + 3)
        if marker == 0xC0 or marker == 0xC2 then
            local height = bytes:byte(position + 5) * 256 + bytes:byte(position + 6)
            local width = bytes:byte(position + 7) * 256 + bytes:byte(position + 8)
            return width, height
        end
        position = position + 2 + length
    end
    return nil
end

local function occurrences(text, needle)
    local count, start = 0, 1
    while true do
        local found = text:find(needle, start, true)
        if not found then
            return count
        end
        count = count + 1
        start = found + #needle
    end
end

local function sorted_keys(set)
    local keys = {}
    for key in pairs(set) do
        keys[#keys + 1] = key
    end
    table.sort(keys)
    return keys
end

local function tree(dir)
    local found = {}
    if os.isdir(dir) then
        for _, file in ipairs(os.files(path.join(dir, "**"))) do
            found[path.relative(file, dir)] = true
        end
    end
    return found
end

local function compare_tree(where, actual, wanted)
    for _, name in ipairs(sorted_keys(wanted)) do
        if not actual[name] then
            fail(where .. " is missing " .. name)
        end
    end
    for _, name in ipairs(sorted_keys(actual)) do
        if not wanted[name] then
            fail(where .. " has " .. name .. ", which the generator does not produce")
        end
    end
end

local manifest = media.manifest(ROOT)
local listed = {}
local total = 0
local pools = {}
for _, image in ipairs(manifest) do
    listed[image.file] = image
    pools[image.pool] = (pools[image.pool] or 0) + 1
    if not POOLS[image.pool] then
        fail(image.file .. " is in pool '" .. image.pool .. "', which is neither avatar nor photo")
    end
    local file = path.join(MEDIA, image.file)
    if not os.isfile(file) then
        fail("manifest lists " .. image.file .. " but it is not in demo/media")
    else
        local bytes = io.readfile(file, {encoding = "binary"})
        total = total + #bytes
        local width, height = jpeg_dimensions(bytes)
        if not width then
            fail(image.file .. " is not a JPEG with a readable size")
        elseif width ~= image.width or height ~= image.height then
            fail(string.format("%s is %dx%d but the manifest says %dx%d", image.file, width, height, image.width, image.height))
        end
    end
end

for _, file in ipairs(os.files(path.join(MEDIA, "*.jpg"))) do
    if not listed[path.filename(file)] then
        fail(path.filename(file) .. " is in demo/media but not in the manifest")
    end
end

if total > BUDGET then
    fail(string.format("the images total %d bytes, over the %d byte budget", total, BUDGET))
end

local sources = io.readfile(path.join(MEDIA, "SOURCES.md"))
for _, image in ipairs(manifest) do
    local file = path.join(MEDIA, image.file)
    if os.isfile(file) then
        local heading = "### " .. image.file .. " (" .. #io.readfile(file, {encoding = "binary"}) .. " bytes)"
        if not sources:find(heading, 1, true) then
            fail("SOURCES.md has no entry '" .. heading .. "'")
        end
    end
end

local referenced = {}
local generated = {["itinerary.txt"] = true}
for index = 1, 3 do
    generated[string.format("sticker_%d.tgs", index)] = true
end

local slots = {avatar = 0, photo = 0}
for _, file in ipairs(os.files(path.join(SCENARIO, "*.jsonl"))) do
    local text = io.readfile(file)
    for name in text:gmatch('"path":"([^"]+)"') do
        if listed[name] then
            referenced[name] = true
        elseif not generated[name] then
            fail(path.filename(file) .. " refers to " .. name .. ", which is neither in the manifest nor generated")
        end
    end
    for height, middle, width in text:gmatch('"height":(%d+),"photo":(.-)"width":(%d+)') do
        local name = middle:match('"path":"([^"]+)"')
        local image = name and listed[name]
        if image and (image.width ~= tonumber(width) or image.height ~= tonumber(height)) then
            fail(string.format("%s is %sx%s in the scenario but %dx%d in the manifest", name, width, height, image.width, image.height))
        end
    end
    slots.avatar = slots.avatar + occurrences(text, '"@type":"profilePhoto"') + occurrences(text, '"@type":"chatPhotoInfo"')
    slots.photo = slots.photo + occurrences(text, '"@type":"messagePhoto"')
    local function check_pools(node, expected)
        if type(node) ~= "table" then
            return
        end
        local kind = node["@type"]
        if kind == "profilePhoto" or kind == "chatPhotoInfo" then
            expected = "avatar"
        elseif kind == "messagePhoto" then
            expected = "photo"
        end
        if kind == "localFile" and expected then
            local image = listed[node.path]
            if image and image.pool ~= expected then
                fail(path.filename(file) .. " uses " .. node.path .. " as a " .. expected .. ", but it is in the " .. image.pool .. " pool")
            end
        end
        for _, child in pairs(node) do
            check_pools(child, expected)
        end
    end
    for line in text:gmatch("[^\n]+") do
        check_pools(json.decode(line), nil)
    end
end

for _, image in ipairs(manifest) do
    if not referenced[image.file] then
        fail(image.file .. " is in the manifest but no scenario line uses it")
    end
end

local wanted = {}
for name in pairs(generate.outputs(ROOT)) do
    wanted[name] = true
end
os.rm(SCRATCH)
for _, name in ipairs(STALE) do
    local file = path.join(SCRATCH, name)
    os.mkdir(path.directory(file))
    io.writefile(file, "stale")
end
generate.generate(ROOT, SCRATCH)
compare_tree("generator output with stale files planted", tree(SCRATCH), wanted)
os.rm(SCRATCH)
if os.isdir(GENERATED) then
    compare_tree("build/generated/demo", tree(GENERATED), wanted)
end

if #failures > 0 then
    for _, message in ipairs(failures) do
        print("demo media check: " .. message)
    end
    os.exit(1)
end

print(string.format("demo media check: %d images (%d avatar, %d photo), %d bytes (budget %d), every scenario reference and size matches", #manifest, pools.avatar or 0, pools.photo or 0, total, BUDGET))
print(string.format("demo media check: avatar slots %d, avatar pool %d; photo slots %d, photo pool %d", slots.avatar, pools.avatar or 0, slots.photo, pools.photo or 0))
print(string.format("demo generate check: %d output files match the generator; planted stale files were pruned", #sorted_keys(wanted)))
