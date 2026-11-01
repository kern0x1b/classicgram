local compose = import("compose", {rootdir = os.scriptdir()})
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

local planted = mix_failures({small = 90, logistics = 2, media = 2, links = 2, polls = 4}, compose.mix_targets(), TOLERANCE)
if #planted ~= 4 then
    fail(string.format("the mix self-test found %d of 4 planted shares", #planted))
end

if #failures > 0 then
    for _, message in ipairs(failures) do
        print("demo world check: " .. message)
    end
    os.exit(1)
end

print(string.format("demo world check: %d chats, %d scene messages, mix within %d points of the targets", #manifest.chats, manifest.scene_message_count, TOLERANCE))
