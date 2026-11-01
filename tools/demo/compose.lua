import("core.base.json")

local media = import("media", {rootdir = os.scriptdir()})

local SCENARIO = path.join(os.scriptdir(), "..", "..", "demo", "scenario")
local ME = 1000001
local NOW = 1793400000
local ONLINE = NOW + 31536000
local ONE = 1048576
local sticker_count = 0
local poll_count = 0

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
    {id = ME, kind = "self", user = ME, title = "Saved Messages", bank = "self", unread = 0},
    {id = 1000002, kind = "private", user = 1000002, title = "Anna Kovacs", bank = "private", unread = 2, pinned = true, pin_message = true, typing = true},
    {id = 1000003, kind = "private", user = 1000003, title = "Ben Okafor", bank = "private", unread = 0},
    {id = 1000004, kind = "private", user = 1000004, title = "Chloe Park", bank = "private", unread = 4, marked = true},
    {id = 1000005, kind = "private", user = 1000005, title = "Dmitri Sorokin", bank = "private", unread = 0, folder = true},
    {id = 1000006, kind = "private", user = 1000006, title = "Elena Ruiz", bank = "private", unread = 1, folder = true},
    {id = 1000007, kind = "private", user = 1000007, title = "Farid Haddad", bank = "private", unread = 0},
    {group = 2000001, unread = 12, pin_message = true},
    {group = 2000002, unread = 0},
    {group = 2000003, unread = 3, poll = true},
    {group = 2000004, unread = 0, archived = true},
    {group = 1700001, unread = 5, pinned = true, folder = true, pin_message = true, poll = true},
    {group = 1700002, unread = 7},
    {group = 1700003, unread = 0, folder = true},
}

local BANKS = {
    self = {
        "Reminder: renew the bike insurance before the 15th.",
        "Photos from Lisbon, sorting them tonight.",
        "Milk, bread, the good coffee.",
        "Call the dentist back on Monday.",
        "Draft of the talk: slides 1 to 12 are done.",
        "Idea: a bench by the river with a plaque.",
        "Check the train times for the coast trip.",
        "Book the guesthouse, the other one is full.",
        "Passport form, page 2 needs a signature.",
        "Water the plants on Sunday, not Saturday.",
    },
    private = {
        "Are we still on for Thursday?",
        "Yes, still on. Same place as last time?",
        "The noodle bar at seven, then?",
        "Perfect. I will bring the photos from the trip.",
        "Did you finish the report?",
        "Almost. One more section and it is done.",
        "Call me when you are free.",
        "Running ten minutes late, sorry!",
        "No worries, I have a book.",
        "Did you see the forecast? Rain all weekend.",
        "The museum booking is for Saturday, eleven o'clock.",
        "Can you send me that recipe again?",
        "Sent it. Tell me how it turns out.",
        "Thanks for looking after the plants.",
        "Bike is in the hallway, I checked.",
        "Let me know what time works tomorrow.",
        "Morning! Coffee at ten?",
        "Ten works. I will grab a table outside.",
        "That exhibition was better than I expected.",
        "We should do the coast trip in the spring.",
        "Agreed. I will look up train times tonight.",
        "Quick question about the lease. Did you sign it?",
        "Signed yesterday, I will drop the copy off.",
        "The tiles in Lisbon were amazing, look at this one.",
        "Happy birthday to your sister, by the way!",
    },
    group = {
        "Saturday hike: the trail is open again, so the ridge loop works.",
        "Who is bringing the cooler? I can do the drinks.",
        "Picnic list is in the notes, add what you like.",
        "Weather looks fine for Saturday, bring a layer.",
        "Transfer for the cabin is done, check your app.",
        "Bills for March are split, the total is in the sheet.",
        "Can someone fix the hallway light, it is still out.",
        "Board game night moved to my place this week.",
        "Bringing the new expansion, it has a lot of cards.",
        "Who has the dice? The blue set went missing.",
        "Late again, sorry. Start without me.",
        "Good game! Same time next week?",
        "Carpool to the depot at 7:10 tomorrow, same seat.",
        "I can take the car on Friday if someone takes Monday.",
        "Thanks for the rides this term, it was fun.",
        "Found the scissors, they were in the bin. Do not ask.",
    },
    super = {
        "Posted the new poster layout, feedback welcome before Thursday.",
        "Typography: the subtitle is too light on the grey.",
        "The spacing in the header works better now, see attached.",
        "Can we check the contrast on the dark theme?",
        "Good crit tonight, thanks everyone.",
        "Photos from the walk are in the shared folder.",
        "Route for Sunday: start at the station, finish at the river.",
        "Bring a tripod if you have one, the bridge is long.",
        "Reminder: the monthly theme is early morning.",
        "Shot of the fog this morning, not edited at all.",
        "Who wants to meet at the bakery before the walk?",
    },
    channel = {
        "Markets opened flat. The index closed up 0.3 percent.",
        "Weather: light rain in the morning, clearing by noon.",
        "Transit: the blue line is running a diversion this weekend.",
        "Local: the library extends its opening hours from Monday.",
        "Science: a new study on urban cycling routes was published.",
        "Sport: the home match is moved to Sunday at 15:00.",
        "Culture: the harbour festival programme is now online.",
    },
}

