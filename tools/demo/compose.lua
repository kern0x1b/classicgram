import("core.base.json")

local media = import("media", {rootdir = os.scriptdir()})
local faker = import("faker", {rootdir = os.scriptdir()})

local ME = 1000001
local NOW = 1793400000
local ONLINE = NOW + 31536000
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
local MIX = {small = 60, logistics = 15, media = 10, links = 10, polls = 5}

local USERS = {
    {id = 1000001, first = "Morgan", last = "Vale", username = "demo_me", status = {"online", ONLINE}, bio = "Coffee first, then everything else."},
    {id = 1000002, first = "Anna", last = "Kovacs", username = "demo_anna", contact = true, status = {"recently"}, bio = "Photographer. Runs on tea."},
    {id = 1000003, first = "Ben", last = "Okafor", username = "demo_ben", contact = true, status = {"offline", 1793300000}, bio = "Board games on Thursdays."},
    {id = 1000004, first = "Chloe", last = "Park", username = "demo_chloe", contact = true, status = {"online", ONLINE}, bio = "Curator. Tram depot is my second home."},
    {id = 1000005, first = "Dmitri", last = "Sorokin", username = "demo_dmitri", contact = true, status = {"offline", 1793250000}, bio = "Accounting, mostly."},
    {id = 1000006, first = "Elena", last = "Ruiz", username = "demo_elena", contact = true, status = {"recently"}, bio = "Baker of birthday cakes."},
    {id = 1000007, first = "Farid", last = "Haddad", username = "demo_farid", contact = true, status = {"offline", 1793100000}, bio = "Archive keeper."},
    {id = 1000008, first = "Hana", last = "Sato", username = "demo_hana", status = {"offline", 1793200000}, bio = "Trail runner. Map nerd."},
    {id = 1000009, first = "Ivan", last = "Petrov", username = "demo_ivan", status = {"online", ONLINE}, bio = "Drums in the evenings."},
    {id = 1000010, first = "Julia", last = "Brandt", username = "demo_julia", status = {"recently"}, bio = "Designer. Typography people, say hi."},
    {id = 1000011, first = "Kwame", last = "Mensah", username = "demo_kwame", status = {"offline", 1793150000}, bio = "Ferry commuter."},
    {id = 1000012, first = "Lena", last = "Forsberg", username = "demo_lena", status = {"offline", 1793280000}, bio = "Weekend gardener."},
}

local GROUPS = {
    {id = 2000001, kind = "basic", title = "Weekend Hikers", members = {ME, 1000002, 1000003, 1000004, 1000005, 1000006}, desc = "Saturday hikes and the picnic list.", member_count = 6},
    {id = 2000002, kind = "basic", title = "Flat 4B", members = {1000003, ME, 1000007, 1000008}, desc = "Bills, bins and the good scissors.", member_count = 4},
    {id = 2000003, kind = "basic", title = "Board Games Thursday", members = {ME, 1000004, 1000005, 1000009, 1000010}, desc = "Thursdays at 19:00. Bring snacks.", member_count = 5},
    {id = 2000004, kind = "basic", title = "Old Carpool", members = {1000006, ME, 1000011}, desc = "Thanks for the rides, all.", member_count = 3},
    {id = 1700001, kind = "super", title = "Design Crit", members = {1000002, ME, 1000005, 1000010, 1000012, 1000009}, desc = "Weekly critique. Post work in progress, not finished pieces.", username = "demo_design_crit", member_count = 40},
    {id = 1700002, kind = "super", title = "Photo Walks Club", members = {1000003, ME, 1000006, 1000011}, desc = "Sunday walks, one theme each month.", username = "demo_photowalks", member_count = 58},
    {id = 1700003, kind = "channel", title = "Morning Brief", members = {ME}, desc = "Five short items before nine. Weekdays only.", username = "demo_morning_brief", member_count = 1200},
}

