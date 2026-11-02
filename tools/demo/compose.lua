import("core.base.json")

local media = import("media", {rootdir = os.scriptdir()})
local faker = import("faker", {rootdir = os.scriptdir()})

local ME = 1000001
local NOW = 1793400000
local ONE = 1048576
local WORK_FOLDER = 1
local MISSING_ID = 999
local SCENE_MIN = 20
local SCENE_MAX = 50
local REPLY_WINDOW = 10
local REPEAT_WINDOW = 10
local FRESH_DRAWS = 100
local FORWARD_PERCENT = 4
local EDIT_PERCENT = 4
local REACTION_PERCENT = 25

local function integers(value)
    if type(value) == "number" then
        return math.tointeger(value) or value
    end
    if type(value) == "table" then
        for key, item in pairs(value) do
            value[key] = integers(item)
        end
    end
    return value
end

local function data(name)
    return integers(json.decode(io.readfile(path.join(os.scriptdir(), "world", name .. ".json"))))
end

local SHAPES = data("shapes")
local PEOPLE = data("people")
local CONTENT = data("content")
local GENERATED = PEOPLE.generated
local CHATS = PEOPLE.chats
local LINKS, EMOJI, STICKER_EMOJI = CONTENT.links, CONTENT.emoji, CONTENT.sticker_emoji
local POLL_OPTIONS, MIX, SAVED_TOPICS = CONTENT.poll_options, CONTENT.mix, CONTENT.saved_topics