local REPLIES = {"Sounds good.", "Agreed.", "Ha, exactly.", "On my way.", "Let me check and get back to you.", "Done, thanks!", "Yes please.", "Not sure yet, I will tell you tonight.", "Perfect, see you there."}
local CAPTIONS = {"From the ridge, this morning.", "The new place, finally.", "Sorting the trip photos.", "Look at the light on the river.", "Tuesday market find."}
local LEAD = {"Found this one for the trip:", "Worth a read:", "Saw this and thought of you:"}
local LINKS = {
    {url = "https://example.com/cafe-guide", display = "example.com/cafe-guide", site = "Example Guides", title = "Cafe guide for the old town", desc = "Ten places for coffee, with opening hours and which ones take cards."},
    {url = "https://example.com/river-route", display = "example.com/river-route", site = "Example Maps", title = "The river bike route", desc = "Forty kilometres along the river, mostly flat, two ferry crossings."},
    {url = "https://example.org/recipes/lentil-soup", display = "example.org/recipes/lentil-soup", site = "Example Kitchen", title = "Lentil soup, the easy way", desc = "Twenty minutes in one pot. Put the bread in the oven while it simmers."},
    {url = "https://example.org/trip-budget", display = "example.org/trip-budget", site = "Example Docs", title = "Trip budget template", desc = "A layout for splitting costs between friends."},
}
local EMOJI = {"👍", "❤️", "😂", "🔥", "👀"}
local STICKER_EMOJI = {"😀", "🙂", "😎"}
local POLL_OPTIONS = {"Riverside", "City library", "Hill trail"}

local function generator(seed)
    local value = seed
    return function(count)
        value = (value * 1103515245 + 12345) & 0x7fffffff
        return (value >> 8) % count + 1
    end
end

local rand = generator(20261101)
local image_rand = generator(20261101)