local CHATS = {
    {id = ME, kind = "self", user = ME, title = "Saved Messages", topic = "notes", unread = 0},
    {id = 1000002, kind = "private", user = 1000002, title = "Anna Kovacs", topic = "photos", unread = 2, pinned = true, pin_message = true, typing = true},
    {id = 1000003, kind = "private", user = 1000003, title = "Ben Okafor", topic = "plans", unread = 0},
    {id = 1000004, kind = "private", user = 1000004, title = "Chloe Park", topic = "shopping", unread = 4, marked = true},
    {id = 1000005, kind = "private", user = 1000005, title = "Dmitri Sorokin", topic = "household", unread = 0, folder = true},
    {id = 1000006, kind = "private", user = 1000006, title = "Elena Ruiz", topic = "small_talk", unread = 1, folder = true},
    {id = 1000007, kind = "private", user = 1000007, title = "Farid Haddad", topic = "plans", unread = 0},
    {group = 2000001, topic = "trip", unread = 12, pin_message = true},
    {group = 2000002, topic = "household", unread = 0},
    {group = 2000003, topic = "games", unread = 3, poll = true},
    {group = 2000004, topic = "rides", unread = 0, archived = true},
    {group = 1700001, topic = "design", unread = 5, pinned = true, folder = true, pin_message = true, poll = true},
    {group = 1700002, topic = "photos", unread = 7},
    {group = 1700003, topic = "brief", unread = 0, folder = true},
}

local LINKS = {
    {url = "https://example.com/cafe-guide", display = "example.com/cafe-guide", site = "Example Guides", title = "Cafe guide for the old town", desc = "Ten places for coffee, with opening hours and which ones take cards."},
    {url = "https://example.com/river-route", display = "example.com/river-route", site = "Example Maps", title = "The river bike route", desc = "Forty kilometres along the river, mostly flat, two ferry crossings."},
    {url = "https://example.org/recipes/lentil-soup", display = "example.org/recipes/lentil-soup", site = "Example Kitchen", title = "Lentil soup, the easy way", desc = "Twenty minutes in one pot. Put the bread in the oven while it simmers."},
    {url = "https://example.org/trip-budget", display = "example.org/trip-budget", site = "Example Docs", title = "Trip budget template", desc = "A layout for splitting costs between friends."},
}
local EMOJI = {"👍", "❤️", "🔥", "👀"}
local STICKER_EMOJI = {"😀", "🙂", "😎"}
local POLL_OPTIONS = {"Riverside", "City library", "Hill trail"}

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

local function obj(kind, fields)
    fields = fields or {}
    fields["@type"] = kind
    return fields
end

local function text(value)
    return obj("formattedText", {text = value, entities = {}})
end

