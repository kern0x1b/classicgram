local json = import("core.base.json")
local media = import("media", {rootdir = os.scriptdir()})
local generate = import("generate", {rootdir = os.scriptdir()})
local compose = import("compose", {rootdir = os.scriptdir()})
local faker = import("faker", {rootdir = os.scriptdir()})
local ROOT = path.join(os.scriptdir(), "..", "..")
local MEDIA = path.join(ROOT, "demo", "media")
local SCENARIO = path.join(ROOT, "demo", "scenario")
local GENERATED = path.join(ROOT, "build", "generated", "demo")
local SCRATCH = path.join(ROOT, "build", "scratch", "demo-generate-check")
local STALE = {"media/avatar_1000001.png", "media/group_2000001.png", "media/photo_1.png", "retired/old.m", "Info.bak"}
local BUDGET = 1500000
local POOLS = {avatar = true, photo = true}
local TOLERANCE = 5
local TYPED_PATTERN = '@"@type"%s*:'
local DRAWN_REACTIONS = {["👍"] = true, ["❤️"] = true, ["🔥"] = true, ["👀"] = true}

local function sorted_keys(set)
    local keys = {}
    for key in pairs(set) do
        keys[#keys + 1] = key
    end
    table.sort(keys)
    return keys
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

local function tree(dir)
    local found = {}
    if os.isdir(dir) then
        for _, file in ipairs(os.files(path.join(dir, "**"))) do
            found[path.relative(file, dir)] = true
        end
    end
    return found
end

local function compare_tree(fail, where, actual, wanted)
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

local function media_check()
    local failures = {}
    local function fail(message)
        failures[#failures + 1] = message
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
    compare_tree(fail, "generator output with stale files planted", tree(SCRATCH), wanted)
    os.rm(SCRATCH)
    if os.isdir(GENERATED) then
        compare_tree(fail, "build/generated/demo", tree(GENERATED), wanted)
    end
    return failures, {
        string.format("demo media check: %d images (%d avatar, %d photo), %d bytes (budget %d), every scenario reference and size matches", #manifest, pools.avatar or 0, pools.photo or 0, total, BUDGET),
        string.format("demo media check: avatar slots %d, avatar pool %d; photo slots %d, photo pool %d", slots.avatar, pools.avatar or 0, slots.photo, pools.photo or 0),
        string.format("demo generate check: %d output files match the generator; planted stale files were pruned", #sorted_keys(wanted)),
    }
end

local function mix_failures(counts, targets, tolerance)
    local total = 0
    for _, count in pairs(counts) do
        total = total + count
    end
    local found = {}
    for category, target in pairs(targets) do
        local share = counts[category] * 100 / total
        if math.abs(share - target) > tolerance then
            found[#found + 1] = string.format("%s is %.1f percent of the scenes, the target is %d (tolerance %d)", category, share, target, tolerance)
        end
    end
    table.sort(found)
    return found
end

local function scene_failures(messages, manifest)
    local found = {}
    local by_chat = {}
    for _, message in ipairs(messages) do
        if message.id % compose.message_step() == 0 then
            by_chat[message.chat_id] = by_chat[message.chat_id] or {}
            table.insert(by_chat[message.chat_id], message)
        end
    end
    for _, chat in ipairs(manifest.chats) do
        local list = by_chat[chat.id] or {}
        if #list < manifest.scene_min or #list > manifest.scene_max then
            found[#found + 1] = string.format("chat %d has %d messages, a scene has %d to %d", chat.id, #list, manifest.scene_min, manifest.scene_max)
        end
        local unread = 0
        local index_of = {}
        for index, message in ipairs(list) do
            index_of[message.id] = index
            if message.id > chat.read_message_id and not message.is_outgoing then
                unread = unread + 1
            end
            if index > 1 and message.date <= list[index - 1].date then
                found[#found + 1] = string.format("chat %d: message %d is not after the one before it", chat.id, message.id)
            end
            if message.reply_to then
                local target = index_of[message.reply_to.message_id]
                if not target or target >= index or index - target > manifest.reply_window then
                    found[#found + 1] = string.format("chat %d: message %d replies outside the last %d messages", chat.id, message.id, manifest.reply_window)
                end
            end
        end
        if unread ~= chat.unread then
            found[#found + 1] = string.format("chat %d: %d incoming messages after the read mark, the chat says %d", chat.id, unread, chat.unread)
        end
    end
    return found
end

local function pattern_of(template)
    local escaped = template:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")
    return "^" .. (escaped:gsub("{%w+}", ".-")) .. "$"
end

local function fits(text, lines)
    for _, line in ipairs(lines) do
        if text:match(pattern_of(line)) ~= nil then
            return true
        end
    end
    return false
end

local function topic_failure(topic, text)
    if fits(text, faker.list(topic)) or fits(text, faker.list("replies")) then
        return nil
    end
    if text:find("://", 1, true) then
        for _, lead in ipairs(faker.list("leads")) do
            if text:sub(1, #lead + 1) == lead .. " " then
                return nil
            end
        end
    end
    return string.format("%q is not a line of the topic %s", text, topic)
end

local function message_text(message)
    local content = message.content
    if content["@type"] == "messageText" then
        return content.text.text
    end
    if content["@type"] == "messagePhoto" and content.caption then
        return content.caption.text
    end
    return nil
end

local function repeat_failures(messages, window)
    local found = {}
    local by_chat = {}
    local chats = {}
    for _, message in ipairs(messages) do
        if message.id % compose.message_step() == 0 then
            if not by_chat[message.chat_id] then
                by_chat[message.chat_id] = {}
                chats[#chats + 1] = message.chat_id
            end
            table.insert(by_chat[message.chat_id], {id = message.id, text = message_text(message)})
        end
    end
    table.sort(chats)
    for _, chat_id in ipairs(chats) do
        local list = by_chat[chat_id]
        for index, entry in ipairs(list) do
            if entry.text then
                for earlier = math.max(1, index - window + 1), index - 1 do
                    if list[earlier].text == entry.text then
                        found[#found + 1] = string.format("chat %d: message %d repeats the text of message %d within %d messages", chat_id, entry.id, list[earlier].id, window)
                    end
                end
            end
        end
    end
    return found
end

local function text_failures(messages, topics)
    local found = {}
    for _, message in ipairs(messages) do
        if message.id % compose.message_step() == 0 then
            local text = message_text(message)
            if text then
                local topic = topics[message.chat_id]
                local reason
                if topic == nil then
                    reason = "the chat has no topic"
                else
                    reason = topic_failure(topic, text)
                end
                if reason then
                    found[#found + 1] = string.format("chat %d message %d: %s", message.chat_id, message.id, reason)
                end
            end
        end
    end
    return found
end

local function reaction_types(node, found)
    if type(node) ~= "table" then
        return found
    end
    if node["@type"] == "reactionTypeEmoji" then
        found[#found + 1] = node.emoji
    end
    for _, child in pairs(node) do
        reaction_types(child, found)
    end
    return found
end

local function reaction_failures(emojis)
    local found = {}
    for _, emoji in ipairs(emojis) do
        if not DRAWN_REACTIONS[emoji] then
            found[#found + 1] = string.format("reaction %s is not in the set the chip draws", emoji)
        end
    end
    return found
end

local HELPER_LISTS = {days = true, times = true, places = true, items = true, leads = true}
local MIN_TOPIC_LINES = 30

local function name_source_failures()
    local found = {}
    local names = path.join(ROOT, "tools", "demo", "names")
    local sources = io.readfile(path.join(names, "SOURCES.md"))
    local listed = {}
    for _, file in ipairs(os.files(path.join(names, "*.txt"))) do
        local name = path.filename(file)
        listed[name] = true
        if not sources:find("## " .. name, 1, true) then
            found[#found + 1] = name .. " has no entry in tools/demo/names/SOURCES.md"
        end
    end
    for heading in sources:gmatch("## ([%w_]+%.txt)") do
        if not listed[heading] then
            found[#found + 1] = "tools/demo/names/SOURCES.md describes " .. heading .. ", which is not in tools/demo/names"
        end
    end
    return found
end

local function word_size_failures()
    local found = {}
    for _, file in ipairs(os.files(path.join(ROOT, "tools", "demo", "words", "*.txt"))) do
        local name = path.basename(file)
        if not HELPER_LISTS[name] then
            local count = 0
            for _ in io.readfile(file):gmatch("[^\n]+") do
                count = count + 1
            end
            if count < MIN_TOPIC_LINES then
                found[#found + 1] = string.format("%s has %d lines, under the %d a topic needs", name, count, MIN_TOPIC_LINES)
            end
        end
    end
    return found
end

local function locale_pool_failures()
    local found = {}
    local names = path.join(ROOT, "tools", "demo", "names")
    for _, locale in ipairs(compose.locales()) do
        for _, pool in ipairs({"first_" .. locale, "last_" .. locale}) do
            if not os.isfile(path.join(names, pool .. ".txt")) then
                found[#found + 1] = string.format("locale %s is in people.json but tools/demo/names/%s.txt does not exist", locale, pool)
            end
        end
    end
    return found
end

local function world_check()
    local failures = {}
    local function fail(message)
        failures[#failures + 1] = message
    end
    local world = compose.world()
    local manifest = world.manifest
    for name, objects in pairs(world.scenario) do
        local lines = {}
        for index, object in ipairs(objects) do
            lines[index] = compose.encode(object)
        end
        local file = path.join(ROOT, "demo", "scenario", name .. ".jsonl")
        if not os.isfile(file) or io.readfile(file) ~= table.concat(lines, "\n") .. "\n" then
            fail(name .. ".jsonl is not the composer's output; run xmake lua tools/demo/write_world.lua")
        end
    end
    local counts = {
        small = manifest.small_count,
        logistics = manifest.logistics_count,
        media = manifest.media_count,
        links = manifest.links_count,
        polls = manifest.polls_count,
    }
    for _, message in ipairs(mix_failures(counts, compose.mix_targets(), TOLERANCE)) do
        fail(message)
    end
    for _, message in ipairs(scene_failures(world.scenario.messages, manifest)) do
        fail(message)
    end
    for _, message in ipairs(text_failures(world.scenario.messages, world.topics)) do
        fail(message)
    end
    for _, message in ipairs(repeat_failures(world.scenario.messages, compose.repeat_window())) do
        fail(message)
    end
    for _, message in ipairs(reaction_failures(compose.reaction_emoji())) do
        fail("the composer's list: " .. message)
    end
    for _, message in ipairs(reaction_failures(reaction_types(world.scenario, {}))) do
        fail("the scenario: " .. message)
    end
    local planted = mix_failures({small = 90, logistics = 2, media = 2, links = 2, polls = 4}, compose.mix_targets(), TOLERANCE)
    if #planted ~= 4 then
        fail(string.format("the mix self-test found %d of 4 planted shares", #planted))
    end
    if topic_failure("photos", "Good game! Same time next week?") == nil then
        fail("the topic self-test accepted a board-game line in the photos topic")
    end
    local planted_repeats = {}
    for step, line in ipairs({"Sounds good.", "Yes please.", "Sounds good."}) do
        planted_repeats[#planted_repeats + 1] = {id = step * compose.message_step(), chat_id = 1, content = {["@type"] = "messageText", text = {text = line}}}
    end
    if #repeat_failures(planted_repeats, compose.repeat_window()) ~= 1 then
        fail("the repeat self-test did not find the planted repeat within the window")
    end
    if #reaction_failures({"👍", "😂"}) ~= 1 then
        fail("the reaction self-test did not find the planted 😂 outside the drawn set")
    end
    for _, message in ipairs(name_source_failures()) do
        fail(message)
    end
    for _, message in ipairs(word_size_failures()) do
        fail(message)
    end
    for _, message in ipairs(locale_pool_failures()) do
        fail(message)
    end
    local by_locale = compose.locale_counts()
    local parts = {}
    for _, code in ipairs(compose.locales()) do
        parts[#parts + 1] = string.format("%s %d", code, by_locale[code])
    end
    return failures, {
        string.format("demo world check: %d chats, %d scene messages, mix within %d points of the targets", #manifest.chats, manifest.scene_message_count, TOLERANCE),
        "demo world check: generated people by locale: " .. table.concat(parts, ", "),
    }
end

local function literal_sites(name, text)
    local found = {}
    local number = 0
    for line in (text .. "\n"):gmatch("(.-)\n") do
        number = number + 1
        if line:find(TYPED_PATTERN) then
            found[#found + 1] = string.format("%s:%d builds a TDLib object literal; use its TGDemoTD_ builder", name, number)
        end
    end
    return found
end

local function typed_check()
    local failures = {}
    local files = {}
    for _, pattern in ipairs({"*.m", "*.h"}) do
        for _, file in ipairs(os.files(path.join(ROOT, "demo", "mock", pattern))) do
            files[#files + 1] = file
        end
    end
    table.sort(files)
    for _, file in ipairs(files) do
        for _, message in ipairs(literal_sites(path.filename(file), io.readfile(file))) do
            failures[#failures + 1] = message
        end
    end
    local planted = literal_sites("planted.m", 'return @{@"@type": @"ok"};\nNSString *kind = type[@"@type"];\n')
    if #planted ~= 1 then
        failures[#failures + 1] = string.format("the lint self-test found %d of 1 planted literal", #planted)
    end
    return failures, {
        string.format("demo typed check: %d mock sources build every TDLib object through a builder", #files),
    }
end

local CHECKS = {media = media_check, world = world_check, typed = typed_check}

function main(name)
    local check = CHECKS[name]
    if not check then
        io.stderr:write("demo check: no check named " .. tostring(name) .. "; checks: " .. table.concat(sorted_keys(CHECKS), " ") .. "\n")
        os.exit(2)
    end
    local failures, lines = check()
    if #failures > 0 then
        for _, message in ipairs(failures) do
            print("demo " .. name .. " check: " .. message)
        end
        os.exit(1)
    end
    for _, line in ipairs(lines) do
        print(line)
    end
end