local function pick(list)
    return list[rand(#list)]
end

local function chance(percent)
    return rand(100) <= percent
end

local function deck(images)
    local cards = {}
    return function()
        if #cards == 0 then
            for index, image in ipairs(images) do
                cards[index] = image
            end
            for index = #cards, 2, -1 do
                local other = image_rand(index)
                cards[index], cards[other] = cards[other], cards[index]
            end
        end
        return table.remove(cards)
    end
end

local POOLS = {avatar = {}, photo = {}}
for _, image in ipairs(media.manifest(path.join(os.scriptdir(), "..", ".."))) do
    local pool = POOLS[image.pool]
    pool[#pool + 1] = image
    image.slot = #pool
end
local draw_avatar = deck(POOLS.avatar)
local draw_photo = deck(POOLS.photo)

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

local function encode(value)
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

local function emit(name, objects)
    local lines = {}
    for index, object in ipairs(objects) do
        lines[index] = encode(object)
    end
    io.writefile(path.join(SCENARIO, name .. ".jsonl"), table.concat(lines, "\n") .. "\n")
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

local function link_content()
    local link = pick(LINKS)
    return obj("messageText", {
        text = text(pick(LEAD) .. " " .. link.url),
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

local function poll_content(number)
    local votes = {rand(30) + 5, rand(30) + 5, rand(30) + 5}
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

local function interaction(chat)
    local first = rand(#EMOJI)
    local reactions = {}
    for offset = 0, rand(2) - 1 do
        reactions[#reactions + 1] = obj("messageReaction", {
            type = obj("reactionTypeEmoji", {emoji = EMOJI[(first + offset - 1) % #EMOJI + 1]}),
            total_count = rand(6),
            is_chosen = chance(10),
            recent_sender_ids = {},
        })
    end
    local channel = chat.kind == "channel"
    return obj("messageInteractionInfo", {
        view_count = channel and (rand(900) + 100) or 0,
        forward_count = channel and rand(40) or 0,
        reactions = obj("messageReactions", {reactions = reactions, are_tags = false, paid_reactors = {}, can_get_added_reactions = false}),
    })
end

local function build_chat(chat)
    local count = 20 + rand(31) - 1
    local date = NOW - 1000000 + rand(300000)
    local bank = BANKS[chat.bank]
    local messages = {}
    local pinned_at = chat.pin_message and (rand(count - 6) + 3) or 0
    local poll_at = chat.poll and (rand(count - 10) + 5) or 0
    local speakers = chat.members or {chat.user}
    for number = 1, count do
        date = date + 300 + rand(5700)
        local message = {
            id = number * ONE,
            chat_id = chat.id,
            date = date,
            is_pinned = number == pinned_at,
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
        local speaker
        if chat.kind == "self" then
            speaker = ME
        elseif chat.kind == "private" then
            speaker = chance(50) and ME or chat.user
        elseif chat.kind ~= "channel" then
            speaker = pick(speakers)
        end
        if speaker then
            message.sender_id = user_sender(speaker)
            message.is_outgoing = speaker == ME
        else
            message.sender_id = obj("messageSenderChat", {chat_id = chat.id})
        end
        local roll = rand(100)
        if number == poll_at then
            poll_count = poll_count + 1
            message.content = poll_content(poll_count)
        elseif chat.kind ~= "channel" and roll <= 4 then
            message.content = link_content()
        elseif roll <= 8 then
            message.content = photo_content(draw_photo(), chance(50) and pick(CAPTIONS) or nil)
        elseif roll <= 10 then
            message.content = document_content()
        elseif roll <= 13 then
            sticker_count = sticker_count + 1
            message.content = sticker_content(sticker_count % 3 + 1)
        else
            message.content = obj("messageText", {text = text(chance(40) and pick(REPLIES) or pick(bank))})
            if chat.kind ~= "channel" and number > 3 and chance(15) then
                local target = messages[rand(number - 1)]
                message.reply_to = obj("messageReplyToMessage", {chat_id = chat.id, message_id = target.id, checklist_task_id = 0, origin_send_date = 0, poll_option_id = ""})
            end
        end
        if chat.kind ~= "channel" and chance(4) then
            message.forward_info = obj("messageForwardInfo", {
                origin = obj("messageOriginUser", {sender_user_id = pick(speakers)}),
                date = date - 3600 * rand(40),
                public_service_announcement_type = "",
            })
        end
        if chat.kind == "channel" or chance(25) then
            message.interaction_info = interaction(chat)
        end
        if message.content["@type"] == "messageText" and chance(4) then
            message.edit_date = date + 90
        end
        messages[number] = obj("message", message)
    end
    local read_index = math.max(count - chat.unread, 0)
    local read_id = read_index > 0 and messages[read_index].id or 0
    local unread = 0
    local outbox = 0
    for number, message in ipairs(messages) do
        if number > read_index and not message.is_outgoing then
            unread = unread + 1
        end
        if message.is_outgoing then
            outbox = message.id
        end
    end
    return {
        messages = messages,
        unread = unread,
        read = read_id,
        outbox = outbox,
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
            chat_folders = {obj("chatFolderInfo", {id = 1, name = name, icon = icon, color_id = 0, is_shareable = false, has_my_invite_links = false})},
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
    local topics, messages, serial = {}, {}, 0
    for _, entry in ipairs(SAVED_TOPICS) do
        local topic_id = entry.origin or ME
        local last
        for _, item in ipairs(entry.items) do
            serial = serial + 1
            local content
            if item == "photo" then
                content = photo_content(draw_photo(), nil)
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

local function compose()
    local users, profiles, avatars = {}, {}, {}
    for _, user in ipairs(USERS) do
        users[#users + 1] = user_line(user, avatars)
        profiles[#profiles + 1] = profile_line(user)
    end
    emit("users", users)
    emit("profile", profiles)

    local saved_topics, saved_messages = build_saved_topics()
    local chats, messages, folder_ids, typing, groups = {}, {}, {}, {}, {}
    for _, message in ipairs(saved_messages) do
        messages[#messages + 1] = message
    end
    for index, entry in ipairs(CHATS) do
        local chat = resolve(entry)
        local built = build_chat(chat)
        chats[#chats + 1] = chat_line(chat, index, built, avatars)
        for _, message in ipairs(built.messages) do
            messages[#messages + 1] = message
        end
        if chat.folder then
            folder_ids[#folder_ids + 1] = chat.id
        end
        if chat.typing then
            typing[#typing + 1] = obj("updateChatAction", {chat_id = chat.id, sender_id = user_sender(chat.user), action = obj("chatActionTyping")})
        end
        if chat.group_record then
            for _, update in ipairs(group_updates(chat)) do
                groups[#groups + 1] = update
            end
            emit("group_" .. math.abs(chat.id), group_members(chat.group_record))
        end
    end
    emit("chats", chats)
    emit("messages", messages)
    emit("saved_topics", saved_topics)
    emit("groups", groups)
    emit("folders", folder_lines(folder_ids))
    emit("reactions", {reactions_line()})
    emit("typing", typing)
    print(string.format("chats %d, messages %d, users %d", #chats, #messages, #users))
end

compose()