local function file(id, name, remote)
    remote = remote .. "_" .. name:gsub("%.[^.]*$", "")
    return obj("file", {
        id = id,
        size = 0,
        expected_size = 0,
        ["local"] = obj("localFile", {path = name, can_be_downloaded = true, can_be_deleted = false, is_downloading_active = false, is_downloading_completed = true, download_offset = 0, downloaded_prefix_size = 0, downloaded_size = 0}),
        remote = obj("remoteFile", {id = remote, unique_id = remote, is_uploading_completed = true, is_uploading_active = false, uploaded_size = 0}),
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

local function user_line(user, avatars)
    local number = user.id - 1000000
    local avatar = draw_avatar()
    avatars[user.id] = {
        small = file(2000000 + number, avatar.file, "demo_avatar_" .. number .. "_small"),
        big = file(2100000 + number, avatar.file, "demo_avatar_" .. number .. "_big"),
    }
    return obj("user", {
        id = user.id,
        first_name = user.first,
        last_name = user.last,
        usernames = obj("usernames", {active_usernames = {user.username}, collectible_usernames = {}, disabled_usernames = {}, editable_username = ""}),
        phone_number = phone_of(user.id),
        status = status_of(user),
        type = obj("userTypeRegular"),
        is_contact = user.contact or false,
        is_mutual_contact = user.contact or false,
        have_access = true,
        accent_color_id = 0,
        added_to_attachment_menu = false,
        background_custom_emoji_id = "0",
        is_close_friend = false,
        is_premium = false,
        is_support = false,
        language_code = "",
        paid_message_star_count = 0,
        profile_accent_color_id = 0,
        profile_background_custom_emoji_id = "0",
        restricts_new_chats = false,
        profile_photo = obj("profilePhoto", {
            id = tostring(800000 + number),
            small = avatars[user.id].small,
            big = avatars[user.id].big,
            has_animation = false,
            is_personal = false,
        }),
    })
end

local function profile_line(user)
    return obj("updateUserFullInfo", {
        user_id = user.id,
        user_full_info = obj("userFullInfo", {
            bio = text(user.bio),
            can_be_called = true,
            supports_video_calls = user.id % 2 == 0,
            community_id = 0,
            gift_count = 0,
            group_in_common_count = 0,
            has_posted_to_profile_stories = false,
            has_private_calls = false,
            has_private_forwards = false,
            has_restricted_voice_and_video_note_messages = false,
            has_sponsored_messages_enabled = false,
            incoming_paid_message_star_count = 0,
            need_phone_number_privacy_exception = false,
            outgoing_paid_message_star_count = 0,
            pending_rating_date = 0,
            personal_chat_id = 0,
            set_chat_background = false,
            uses_unofficial_app = false,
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
    local allowed = chat.kind ~= "channel"
    return obj("chatPermissions", {
        can_send_basic_messages = allowed,
        can_send_audios = allowed,
        can_send_documents = allowed,
        can_send_photos = allowed,
        can_send_videos = allowed,
        can_send_video_notes = allowed,
        can_send_voice_notes = allowed,
        can_send_polls = allowed,
        can_send_other_messages = allowed,
        can_add_link_previews = allowed,
        can_react_to_messages = allowed,
        can_change_info = false,
        can_create_topics = false,
        can_edit_tag = false,
        can_invite_users = false,
        can_pin_messages = false,
    })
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
            type = obj("linkPreviewTypeArticle"),
            has_large_media = false,
            show_large_media = false,
            show_media_above_description = false,
            skip_confirmation = false,
            show_above_text = false,
            author = "",
            instant_view_version = 0,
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
            is_chosen = false,
            is_being_chosen = false,
            recent_voter_ids = {},
            addition_date = 0,
        })
    end
    return obj("messagePoll", {
        poll = obj("poll", {
            id = tostring(7000000 + number),
            question = text("Where should we meet on Saturday?"),
            options = options,
            total_voter_count = total,
            recent_voter_ids = {},
            can_get_voters = false,
            can_see_results = true,
            is_anonymous = false,
            allows_multiple_answers = false,
            allows_revoting = false,
            members_only = false,
            country_codes = {},
            option_order = {0, 1, 2},
            type = obj("pollTypeRegular"),
            open_period = 0,
            close_date = 0,
            is_closed = false,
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
    return obj("messageReactions", {reactions = reactions, are_tags = false, paid_reactors = {}, can_get_added_reactions = false})
end

local function interaction(g, chat, sender, participants)
    if chat.kind == "channel" then
        return obj("messageInteractionInfo", {
            view_count = g.int(100, 1000),
            forward_count = g.int(0, 40),
            reactions = obj("messageReactions", {reactions = {}, are_tags = false, paid_reactors = {}, can_get_added_reactions = false}),
        })
    end
    return obj("messageInteractionInfo", {view_count = 0, forward_count = 0, reactions = reactions_of(g, sender, participants)})
end

local function new_message(chat, number, date)
    return {
        id = number * ONE,
        chat_id = chat.id,
        date = date,
        is_pinned = false,
        is_outgoing = false,
        author_signature = "",
        auto_delete_in = 0,
        can_be_saved = false,
        chat_instance = "0",
        contains_unread_mention = false,
        contains_unread_poll_votes = false,
        edit_date = 0,
        effect_id = "0",
        ephemeral_message_id = 0,
        has_timestamped_media = false,
        is_channel_post = false,
        is_from_offline = false,
        is_paid_gram_suggested_post = false,
        is_paid_star_suggested_post = false,
        media_album_id = "0",
        paid_message_star_count = 0,
        self_destruct_in = 0,
        sender_boost_count = 0,
        sender_business_bot_user_id = 0,
        sender_tag = "",
        summary_language_code = "",
        unread_reactions = {},
        via_bot_user_id = 0,
    }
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
    local record = {
        id = chat.id,
        type = chat_type(chat),
        title = chat.title,
        permissions = permissions(chat),
        positions = positions(chat, index, built.last_date),
        unread_count = built.unread,
        unread_mention_count = 0,
        unread_reaction_count = 0,
        last_read_inbox_message_id = built.read,
        last_read_outbox_message_id = built.outbox,
        is_marked_as_unread = chat.marked or false,
        last_message = built.last,
        client_data = "",
        accent_color_id = 0,
        background_custom_emoji_id = "0",
        can_be_deleted_for_all_users = false,
        can_be_deleted_only_for_self = false,
        can_be_reported = false,
        chat_lists = {},
        default_disable_notification = false,
        has_protected_content = false,
        has_scheduled_messages = false,
        has_welcome_messages = false,
        is_translatable = false,
        message_auto_delete_time = 0,
        profile_accent_color_id = 0,
        profile_background_custom_emoji_id = "0",
        reply_markup_message_id = 0,
        unread_poll_vote_count = 0,
        view_as_topics = false,
    }
    if chat.group_record then
        local avatar = draw_avatar()
        record.photo = obj("chatPhotoInfo", {
            small = file(2200000 + index, avatar.file, "demo_group_" .. index .. "_small"),
            big = file(2300000 + index, avatar.file, "demo_group_" .. index .. "_big"),
            has_animation = false,
            is_personal = false,
        })
    elseif chat.user and chat.kind ~= "self" then
        record.photo = obj("chatPhotoInfo", {
            small = avatars[chat.user].small,
            big = avatars[chat.user].big,
            has_animation = false,
            is_personal = false,
        })
    end
    return obj("chat", record)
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
            obj("updateBasicGroup", {basic_group = obj("basicGroup", {id = group.id, member_count = group.member_count, status = status, is_active = true, upgraded_to_supergroup_id = 0})}),
            obj("updateBasicGroupFullInfo", {basic_group_id = group.id, basic_group_full_info = obj("basicGroupFullInfo", {description = group.desc, creator_user_id = creator, members = members, can_hide_members = false, can_toggle_aggressive_anti_spam = false, bot_commands = {}})}),
        }
    end
    return {
        obj("updateSupergroup", {supergroup = obj("supergroup", {
            id = group.id,
            usernames = obj("usernames", {active_usernames = {group.username}, collectible_usernames = {}, disabled_usernames = {}, editable_username = ""}),
            date = NOW - 8000000,
            status = status,
            member_count = group.member_count,
            is_channel = group.kind == "channel",
            sign_messages = false,
            show_message_sender = false,
            boost_level = 0,
            has_automatic_translation = false,
            has_direct_messages_group = false,
            has_forum_tabs = false,
            has_linked_chat = false,
            has_location = false,
            is_administered_direct_messages_group = false,
            is_broadcast_group = false,
            is_direct_messages_group = false,
            is_forum = false,
            is_slow_mode_enabled = false,
            join_by_request = false,
            join_to_send_messages = false,
            paid_message_star_count = 0,
        })}),
        obj("updateSupergroupFullInfo", {supergroup_id = group.id, supergroup_full_info = obj("supergroupFullInfo", {
            description = group.desc,
            member_count = group.member_count,
            administrator_count = 1,
            restricted_count = 0,
            banned_count = 0,
            linked_chat_id = 0,
            slow_mode_delay = 0,
            can_get_members = true,
            bot_commands = {},
            can_enable_paid_messages = false,
            can_enable_paid_reaction = false,
            can_get_revenue_statistics = false,
            can_get_star_revenue_statistics = false,
            can_get_statistics = false,
            can_have_sponsored_messages = false,
            can_hide_members = false,
            can_send_gift = false,
            can_set_location = false,
            can_set_sticker_set = false,
            can_toggle_aggressive_anti_spam = false,
            community_id = 0,
            custom_emoji_sticker_set_id = "0",
            direct_messages_chat_id = 0,
            gift_count = 0,
            guard_bot_user_id = 0,
            has_aggressive_anti_spam_enabled = false,
            has_hidden_members = false,
            has_paid_media_allowed = false,
            has_pinned_stories = false,
            is_all_history_available = false,
            my_boost_count = 0,
            outgoing_paid_message_star_count = 0,
            slow_mode_delay_expires_in = 0,
            sticker_set_id = "0",
            unrestrict_boost_count = 0,
            upgraded_from_basic_group_id = 0,
            upgraded_from_max_message_id = 0,
        })}),
    }
end

local function folder_lines(ids)
    local name = obj("chatFolderName", {text = text("Work"), animate_custom_emoji = false})
    local icon = obj("chatFolderIcon", {name = "Work"})
    return {
        obj("updateChatFolders", {
            chat_folders = {obj("chatFolderInfo", {id = WORK_FOLDER, name = name, icon = icon, color_id = 0, is_shareable = false, has_my_invite_links = false})},
            main_chat_list_position = 0,
            are_tags_enabled = false,
        }),
        obj("chatFolder", {
            name = name,
            icon = icon,
            color_id = 0,
            is_shareable = false,
            pinned_chat_ids = {},
            included_chat_ids = ids,
            excluded_chat_ids = {},
            exclude_muted = false,
            exclude_read = false,
            exclude_archived = true,
            include_contacts = false,
            include_non_contacts = false,
            include_bots = false,
            include_groups = false,
            include_channels = false,
        }),
    }
end

local function reactions_line()
    local top = {}
    for index, emoji in ipairs(EMOJI) do
        top[index] = obj("availableReaction", {type = obj("reactionTypeEmoji", {emoji = emoji}), needs_premium = false})
    end
    return obj("availableReactions", {top_reactions = top, recent_reactions = {}, popular_reactions = {}, allow_custom_emoji = false, are_tags = false})
end

local SAVED_TOPICS = {
    {origin = 1000002, items = {"Herbal tea shop on Fifth Street. Closed on Mondays.", "photo"}},
    {origin = 1000005, items = {"Receipts for the quarter are in the blue folder.", "Rent schedule for next year."}},
    {origin = -2000001, items = {"photo", "Trail map link is pinned in the group."}},
    {origin = -2000004, items = {"Ride home on Sunday, same spot as last time."}},
    {origin = nil, items = {"Ferry times: 07:10, 09:40 and 17:55.", "photo"}},
}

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
                is_pinned = false,
                is_outgoing = true,
                sender_id = user_sender(ME),
                content = content,
                topic_id = obj("messageTopicSavedMessages", {saved_messages_topic_id = topic_id}),
                author_signature = "",
                auto_delete_in = 0,
                can_be_saved = false,
                chat_instance = "0",
                contains_unread_mention = false,
                contains_unread_poll_votes = false,
                edit_date = 0,
                effect_id = "0",
                ephemeral_message_id = 0,
                has_timestamped_media = false,
                is_channel_post = false,
                is_from_offline = false,
                is_paid_gram_suggested_post = false,
                is_paid_star_suggested_post = false,
                media_album_id = "0",
                paid_message_star_count = 0,
                self_destruct_in = 0,
                sender_boost_count = 0,
                sender_business_bot_user_id = 0,
                sender_tag = "",
                summary_language_code = "",
                unread_reactions = {},
                via_bot_user_id = 0,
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
