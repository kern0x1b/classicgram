local compose = import("compose", {rootdir = os.scriptdir()})
local faker = import("faker", {rootdir = os.scriptdir()})
local ROOT = path.join(os.scriptdir(), "..", "..")
local TOLERANCE = 5

local failures = {}

local function fail(message)
    failures[#failures + 1] = message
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

local DRAWN_REACTIONS = {["👍"] = true, ["❤️"] = true, ["🔥"] = true, ["👀"] = true}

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

if #failures > 0 then
    for _, message in ipairs(failures) do
        print("demo world check: " .. message)
    end
    os.exit(1)
end

print(string.format("demo world check: %d chats, %d scene messages, mix within %d points of the targets", #manifest.chats, manifest.scene_message_count, TOLERANCE))