local POOLS = {avatar = {}, photo = {}}
for _, image in ipairs(media.manifest(path.join(os.scriptdir(), "..", ".."))) do
    local pool = POOLS[image.pool]
    pool[#pool + 1] = image
    image.slot = #pool
end

local function deck(images, seed)
    local cards = {}
    local shuffle = faker.new(seed)
    return function()
        if #cards == 0 then
            for index, image in ipairs(images) do
                cards[index] = image
            end
            for index = #cards, 2, -1 do
                local other = shuffle.int(1, index)
                cards[index], cards[other] = cards[other], cards[index]
            end
        end
        return table.remove(cards)
    end
end
local draw_avatar = deck(POOLS.avatar, faker.derive(faker.seed(), 800))

local function status_draw(g)
    local roll = g.int(1, 100)
    if roll <= 30 then
        return {"online", NOW + g.int(300, 3000)}
    elseif roll <= 60 then
        return {"recently"}
    end
    return {"offline", NOW - g.int(3600, 900000)}
end

local function weighted(weights)
    local cards = {}
    for _, entry in ipairs(weights) do
        for _ = 1, entry[2] do
            cards[#cards + 1] = entry[1]
        end
    end
    return cards
end

local function generated_users()
    local g = faker.new(faker.derive(faker.seed(), 700))
    local locales = weighted(GENERATED.locales)
    local bios = deck(faker.list("bios"), faker.derive(faker.seed(), 701))
    local core = PEOPLE.users
    local first_id = core[#core].id
    local users, taken = {}, {}
    for index = 1, GENERATED.count do
        local locale = g.pick(locales)
        local first = g.pick(faker.list("first_" .. locale))
        local last = g.pick(faker.list("last_" .. locale))
        local username = ("demo_" .. first .. "_" .. last):lower()
        if #username > 32 then
            raise("demo composer: username %s is longer than 32 characters", username)
        end
        if taken[username] then
            raise("demo composer: username %s is drawn twice", username)
        end
        taken[username] = true
        users[#users + 1] = {
            id = first_id + index,
            locale = locale,
            first = first,
            last = last,
            username = username,
            contact = g.chance(GENERATED.contact_percent),
            photo = g.chance(GENERATED.photo_percent),
            status = status_draw(g),
            bio = bios(),
        }
    end
    return users
end

local GENERATED_USERS = generated_users()
local USERS = {}
for _, user in ipairs(PEOPLE.users) do
    USERS[#USERS + 1] = user
end
for _, user in ipairs(GENERATED_USERS) do
    USERS[#USERS + 1] = user
end
local GENERATED_IDS = {}
for _, user in ipairs(GENERATED_USERS) do
    GENERATED_IDS[#GENERATED_IDS + 1] = user.id
end

function locales()
    local codes = {}
    for _, entry in ipairs(GENERATED.locales) do
        codes[#codes + 1] = entry[1]
    end
    return codes
end

function locale_counts()
    local counts = {}
    for _, code in ipairs(locales()) do
        counts[code] = 0
    end
    for _, user in ipairs(GENERATED_USERS) do
        counts[user.locale] = counts[user.locale] + 1
    end
    return counts
end

local function with_extra_members(groups, ids)
    local g = faker.new(faker.derive(faker.seed(), 710))
    for _, group in ipairs(groups) do
        local open = {}
        for _, id in ipairs(ids) do
            local listed = false
            for _, member in ipairs(group.members) do
                if member == id then
                    listed = true
                end
            end
            if not listed then
                open[#open + 1] = id
            end
        end
        for _ = 1, group.extra_members do
            group.members[#group.members + 1] = table.remove(open, g.int(1, #open))
        end
        if group.kind == "basic" then
            group.member_count = #group.members
        end
    end
    return groups
end

local GROUPS = with_extra_members(PEOPLE.groups, GENERATED_IDS)

local function obj(kind, fields)
    local value = {}
    for key, item in pairs(SHAPES[kind] or {}) do
        value[key] = item
    end
    for key, item in pairs(fields or {}) do
        value[key] = item
    end
    value["@type"] = kind
    return value
end

local function text(value)
    return obj("formattedText", {text = value, entities = {}})
end

local function file(id, name, remote)
    remote = remote .. "_" .. name:gsub("%.[^.]*$", "")
    return obj("file", {
        id = id,
        ["local"] = obj("localFile", {path = name}),
        remote = obj("remoteFile", {id = remote, unique_id = remote}),
    })
end

local function user_sender(id)
    return obj("messageSenderUser", {user_id = id})
end

function encode(value)
    if type(value) ~= "table" then
        return json.encode(value)
    end
    local parts = {}
    if #value > 0 then
        for index, item in ipairs(value) do
            parts[index] = encode(item)
        end
        return "[" .. table.concat(parts, ",") .. "]"
    end
    local keys = {}
    for key in pairs(value) do
        keys[#keys + 1] = key
    end
    table.sort(keys)
    for index, key in ipairs(keys) do
        parts[index] = json.encode(key) .. ":" .. encode(value[key])
    end
    return "{" .. table.concat(parts, ",") .. "}"
end

local function status_of(user)
    local status = user.status
    if status[1] == "online" then
        return obj("userStatusOnline", {expires = status[2]})
    elseif status[1] == "offline" then
        return obj("userStatusOffline", {was_online = status[2]})
    end
    return obj("userStatusRecently", {by_my_privacy_settings = false})
end

local function phone_of(id)
    if id == ME then
        return "15550100"
    end
    return "155501" .. string.format("%02d", id - 1000000)
end

local function profile_photo_of(user, avatars)
    if not user.photo then
        return nil
    end
    local number = user.id - 1000000
    local avatar = draw_avatar()
    avatars[user.id] = {
        small = file(2000000 + number, avatar.file, "demo_avatar_" .. number .. "_small"),
        big = file(2100000 + number, avatar.file, "demo_avatar_" .. number .. "_big"),
    }
    return obj("profilePhoto", {
        id = tostring(800000 + number),
        small = avatars[user.id].small,
        big = avatars[user.id].big,
        has_animation = false,
        is_personal = false,
    })
end

local function user_line(user, avatars)
    return obj("user", {
        id = user.id,
        first_name = user.first,
        last_name = user.last,
        usernames = obj("usernames", {active_usernames = {user.username}}),
        phone_number = phone_of(user.id),
        status = status_of(user),
        is_contact = user.contact or false,
        is_mutual_contact = user.contact or false,
        profile_photo = profile_photo_of(user, avatars),
    })
end

local function profile_line(user)
    return obj("updateUserFullInfo", {
        user_id = user.id,
        user_full_info = obj("userFullInfo", {
            bio = text(user.bio),
            supports_video_calls = user.id % 2 == 0,
        }),
    })
end

local function group_chat_id(group)
    if group.kind == "basic" then
        return -group.id
    end
    return -1000000000000 - group.id
end

local function resolve(entry)
    if not entry.group then
        return entry
    end
    for _, group in ipairs(GROUPS) do
        if group.id == entry.group then
            entry.id = group_chat_id(group)
            entry.kind = group.kind
            entry.title = group.title
            entry.members = group.members
            entry.group_record = group
            entry.bank = group.kind == "basic" and "group" or group.kind
            return entry
        end
    end
    error("unknown group " .. entry.group)
end

local function chat_type(chat)
    if chat.user then
        return obj("chatTypePrivate", {user_id = chat.user})
    elseif chat.kind == "basic" then
        return obj("chatTypeBasicGroup", {basic_group_id = chat.group_record.id})
    end
    return obj("chatTypeSupergroup", {supergroup_id = chat.group_record.id, is_channel = chat.kind == "channel"})
end

local function permissions(chat)
    local value = obj("chatPermissions")
    if chat.kind == "channel" then
        for key, allowed in pairs(value) do
            if allowed == true then
                value[key] = false
            end
        end
    end
    return value
end

local function positions(chat, index, last_date)
    local order = string.format("%d", chat.pinned and (9000000000000000 + index) or (last_date * 1000 + index))
    local list = {}
    if chat.archived then
        list[#list + 1] = obj("chatPosition", {list = obj("chatListArchive"), order = order, is_pinned = false})
    else
        list[#list + 1] = obj("chatPosition", {list = obj("chatListMain"), order = order, is_pinned = chat.pinned or false})
    end
    if chat.folder then
        list[#list + 1] = obj("chatPosition", {list = obj("chatListFolder", {chat_folder_id = 1}), order = order, is_pinned = false})
    end
    return list
end

local function fill_values(g)
    return {
        day = g.pick(faker.list("days")),
        time = g.pick(faker.list("times")),
        place = g.pick(faker.list("places")),
        item = g.pick(faker.list("items")),
    }
end

local LINK_PAIRS = {}
for _, lead in ipairs(faker.list("leads")) do
    for _, link in ipairs(LINKS) do
        LINK_PAIRS[#LINK_PAIRS + 1] = {lead = lead, link = link}
    end
end

local function link_content(pair)
    local link = pair.link
    return obj("messageText", {
        text = text(pair.lead .. " " .. link.url),
        link_preview = obj("linkPreview", {
            url = link.url,
            display_url = link.display,
            site_name = link.site,
            title = link.title,
            description = text(link.desc),
        }),
    })
end

local function photo_content(image, caption)
    return obj("messagePhoto", {
        photo = obj("photo", {
            has_stickers = false,
            sizes = {obj("photoSize", {type = "x", photo = file(4000000 + image.slot, image.file, "demo_photo_" .. image.slot), width = image.width, height = image.height, progressive_sizes = {}})},
        }),
        caption = caption and text(caption) or nil,
        has_spoiler = false,
        is_secret = false,
        show_caption_above_media = false,
    })
end

local function document_content()
    return obj("messageDocument", {
        document = obj("document", {file_name = "Itinerary.txt", mime_type = "text/plain", document = file(5000001, "itinerary.txt", "demo_itinerary")}),
        caption = text("The plan, as promised."),
    })
end

local function sticker_content(number)
    return obj("messageSticker", {
        is_premium = false,
        sticker = obj("sticker", {
            id = tostring(910000 + number),
            set_id = "900001",
            width = 512,
            height = 512,
            emoji = STICKER_EMOJI[number],
            format = obj("stickerFormatTgs"),
            sticker = file(3000000 + number, "sticker_" .. number .. ".tgs", "demo_sticker_" .. number),
        }),
    })
end

local function poll_content(g, number)
    local votes = {g.int(5, 35), g.int(5, 35), g.int(5, 35)}
    local total = votes[1] + votes[2] + votes[3]
    local options = {}
    for position, label in ipairs(POLL_OPTIONS) do
        options[position] = obj("pollOption", {
            id = tostring(position - 1),
            text = text(label),
            voter_count = votes[position],
            vote_percentage = votes[position] * 100 // total,
        })
    end
    return obj("messagePoll", {
        poll = obj("poll", {
            id = tostring(7000000 + number),
            question = text("Where should we meet on Saturday?"),
            options = options,
            total_voter_count = total,
        }),
        description = text(""),
        can_add_option = false,
    })
end

local function pick_distinct(g, list, count)
    local pool = {table.unpack(list)}
    local chosen = {}
    for _ = 1, math.min(count, #pool) do
        chosen[#chosen + 1] = table.remove(pool, g.int(1, #pool))
    end
    return chosen
end

local function speakers_of(chat, g)
    if chat.kind == "self" then
        return {ME}
    elseif chat.kind == "private" then
        return {ME, chat.user}
    elseif chat.kind == "channel" then
        return {}
    end
    local others = {}
    for _, user in ipairs(chat.members) do
        if user ~= ME then
            others[#others + 1] = user
        end
    end
    local speakers = {ME, ME}
    for _, user in ipairs(pick_distinct(g, others, g.int(1, 4))) do
        speakers[#speakers + 1] = user
    end
    return speakers
end

local function participants_of(speakers)
    local seen, list = {}, {}
    for _, user in ipairs(speakers) do
        if not seen[user] then
            seen[user] = true
            list[#list + 1] = user
        end
    end
    return list
end

local function reactions_of(g, sender, participants)
    local others = {}
    for _, user in ipairs(participants) do
        if user ~= sender then
            others[#others + 1] = user
        end
    end
    local reactors = pick_distinct(g, others, g.int(1, 2))
    local recent, chosen = {}, false
    for position, user in ipairs(reactors) do
        recent[position] = user_sender(user)
        if user == ME then
            chosen = true
        end
    end
    local reactions = {}
    if #reactors > 0 then
        reactions[1] = obj("messageReaction", {
            type = obj("reactionTypeEmoji", {emoji = EMOJI[g.int(1, #EMOJI)]}),
            total_count = #reactors,
            is_chosen = chosen,
            recent_sender_ids = recent,
        })
    end
    return obj("messageReactions", {reactions = reactions})
end

local function interaction(g, chat, sender, participants)
    if chat.kind == "channel" then
        return obj("messageInteractionInfo", {
            view_count = g.int(100, 1000),
            forward_count = g.int(0, 40),
            reactions = obj("messageReactions", {reactions = {}}),
        })
    end
    return obj("messageInteractionInfo", {view_count = 0, forward_count = 0, reactions = reactions_of(g, sender, participants)})
end

local function new_message(chat, number, date)
    return obj("message", {id = number * ONE, chat_id = chat.id, date = date})
end

local function lines_where(topic, wanted)
    local found = {}
    for _, line in ipairs(faker.list(topic)) do
        if (line:find("{", 1, true) ~= nil) == wanted then
            found[#found + 1] = line
        end
    end
    if #found == 0 then
        raise("demo composer: topic %s has no %s line", topic, wanted and "templated" or "plain")
    end
    return found
end

local function read_index_of(messages, unread)
    if unread == 0 then
        return #messages
    end
    local seen = 0
    for number = #messages, 1, -1 do
        if not messages[number].is_outgoing then
            seen = seen + 1
            if seen == unread then
                return number - 1
            end
        end
    end
    return 0
end

local function origin_of(message, chat)
    if message.sender_id["@type"] == "messageSenderUser" then
        return obj("messageOriginUser", {sender_user_id = message.sender_id.user_id})
    end
    return obj("messageOriginChannel", {chat_id = chat.id, message_id = message.id, author_signature = ""})
end

local function word_deck(g, words)
    local cards = {}
    return function()
        if #cards == 0 then
            for index, word in ipairs(words) do
                cards[index] = word
            end
            for index = #cards, 2, -1 do
                local other = g.int(1, index)
                cards[index], cards[other] = cards[other], cards[index]
            end
        end
        return table.remove(cards)
    end
end

local function repeated(texts, number, value)
    if not value then
        return false
    end
    for previous = math.max(1, number - REPEAT_WINDOW), number - 1 do
        if texts[previous] == value then
            return true
        end
    end
    return false
end

local function text_of(content)
    if content["@type"] == "messageText" then
        return content.text.text
    end
    if content["@type"] == "messagePhoto" and content.caption then
        return content.caption.text
    end
    return nil
end

local function build_chat(chat, index, pools)
    local g = faker.new(faker.derive(faker.seed(), index))
    local count = g.int(SCENE_MIN, SCENE_MAX)
    local date = NOW - 1000000 + g.int(0, 299999)
    local speakers = speakers_of(chat, g)
    local participants = participants_of(speakers)
    local is_group = chat.kind == "basic" or chat.kind == "super"
    local pin_at = chat.pin_message and g.int(3, count - 3) or 0
    local poll_at = chat.poll and g.int(5, count - 5) or 0
    local pool = pools[chat.topic] or {}
    local messages, categories, texts, decks = {}, {}, {}, {}
    local category_stream = faker.new(faker.derive(faker.seed(), 500 + index))
    local function draw(key, words)
        if decks[key] == nil then
            decks[key] = word_deck(g, words)
        end
        return decks[key]()
    end
    local function fresh(number, make)
        for _ = 1, FRESH_DRAWS do
            local content, value = make()
            if not repeated(texts, number, value) then
                return content, value
            end
        end
        raise("demo composer: chat %d has no text outside its last %d messages", chat.id, REPEAT_WINDOW)
    end
    local function text_content(number, key, words, values)
        return fresh(number, function()
            local rendered = faker.fill(draw(key, words), values)
            return obj("messageText", {text = text(rendered)}), rendered
        end)
    end
    local function fresh_line(number, key, words)
        local _, line = fresh(number, function()
            local picked = draw(key, words)
            return picked, picked
        end)
        return line
    end
    local function link_message(number)
        return fresh(number, function()
            local pair = draw("links", LINK_PAIRS)
            return link_content(pair), pair.lead .. " " .. pair.link.url
        end)
    end
    local function small_message(number, values)
        if chat.topic ~= "notes" and g.chance(40) then
            return text_content(number, "replies", faker.list("replies"), values)
        end
        return text_content(number, "small:" .. chat.topic, faker.list(chat.topic), values)
    end
    for number = 1, count do
        date = date + g.int(300, 6000)
        local message = new_message(chat, number, date)
        local sender
        if chat.kind == "channel" then
            message.sender_id = obj("messageSenderChat", {chat_id = chat.id})
        else
            sender = g.pick(speakers)
            message.sender_id = user_sender(sender)
            message.is_outgoing = sender == ME
        end
        local values = fill_values(g)
        local roll = category_stream.int(1, 100)
        local category
        local forwarded = nil
        if number == poll_at or (is_group and roll > 100 - MIX.polls) then
            category = "polls"
            message.content = poll_content(g, index * 100 + number)
        elseif chat.kind == "channel" then
            if roll <= 70 then
                category = "small"
                message.content = text_content(number, "small:" .. chat.topic, faker.list(chat.topic), values)
            else
                category = "links"
                message.content = link_message(number)
            end
        elseif roll <= MIX.small then
            category = "small"
            message.content = small_message(number, values)
        elseif roll <= MIX.small + MIX.logistics then
            category = "logistics"
            message.content = text_content(number, "logistics:" .. chat.topic, lines_where(chat.topic, true), values)
        elseif roll <= MIX.small + MIX.logistics + MIX.media then
            category = "media"
            if chat.topic == "trip" and g.chance(30) then
                message.content = document_content()
            elseif g.chance(15) then
                message.content = sticker_content(g.int(1, 3))
            else
                local image = g.pick(POOLS.photo)
                local caption = g.chance(50) and fresh_line(number, "plain:" .. chat.topic, lines_where(chat.topic, false)) or nil
                message.content = photo_content(image, caption)
            end
        else
            category = "links"
            message.content = link_message(number)
        end
        if chat.kind ~= "channel" and #pool > 0 and g.chance(FORWARD_PERCENT) then
            local candidates = {}
            for _, entry in ipairs(pool) do
                if entry.chat ~= chat.id and not repeated(texts, number, entry.text) then
                    candidates[#candidates + 1] = entry
                end
            end
            if #candidates > 0 then
                forwarded = g.pick(candidates)
                category = forwarded.category
                message.content = forwarded.content
                message.forward_info = obj("messageForwardInfo", {origin = forwarded.origin, date = forwarded.date, public_service_announcement_type = ""})
            end
        end
        if chat.kind ~= "channel" and number > 3 and (category == "small" or category == "logistics") and g.chance(15) then
            local low = math.max(1, number - REPLY_WINDOW)
            local target = messages[g.int(low, number - 1)]
            message.reply_to = obj("messageReplyToMessage", {chat_id = chat.id, message_id = target.id, checklist_task_id = 0, origin_send_date = 0, poll_option_id = ""})
        end
        if message.content["@type"] == "messageText" and g.chance(EDIT_PERCENT) then
            message.edit_date = date + 90
        end
        if chat.kind == "channel" or g.chance(REACTION_PERCENT) then
            message.interaction_info = interaction(g, chat, sender, participants)
        end
        message.is_pinned = number == pin_at
        texts[number] = text_of(message.content) or false
        messages[number] = obj("message", message)
        categories[number] = category
    end
    local read_index = read_index_of(messages, chat.unread)
    local read_id = read_index > 0 and messages[read_index].id or 0
    local unread = 0
    local outbox = 0
    local pinned_id = 0
    for number, message in ipairs(messages) do
        if number > read_index and not message.is_outgoing then
            unread = unread + 1
        end
        if message.is_outgoing then
            outbox = message.id
        end
        if message.is_pinned then
            pinned_id = message.id
        end
    end
    local kept = {}
    for number, message in ipairs(messages) do
        kept[#kept + 1] = {
            content = message.content,
            category = categories[number],
            origin = origin_of(message, chat),
            date = message.date,
            chat = chat.id,
            text = texts[number] or nil,
        }
    end
    pools[chat.topic] = pool
    for _, entry in ipairs(kept) do
        pool[#pool + 1] = entry
    end
    return {
        messages = messages,
        categories = categories,
        unread = unread,
        read = read_id,
        outbox = outbox,
        pinned = pinned_id,
        last = messages[count],
        last_date = messages[count].date,
    }
end

local function chat_line(chat, index, built, avatars)
    local record = obj("chat", {
        id = chat.id,
        type = chat_type(chat),
        title = chat.title,
        permissions = permissions(chat),
        positions = positions(chat, index, built.last_date),
        unread_count = built.unread,
        last_read_inbox_message_id = built.read,
        last_read_outbox_message_id = built.outbox,
        is_marked_as_unread = chat.marked or false,
        last_message = built.last,
    })
    if chat.group_record then
        local avatar = draw_avatar()
        record.photo = obj("chatPhotoInfo", {
            small = file(2200000 + index, avatar.file, "demo_group_" .. index .. "_small"),
            big = file(2300000 + index, avatar.file, "demo_group_" .. index .. "_big"),
            has_animation = false,
            is_personal = false,
        })
    elseif chat.user and chat.kind ~= "self" and avatars[chat.user] then
        record.photo = obj("chatPhotoInfo", {
            small = avatars[chat.user].small,
            big = avatars[chat.user].big,
            has_animation = false,
            is_personal = false,
        })
    end
    return record
end

local function group_members(group)
    local members = {}
    for position, user in ipairs(group.members) do
        members[position] = obj("chatMember", {
            member_id = user_sender(user),
            inviter_user_id = 0,
            joined_chat_date = NOW - 900000 + position * 1000,
            status = position == 1 and obj("chatMemberStatusCreator", {is_anonymous = false, is_member = true}) or obj("chatMemberStatusMember", {member_until_date = 0}),
            tag = "",
        })
    end
    return members
end

local function group_updates(chat)
    local group = chat.group_record
    local creator = group.members[1]
    local members = group_members(group)
    local status = creator == ME and obj("chatMemberStatusCreator", {is_anonymous = false, is_member = true}) or obj("chatMemberStatusMember", {member_until_date = 0})
    if group.kind == "basic" then
        return {
            obj("updateBasicGroup", {basic_group = obj("basicGroup", {id = group.id, member_count = group.member_count, status = status})}),
            obj("updateBasicGroupFullInfo", {basic_group_id = group.id, basic_group_full_info = obj("basicGroupFullInfo", {description = group.desc, creator_user_id = creator, members = members})}),
        }
    end
    return {
        obj("updateSupergroup", {supergroup = obj("supergroup", {
            id = group.id,
            usernames = obj("usernames", {active_usernames = {group.username}}),
            date = NOW - 8000000,
            status = status,
            member_count = group.member_count,
            is_channel = group.kind == "channel",
        })}),
        obj("updateSupergroupFullInfo", {supergroup_id = group.id, supergroup_full_info = obj("supergroupFullInfo", {
            description = group.desc,
            member_count = group.member_count,
        })}),
    }
end

local function folder_lines(ids)
    local name = obj("chatFolderName", {text = text("Work"), animate_custom_emoji = false})
    local icon = obj("chatFolderIcon", {name = "Work"})
    return {
        obj("updateChatFolders", {
            chat_folders = {obj("chatFolderInfo", {id = WORK_FOLDER, name = name, icon = icon})},
            main_chat_list_position = 0,
            are_tags_enabled = false,
        }),
        obj("chatFolder", {name = name, icon = icon, included_chat_ids = ids}),
    }
end

local function reactions_line()
    local top = {}
    for index, emoji in ipairs(EMOJI) do
        top[index] = obj("availableReaction", {type = obj("reactionTypeEmoji", {emoji = emoji}), needs_premium = false})
    end
    return obj("availableReactions", {top_reactions = top})
end

local function saved_origin(origin)
    if origin > 0 then
        return obj("messageOriginUser", {sender_user_id = origin})
    end
    return obj("messageOriginChat", {sender_chat_id = origin, author_signature = ""})
end

local function build_saved_topics()
    local g = faker.new(faker.derive(faker.seed(), 900))
    local topics, messages, serial = {}, {}, 0
    for _, entry in ipairs(SAVED_TOPICS) do
        local topic_id = entry.origin or ME
        local last
        for _, item in ipairs(entry.items) do
            serial = serial + 1
            local content
            if item == "photo" then
                content = photo_content(g.pick(POOLS.photo), nil)
            else
                content = obj("messageText", {text = text(item)})
            end
            local message = obj("message", {
                id = serial * 1024,
                chat_id = ME,
                date = NOW - 2000000 + serial * 3600,
                is_outgoing = true,
                sender_id = user_sender(ME),
                content = content,
                topic_id = obj("messageTopicSavedMessages", {saved_messages_topic_id = topic_id}),
            })
            if entry.origin then
                message.forward_info = obj("messageForwardInfo", {origin = saved_origin(entry.origin), date = message.date - 7200, public_service_announcement_type = ""})
            end
            messages[#messages + 1] = message
            last = message
        end
        local kind
        if entry.origin then
            kind = obj("savedMessagesTopicTypeSavedFromChat", {chat_id = entry.origin})
        else
            kind = obj("savedMessagesTopicTypeMyNotes")
        end
        topics[#topics + 1] = obj("savedMessagesTopic", {id = topic_id, type = kind, is_pinned = entry.origin == nil, order = tostring(last.date), last_message = last})
    end
    table.sort(topics, function(a, b)
        return a.last_message.date > b.last_message.date
    end)
    return topics, messages
end

local function identities(users, chats)
    local ids = {}
    for _, user in ipairs(users) do
        ids[#ids + 1] = user.id
    end
    for _, group in ipairs(GROUPS) do
        ids[#ids + 1] = group.id
    end
    for _, chat in ipairs(chats) do
        ids[#ids + 1] = chat.id
    end
    table.sort(ids)
    local unique = {}
    for _, id in ipairs(ids) do
        if unique[#unique] ~= id then
            unique[#unique + 1] = id
        end
    end
    return unique
end

function world()
    local users, profiles, avatars = {}, {}, {}
    for _, user in ipairs(USERS) do
        users[#users + 1] = user_line(user, avatars)
        profiles[#profiles + 1] = profile_line(user)
    end

    local scenario = {users = users, profile = profiles}
    local saved_topics, saved_messages = build_saved_topics()
    local chats, messages, folder_ids, typing, groups = {}, {}, {}, {}, {}
    for _, message in ipairs(saved_messages) do
        messages[#messages + 1] = message
    end
    local pools = {}
    local facts = {chats = {}, categories = {small = 0, logistics = 0, media = 0, links = 0, polls = 0}, messages = 0, unread = 0, pinned = 0, archived = 0, folders = 0, main = 0, members = 0}
    local resolved, topics = {}, {}
    for index, entry in ipairs(CHATS) do
        local chat = resolve(entry)
        resolved[#resolved + 1] = chat
        topics[chat.id] = chat.topic
        local built = build_chat(chat, index, pools)
        chats[#chats + 1] = chat_line(chat, index, built, avatars)
        for _, message in ipairs(built.messages) do
            messages[#messages + 1] = message
        end
        for _, category in ipairs(built.categories) do
            facts.categories[category] = facts.categories[category] + 1
        end
        facts.messages = facts.messages + #built.messages
        facts.unread = facts.unread + built.unread
        facts.chats[#facts.chats + 1] = {
            id = chat.id,
            messages = #built.messages,
            unread = built.unread,
            read_message_id = built.read,
            last_message_id = built.last.id,
            pinned_message_id = built.pinned,
            members = chat.group_record and #chat.group_record.members or 0,
            archived = chat.archived or false,
            folder = chat.folder or false,
            pinned = chat.pinned or false,
        }
        if chat.pinned then
            facts.pinned = facts.pinned + 1
        end
        if chat.archived then
            facts.archived = facts.archived + 1
        else
            facts.main = facts.main + 1
        end
        if chat.folder then
            folder_ids[#folder_ids + 1] = chat.id
            facts.folders = facts.folders + 1
        end
        if chat.typing then
            typing[#typing + 1] = obj("updateChatAction", {chat_id = chat.id, sender_id = user_sender(chat.user), action = obj("chatActionTyping")})
        end
        if chat.group_record then
            for _, update in ipairs(group_updates(chat)) do
                groups[#groups + 1] = update
            end
            scenario["group_" .. math.abs(chat.id)] = group_members(chat.group_record)
            facts.members = facts.members + #chat.group_record.members
        end
    end
    scenario.chats = chats
    scenario.messages = messages
    scenario.saved_topics = saved_topics
    scenario.groups = groups
    scenario.folders = folder_lines(folder_ids)
    scenario.reactions = {reactions_line()}
    scenario.typing = typing

    local contacts = 0
    for _, user in ipairs(USERS) do
        if user.contact then
            contacts = contacts + 1
        end
    end
    facts.chats_total = #CHATS
    local topic_messages = {}
    for _, message in ipairs(saved_messages) do
        local topic = message.topic_id.saved_messages_topic_id
        topic_messages[topic] = (topic_messages[topic] or 0) + 1
    end
    local topic_facts = {}
    for _, topic in ipairs(saved_topics) do
        topic_facts[#topic_facts + 1] = {id = topic.id, messages = topic_messages[topic.id] or 0}
    end
    local function titled(title)
        for _, chat in ipairs(resolved) do
            if chat.title == title then
                return chat
            end
        end
        raise("demo composer: no chat titled %s", title)
    end
    local anna, ben = titled("Anna Kovacs"), titled("Ben Okafor")
    local design, hikers = titled("Design Crit"), titled("Weekend Hikers")
    local anna_first
    for _, message in ipairs(messages) do
        if message.chat_id == anna.id and (anna_first == nil or message.id < anna_first) then
            anna_first = message.id
        end
    end
    for _, id in ipairs(identities(USERS, resolved)) do
        if id == MISSING_ID then
            raise("demo composer: the absent id %d is a world id", MISSING_ID)
        end
    end
    local manifest = {
        seed = faker.seed(),
        anna_id = anna.id,
        ben_id = ben.id,
        design_crit_id = design.id,
        design_crit_supergroup_id = design.group_record.id,
        weekend_hikers_id = hikers.id,
        weekend_hikers_group_id = hikers.group_record.id,
        notes_topic_id = ME,
        anna_first_message_id = anna_first,
        work_folder_id = WORK_FOLDER,
        missing_id = MISSING_ID,
        chat_count = #CHATS,
        main_chat_count = facts.main,
        archived_chat_count = facts.archived,
        folder_chat_count = facts.folders,
        pinned_chat_count = facts.pinned,
        unread_total = facts.unread,
        user_count = #USERS,
        contact_count = contacts,
        group_count = #GROUPS,
        group_member_count = facts.members,
        scene_message_count = facts.messages,
        saved_message_count = #saved_messages,
        saved_topic_count = #saved_topics,
        saved_topics = topic_facts,
        top_reaction_count = #EMOJI,
        small_count = facts.categories.small,
        logistics_count = facts.categories.logistics,
        media_count = facts.categories.media,
        links_count = facts.categories.links,
        polls_count = facts.categories.polls,
        mix_small = MIX.small,
        mix_logistics = MIX.logistics,
        mix_media = MIX.media,
        mix_links = MIX.links,
        mix_polls = MIX.polls,
        scene_min = SCENE_MIN,
        scene_max = SCENE_MAX,
        reply_window = REPLY_WINDOW,
        chats = facts.chats,
        identities = identities(USERS, resolved),
    }
    return {scenario = scenario, manifest = manifest, topics = topics}
end

function repeat_window()
    return REPEAT_WINDOW
end

function reaction_emoji()
    return EMOJI
end

function mix_targets()
    return MIX
end

function message_step()
    return ONE
end
