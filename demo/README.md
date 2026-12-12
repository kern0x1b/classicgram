# Demo mode

Status: the demo is a separate app, `TelegramDemo`, with its own bundle id, executable and URL scheme, so it can sit
on one device next to the real app. Commit 4 (`2ab0510f`) made the scenario, the footer, the outward guards and the
first README. Commit 5 renames the executable and the scheme, adds four chat-list actions, rewrites the phone runbook
for revenant's device tool (section 4.2), and commits the phase 5 design as `demo/phase5-design.md`. The coordinator
merges and deploys. No worker touches a device. Phase 5 is designed, not built, and waits for the owner's go. Its design
rested on the binding layer, which was removed (`uigen/docs/design.md` section 16), so it needs rework before any go.

Goal: show every screen with fictional data, and take screenshots, without the real account.
A second app target, `Telegram-demo`, runs the unchanged app code against a mock library that
replaces `libtdjson`. The mock answers the TDLib JSON protocol from scenario data and keeps every
change in memory. It opens no sockets, reads no database and no credential.

## 1. Interface

The app dlopens `Frameworks/libtdjson.dylib` and resolves these symbols (`src/TDLibClient/TGClient.m`,
`start`, lines 207-235). The mock exports the same names with the same signatures.

| Symbol | Called from | Mock behaviour |
|---|---|---|
| `td_json_client_create` | `spawnClient` | New instance. Queues `updateAuthorizationState` `authorizationStateWaitTdlibParameters`. |
| `td_json_client_send(client, char *)` | every request, from the receive thread | Parses one request object and queues its answer, or its update, in order. |
| `td_json_client_receive(client, double timeout)` | `receiveLoop` | Returns the next queued string. When none is queued it sleeps up to `timeout` and returns NULL. The app's timeouts are 0.005 to 1.0 s, so a busy return would spin. |
| `td_json_client_destroy` | `close` | Frees the instance only. The state survives, as TDLib's database does. |
| `td_json_client_execute` | once, `setLogVerbosityLevel`, with a NULL client | Answers `ok` for that request. Any other request is 501. |
| `td_ios_set_primary_socket_callback` | `TGBackgroundSession.m:161`, optional | Not exported. The app logs its own "not built with the hook" line and carries on. |

Wire rules, as TDLib writes them:

- One JSON object per call; the app sends it NUL-terminated.
- Every answer to a request carries that request's `@extra` unchanged. Updates carry none.
- `int53` (chat, message and user ids) are JSON numbers. `int64` is a decimal string.
  The strict decoder rejects the wrong form, so the mock writes exactly the schema's form.
- An error is `{"@type":"error","code":...,"message":...,"@extra":...}`.
- The `char *` from `receive` stays valid until the next `receive` call. The mock keeps one buffer per instance.

An unmocked request answers `{"@type":"error","code":501,"message":"demo: <@type> is not mocked","@extra":...}`
and logs the same line with `NSLog`. The `@extra` is echoed, so the waiting completion fires at once. A silent
timeout would look like a network fault, which is the wrong message. The responder is generated at build
time from the overlay `tdlib/fake.json` by `tools/tdlib/fake/answers.lua`: one branch per mocked function (87), and every
other function in `tdlib/td_api.tl` answers 501 from the generated default. The mocked names are checked against
the overlay's `operations` in `tdlib/fake.json`. No request falls through to a default answer.

## 2. Scenario data

Location: `demo/scenario/`, 20 JSONL files, 661 lines, one TDLib object per line. Everything in it is fictional:
names, usernames (`demo_*`), and phone numbers in `+1 555-01xx`, the block reserved for fiction. Every image is a real
public-domain or CC0 photograph or artwork, listed with its source and license in `demo/media/SOURCES.md`.

`tools/demo/compose.lua` builds the chats, messages, saved topics, groups, folders, reactions and typing from a fixed seed
(20261101) and a fixed clock. Its word lists are in `tools/demo/words/`, and `tools/demo/faker.lua` is its seeded
generator. The seven core people are named in `tools/demo/world/people.json`; 24 more are generated from the first-name and surname pools in `tools/demo/names/`, one pair per locale (en, fr, de, es, ja, hu) (sources and licences in `tools/demo/names/SOURCES.md`, the research in `demo/faker-research.md`). `"$REVENANT_PATH/xmakew" l -P . tools/demo/write_world.lua` writes those files into `demo/scenario/`. Two runs give identical bytes
(checked with `diff -r`). The committed composer files are its output and nobody edits them by hand. The composer emits
every object's keys in sorted order, because Lua's table order changes from one process to the next.

Each chat names its topic in the chat table of `compose.lua` (photos, plans, shopping, household, rides, trip, games,
design, brief for the channel, notes for Saved Messages, small_talk for the one-to-one chat with Elena). Its text comes
from `tools/demo/words/<topic>.txt`: a plain line for small talk and photo captions, a line with a day, time, place or
item for logistics. The words come from a deck per chat, so a text is not drawn again until the deck is spent, and no
text repeats within the 10 messages before it in the same chat. Reactions come from the four emoji the app draws
(👍 ❤️ 🔥 👀); the list is `EMOJI` in `compose.lua`, and the check compares it with its own copy.

The account, options, settings and stickers files are written by hand; the other 16 are composer output. `demo-world`
(`tools/demo/check.lua world`, run by `xmake check`) fails if the committed files differ from the composer's output, if the
message mix is more than 5 points from its targets (60% small talk, 15% logistics, 10% media, 10% links, 5% polls), if a
chat's scene is outside 20 to 50 messages, if the date order, reply window or unread counts are wrong, if a message's text
is not a line of its chat's topic, if a text repeats within 10 messages of its chat, or if a reaction is outside the four.

`tools/demo/generate.lua` checks every line against the pinned `td_api.tl` at build time: constructor names, unknown
fields, field types, and int64 values written as decimal strings. It fills every omitted primitive, string, bool and
vector field. Object-typed fields that are left out stay absent, which the app's decoder accepts at depth 0. The mock
holds no canned data: a handler answers with the scenario object of the type it names.

`tools/demo/generate.lua` also writes `MANIFEST.h` and `MANIFEST.m` into `build/generated/demo` at build time; they are
never committed. They hold the seed, the composer's counts, one row per chat (messages, unread, read and last message
ids, pinned message, members, archived, folder and pinned), one row per saved topic with its message count, the
identities, the line count of each scenario file, the session count and the account TTL. The tests read these values
through `TGDemoManifest*` names, not through literals. The named world ids (`anna_id`, `design_crit_id`,
`sticker_file_id`, `second_session_id`, `missing_id`, and the rest) are manifest scalars too. A request names one as
The literal-counting rule of the retired `demo-counts` check (`tools/demo/check_counts.lua`) was removed in `ece771bf`; no check in `xmake check` enforces it now.

| File | Lines | Content |
|---|---|---|
| `users.jsonl` | 31 | The signed-in account (`+1 555-0100`, `demo_me`), six named contacts and 24 generated people, all regular users. 24 are contacts, 12 have a profile photo, 11 are online. |
| `chats.jsonl` | 14 | 6 private contacts, Saved Messages, 4 basic groups, 2 supergroups and 1 channel (Morning Brief). |
| `folders.jsonl` | 2 | Two chat folders. "Work" holds Dmitri Sorokin, Elena Ruiz, Design Crit and Morning Brief. |
| `groups.jsonl` | 14 | Basic group, supergroup and full-info objects for the seven groups. |
| `group_<id>.jsonl` | 1 to 8 each | Member lists for the seven groups. |
| `messages.jsonl` | 502 | Every message, with its `chat_id`. The nine saved messages come first, in the Saved Messages chat, with ids below the chat's own messages. |
| `profile.jsonl` | 31 | Full info for the 31 users. |
| `account.jsonl` | 11 | Three sessions (iPhone, iPad, Mac), account TTL, privacy rule for status, password state, network statistics, auto-download presets, Premium state, country code, proxies. |
| `settings.jsonl` | 5 | Three notification scopes, autosave settings, storage statistics. |
| `options.jsonl` | 11 | TDLib options, among them `my_id` and `version` = `demo`. |
| `stickers.jsonl` | 1 | One regular set of three TGS stickers. |
| `reactions.jsonl` | 1 | The four reactions the picker offers: 👍 ❤️ 🔥 👀. |
| `typing.jsonl` | 1 | Anna Kovacs is typing. The mock sends it when her chat opens. |
| `saved_topics.jsonl` | 5 | Saved Messages topics: My Notes, and the topics saved from Anna Kovacs, Dmitri Sorokin, Weekend Hikers and Old Carpool. Each topic's last message is also in `messages.jsonl`. |

Chats and unread state:

- Pinned, at the top of the main list: Design Crit and Anna Kovacs.
- Archive: Old Carpool (1 chat).
- Marked as unread: Chloe Park, with 4 unread messages.
- Unread counts run from 0 to 10.

Messages (493 in 14 chats, 22 to 48 per chat):

- 434 text messages, 63 of them with a link preview.
- 37 photos, 9 stickers, 12 polls, 1 document. No video.
- 41 replies, 3 forwards, 96 messages with reactions, 20 edited, 3 pinned.
- No service messages (joined, renamed). No formatted entities: all text is plain.

Groups: the three supergroups have `member_count` 40, 58 and 1200, and their sample member lists hold 6, 4 and 1 lines.
The four basic groups' counts match their lists (8, 5, 5 and 3). The members screen shows the sample; the count line
shows the count.

Images are real photographs and public-domain artworks, committed in `demo/media/` with `manifest.tsv` (file, width,
height, pool) and `SOURCES.md` (per file: subject, source page, title and author as listed, license as shown, date
fetched). The pool is `avatar` (user avatars and chat photos, 19 files) or `photo` (message photos, 8 files). The
composer draws from each pool with a seeded generator of its own (seed 20261101, a separate stream from the one that
writes the messages, so the chats and messages do not move when the pools change): a deck per pool, shuffled, so every
file is used before any is repeated. The draw is random but identical from run to run; no image is assigned by hand.
Only public-domain or CC0 sources are used: Wikimedia Commons, The Met Open Access, and the NASA image library. No
stock-photo site and no identifiable person appears. `tools/demo/media.lua` copies them into
`build/generated/demo/media` at build time, with the generated files. `tools/demo/check.lua` (run by `xmake check`)
checks the manifest against the JPEG headers, the byte budget (1.5 MB), `SOURCES.md` entries, every scenario
reference and photo size, that each avatar and photo reference sits in its own pool, and prints the slots needed
against each pool's size. The generator empties what it owns: `tools/demo/generate.lua` removes every file and directory
under `build/generated/demo` that the current run does not produce, so a retired image cannot survive beside its
replacement. `check.lua` proves it by planting stale files in a scratch tree, running the generator, and failing on any
extra or missing path, and it compares `build/generated/demo` too when that exists.

The 31 files in `build/generated/demo/media` are:

- 12 avatars and 7 group avatars: 160 by 160 JPEG, cropped square from the source.
- 8 photos: 480 by 320 JPEG (3:2), the attachments in the photo messages.
- 3 stickers: TGS, a gzip stored stream around a small Lottie JSON. The app renders TGS through `TGLottieView`. These are
  still generated (not photographs).
- 1 file: `itinerary.txt`, the document attachment, generated.

WebP would need an encoder, which the tree does not have. No voice notes and no video are generated (section 6, item 6).

Validation: the host test `tests/demo/tg_demo_scenario_tests.m` decodes every scenario line and every mocked answer
through the app's generated `TD*` classes (section 5). `tools/tdlib/fixtures.lua` does not read `demo/scenario`,
because its lines are partial specs.

Where the scenario came from: commit 2 wrote `users.jsonl`, `chats.jsonl`, `messages.jsonl`, `options.jsonl`
and `settings.jsonl` by hand. Commit 3 added the profile, account and sticker files. Commit 4 replaces the hand-written
files with the composer's output: the composer is the source from now on.

## 3. Behaviour

Startup, in the order the app sends it (`TGClient+UpdateHandling.m`, `TGClient+ChatManagement.m`):

| App request | Mock |
|---|---|
| `getAuthorizationState` (spawn) | `authorizationStateWaitTdlibParameters` until `setTdlibParameters`, then `Ready`. |
| `setTdlibParameters` | `ok`. Ignores `api_id`, `api_hash`, `database_directory`, `files_directory` and the encryption key. Queues every `updateOption` of `options.jsonl`, `updateConnectionState` ready, `updateAuthorizationState` ready. |
| `setOption` | `ok`, kept in state. |
| `getMe` | The account from `users.jsonl`. |
| `loadChats` main, then archive | Each call announces the next chats of that list (`updateNewChat`, `updateChatPosition`, and the group objects before them) and answers `ok`. When the list is exhausted it answers 404 `Not Found`. The app treats that 404 as its end-of-list signal (`TGClient+ChatManagement.m:1255`). |
| `getScopeNotificationSettings` (3 scopes) | From the `updateScopeNotificationSettings` lines of `settings.jsonl`, keyed by scope. |
| `getAutosaveSettings`, `optimizeStorage` (cache policy, when due) | From `settings.jsonl`. `optimizeStorage` answers the `storageStatistics` object and touches no file. |
| `getOption` | From `options.jsonl`. Any other name is 501. |
| `close` (on background) | `ok`, then `updateAuthorizationState` closed. The state is kept. |

### 3.1 Per screen

"State" means in memory: a relaunch resets to the scenario. Names are the pinned `td_api.tl` names.

| Screen | Requests answered | Mock behaviour |
|---|---|---|
| Chat list | `getChats`, `getChat`, `getChatFolder`, `toggleChatIsPinned`, `toggleChatIsMarkedAsUnread`, `addChatToList`, `readChatList` | Positions come from state, pinned first. Pin and unpin change the chat's position in its list. Mark-unread sets the flag. Moving to or from the archive removes the chat from its old list and adds it to the new one. Mark-list-read clears the unread count and the mark of every chat in the list. Each change emits its update (`updateChatPosition`, `updateChatIsMarkedAsUnread`, `updateChatReadInbox`). Reordering the pinned chats and folder counts are not mocked (3.3). |
| Search | `searchMessages` | Local match over the scenario text. Chat, contact, public and recent searches are not mocked (3.3). |
| Chat | `openChat`, `closeChat`, `getChatHistory`, `viewMessages`, `getMessage`, `getChatMessageByDate`, `sendMessage`, `sendChatAction` | History is newest first, with `from_message_id`, `offset` and `limit` slicing. A send appends to state as pending, then as sent (section 3.2). `viewMessages` clears the unread count, which is how a chat's badge clears when it is opened. `sendChatAction` answers `ok` and records nothing. `openChat` sends the typing update of that chat, if the scenario has one. |
| Message actions | `editMessageText`, `deleteMessages`, `forwardMessages`, `addMessageReaction`, `setPollAnswer`, `pinChatMessage`, `unpinChatMessage`, `unpinAllChatMessages`, `getChatPinnedMessage`, `getMessageAvailableReactions`, `searchChatMessages` | Each change emits its update: `updateMessageContent`, `updateMessageEdited`, `updateDeleteMessages`, `updateMessageInteractionInfo`, `updatePoll`, `updateMessageIsPinned`, `updateChatLastMessage`. Edits apply to the account's own text messages only. A poll vote recounts the options. |
| Profile, group, channel | `getUser`, `getUserFullInfo`, `getUserProfilePhotos`, `getBasicGroup`, `getBasicGroupFullInfo`, `getSupergroup`, `getSupergroupFullInfo`, `getSupergroupMembers`, `getChatMember`, `getChatAdministrators` | From the scenario. |
| Contacts | `getContacts`, `createPrivateChat`, `searchUserByPhoneNumber`, `checkChatUsername`, `getImportedContactCount` | From the scenario. The imported count is the number of contacts (24). `importContacts` is not mocked, so device contacts never reach the mock. |
| Saved Messages | `loadSavedMessagesTopics`, `getSavedMessagesTopicHistory` | The five topics of `saved_topics.jsonl`, announced once each with `updateSavedMessagesTopic`, preceded by `updateSavedMessagesTopicCount`. A second load answers 404, which is TDLib's answer when every topic is loaded. History is the topic's messages in the Saved Messages chat, newest first, with the same `from_message_id`, `offset` and `limit` slicing as chat history. `getSavedMessagesTopicMessageByDate` is not mocked. |
| Links | `getInternalLink`, `getUserLink`, `getLinkPreview` | `getInternalLink` builds the link from the request: `https://t.me/<name>` or `tg://resolve?domain=` for a public chat, and the `proxy` and `socks` forms for an MTProto or SOCKS5 proxy. Any other link type, and an HTTP proxy, answers 501. `getUserLink` is `https://t.me/` plus the account's username. `getLinkPreview` answers 404 (no preview), because the scenario has no link previews. |
| Network, reactions, bots | `setNetworkType`, `getRecentInlineBots`, `getEmojiReaction` | `setNetworkType` answers `ok` and changes nothing. `getRecentInlineBots` is an empty list, because the scenario has no bots. `getEmojiReaction` answers 404, because the scenario has no emoji reaction records. |
| Settings | `getActiveSessions`, `terminateSession`, `setName`, `setBio`, `setUsername`, `getAccountTtl`, `setAccountTtl`, `getUserPrivacySettingRules`, `setUserPrivacySettingRules`, `getBlockedMessageSenders`, `getPasswordState`, `getStorageStatistics`, `getNetworkStatistics`, `getAutoDownloadSettingsPresets`, `getPremiumState`, `getCountryCode`, `getProxies` | Reads come from the scenario. Writes change state and emit the matching update. |
| Files | `getFile`, `downloadFile`, `cancelDownloadFile` | Each file is complete. Its local path is the file in the bundle root (the images and generated files of `build/generated/demo/media` are copied to the bundle root), and its size is read from that file. An unknown id answers 404. |
| Stickers, GIFs | `getInstalledStickerSets`, `getRecentStickers`, `getFavoriteStickers`, `getSavedAnimations`, `getGreetingStickers` | The regular set from `stickers.jsonl`. The recent, favourite, saved and greeting lists are empty by scenario. |
| Stories | `getChatActiveStories`, `loadActiveStories` | Empty, so the stories row stays hidden. `loadActiveStories` answers 404: the scenario has no active stories, so none are left to load. |
| Settings footer | none | Demo build only: a "DEMO" footer under the Settings root (section 4.1). |

The mock answers 87 request names in total (commit 3 had 51, commit 4 adds 22, commit 5 adds 4, the mock commit adds 10).

### 3.2 Send and read rules

A send copies the chat's newest message, removes the object-typed reply, forward, interaction, markup, sending and
scheduling keys, and gives the copy the next id (newest id + 1048576, TDLib's id step). It is announced as pending
(`updateNewMessage`) before the answer. The confirmation (`updateMessageSendSucceeded`) and the new last message
(`updateChatLastMessage`) follow the answer. Pending and final messages share one id, since the mock has no temporary
ids. The chat moves to the top of the main list. `viewMessages` sets the unread count to zero and emits
`updateChatReadInbox`.

Position order: a pinned chat takes the next order above every pinned chat in its list, which keeps it at the top. An
unpinned chat takes its last message's date times 1000, the order the scenario uses. A chat moved to the archive or
back to the main list gets an order of its last message's date, and the position it leaves gets order zero, which is
how TDLib removes a chat from a list.

Stateful, in memory only: sends, edits, deletes, forwards, reactions, poll votes, pins, chat read marks, profile edits,
session terminations and setting changes. The mock writes no file.

### 3.3 Not mocked: 501 by design or by gap

These requests answer 501 and the app shows its error state. Names are the TD classes the app uses (grep `TD<Name>`).

Gaps, which a screen can reach in the demo. Do not use these in screenshots:

- Chat list: `setPinnedChats` (reordering the pinned chats), `getChatFolderChatCount` (folder badge counts).
- Search: `searchChats`, `searchContacts`, `searchPublicChats`, `searchRecentlyFoundChats`.
- Chat: `sendMessageAlbum`, `getMessageThreadHistory`, `getMessageLink`,
  `getChatSparseMessagePositions`, `getChatMessageCalendar`, `getSavedMessagesTopicMessageByDate`.
- Groups and contacts: `getChatInviteLinks`, `getChatStatistics`, `getStatisticalGraph`, `importContacts`.
- Profile: `setProfilePhoto`.
- Calls: `createCall`, `acceptCall`, `discardCall`. The call engine never starts.

Never answered, by design: `logOut`, `deleteAccount`, `registerDevice`, every login request after ready, payments,
gifts, Stars and Premium purchases, bots and inline queries, Business, collectibles, posting stories, call history,
message viewers and read dates, sponsored messages.

The pinned schema has 1,022 functions (`tdlib/td_api.tl`); the mock answers 87 of them. Every function has its entry in
the generated table (section 1), so a new function in a schema bump answers 501 until someone mocks it.

## 4. Build and run

### 4.1 Build

- `telegram_application("demo")` in `xmake.lua`, target `Telegram-demo`, output `build/demo/TelegramDemo.app`, executable
  `TelegramDemo`. It sits beside `Telegram` and `Telegram-harness`, and differs in these places:
  1. `packages` loses `tdlib` (`xmake.lua:620`), and `app.frameworks` takes the mock target instead of `tdlib`
     (`xmake.lua:628`). The real libtdjson is neither built nor bundled.
  2. A `library` target `tdjson-mock`, with basename `tdjson`, produces `libtdjson.dylib` with install name
     `@executable_path/Frameworks/libtdjson.dylib`.
  3. Identity: the bundle id `com.kern0x1b.telegram.demo` and the display name `Telegram DEMO` are `app.plist`
     overrides. The executable is `TelegramDemo` (`set_basename`, `xmake.lua:589`). The entitlements are the real ones
     with the identifier and keychain group changed, written by `tools/demo/generate.lua`. The real entitlements name
     `com.kern0x1b.telegram` as their keychain group, so the demo must not reuse them.
  4. Credentials: `demo/config/api_id.h` and `demo/config/tg_config.h` are checked-in placeholders. The demo target puts
     `demo/config` first on the include path, so `api_id.h` resolves there and the real header is never opened. The
     demo target also skips the check for `src/Resources/Config/tg_config.h`, so it builds on a machine without
     credentials.
  5. `TG_DEMO` is defined for this target only. The demo-only guards are `#ifdef TG_DEMO` branches (section 4.1, below).
  6. Media: `app.resources` adds `build/generated/demo/media`, so the generated images and TGS files sit at the bundle root.
  7. Source: `demo/app/*.m` (the shared refusal helper and the footer view) is added to this target only.
  8. The file set is `harness or demo` in `xmake.lua:593`, so `AppDelegate+DebugHarness.m` is compiled into the demo.
     The harness URL scheme in the demo is `telegramdemo://` (`src/App/TGDebugScheme.h`). The harness build keeps
     `telegramdev://`.
  9. URL types: `build/generated/demo/Info.plist` is `src/Resources/Info.plist` with `CFBundleURLTypes` replaced by one
     scheme, `telegramdemo`. `tools/demo/generate.lua` writes it, and `xmake.lua:625` selects it for this target. The
     demo registers no `telegram`, `tg` or `telegramdev` scheme, so a link or a harness URL meant for the real app
     never reaches the demo, and the demo never takes the real app's links.
- Isolation: a different bundle id gives a different sandbox (Documents, Caches), keychain group and
  `NSUserDefaults`. The mock never opens a database directory and ignores the encryption key the app passes.
- Marker: home-screen name "Telegram DEMO", TDLib `version` option `demo`, and a "DEMO" footer under the Settings
  root (`TGRootSettingsViewController`, `viewDidLoad`, `TGDemoFooterView`, 60 points, demo build only).
- Outward actions are refused in the demo build with one shared helper, `TGDemoRefuseOutwardAction()`
  (`demo/app/TGDemoSupport.m`). It shows an alert, "Not available in demo", and does nothing else. It is called at 11
  sites, all under `#ifdef TG_DEMO`:
  - `UIActivityViewController`, 4 sites in 4 files: `TGContactsViewController+Import` (invite link),
    `TGContactsViewController+ContactLink`, `TGInviteFriendsViewController` (fallback share), `TGStarsViewController+Taps`.
  - `MFMessageComposeViewController`, 1 site: `TGInviteFriendsViewController`, the invite composer, found through
    `NSClassFromString`. Its class lookup is also `#ifndef TG_DEMO`.
  - `openURL:`, 6 sites in 4 files: `TGStoriesViewController+Dismissal` (map), `TGProfileViewController+Table` (`tel:`
    and `facetime:`), `TGQRViewController` (scanned link), and three in `TGWebViewController` (open in Safari, link
    click, and the URL it is given).
  - Web views: `TGWebViewController` and `TGPaymentWebViewController` fail to load with
    `NSURLErrorNotConnectedToInternet` (commit 3).
  - Device contacts: the phonebook reports denied or empty (commit 3).
  The real build's code is not changed by any of these (section 7).
- The real app's compiled code is unchanged by commit 5 as well. The scheme is a macro, `TG_DEBUG_SCHEME`, in
  `src/App/TGDebugScheme.h`: in the harness build it expands to the same `@"telegramdev"` literal as before.
  Section 7 has the object-file proof.
- Size: the bundle is 41,600 KiB on disk (`du -sk` of `TelegramDemo.app`), of which the armv7 binary is 14.4 MB. The media are 31 files.

### 4.2 Install on the iPhone 4S (runbook, not run)

Scope: the iPhone 4S only (iOS 6.1.3, armv7). The coordinator deploys and takes the screenshots. No worker runs any of
these steps.

What lands on the device: `build/demo/TelegramDemo.app`, unpacked into `/var/stash/TelegramDemo/TelegramDemo.app`, with
a symlink `/Applications/TelegramDemo.app` pointing at it. Bundle id `com.kern0x1b.telegram.demo`, display name
"Telegram DEMO", executable `TelegramDemo`. Nothing is installed directly under `/Applications`.

Tools and claim. The phone is reached through revenant's device tool (`xmakew device`, see the `device-deploy` skill). Nothing here is written
into a tracked file: the address, the port and the password live in `device.iphone.env` in the project root, which git
ignores.

- `export REVENANT_PATH=<path to your revenant checkout>`
- `export REVENANT_DEVICE=iphone REVENANT_DEVICE_HOLDER=coordinator`
- Claim before any device step: `"$REVENANT_PATH/xmakew" device --minutes=30 claim`. Release at the end:
  `"$REVENANT_PATH/xmakew" device release`. A claim held by another name fails.
- Run a command on the phone, as root: `"$REVENANT_PATH/xmakew" device run '<command>'`. Trim long output on the Mac, for example with `| tail`.
- Copy one file to the phone: `"$REVENANT_PATH/xmakew" l "$REVENANT_PATH/frameworks/SwiftUI/tools/device.lua" copy LOCAL REMOTE`.
  Run it from the project root, where `device.iphone.env` lives.
  The copy takes one file, so the bundle travels as a tar archive, as revenant's own install does.
   This copies staging files only; files inside an installed `.app` are replaced only by
   `tools/device/swap_app_files.lua` (section 4.2), never by this command.

Mac side, once per build:

1. `"$REVENANT_PATH/xmakew" f -P . -p iphoneos -a armv7 -y` (only the first time in this worktree), then
   `"$REVENANT_PATH/xmakew" build -P . -y Telegram-demo`. The result is `build/demo/TelegramDemo.app`.
2. `plutil -p build/demo/TelegramDemo.app/Info.plist` must show `CFBundleIdentifier` `com.kern0x1b.telegram.demo`,
   `CFBundleDisplayName` `Telegram DEMO`, `CFBundleExecutable` `TelegramDemo`, and one URL scheme, `telegramdemo`.
3. `ldid -e build/demo/TelegramDemo.app/TelegramDemo` must show `application-identifier` and `keychain-access-groups`
   both naming `com.kern0x1b.telegram.demo`. The build signs with `build/generated/demo/entitlements.plist`. Re-sign only
   if this check fails: `ldid -S build/generated/demo/entitlements.plist build/demo/TelegramDemo.app/TelegramDemo`.
4. Note the commit: `git rev-parse --short HEAD`. The version directory below uses it.
5. Pack the bundle: `mkdir -p build/scratch/install && COPYFILE_DISABLE=1 tar czf build/scratch/install/TelegramDemo.tgz -C build/demo TelegramDemo.app`.
   `COPYFILE_DISABLE` stops macOS from adding `._` files, as revenant's install does.

Stopping the demo (before every update):

- `device run 'killall TelegramDemo'` (SIGTERM, so TDLib flushes its state). Then `device run 'sleep 3'`.
- `device run 'killall -9 TelegramDemo'` only if the demo still runs after that. Check on the
  screen. If you cannot tell, leave it and tell the owner.
- The real app is not touched: its process is `Telegram`, the demo's is `TelegramDemo`.
- Never `killall SpringBoard`, never `killall backboardd`, never `uicache -r`, and never `killall -9` as the first step.

First install (no `TelegramDemo` on the device yet):

1. Check that nothing is there: `device run 'ls -d /var/stash/TelegramDemo /Applications/TelegramDemo.app'` finds nothing.
2. Copy the archive: `"$REVENANT_PATH/xmakew" l "$REVENANT_PATH/frameworks/SwiftUI/tools/device.lua" copy build/scratch/install/TelegramDemo.tgz /var/tmp/TelegramDemo.tgz`
3. Unpack into the stash and link it:
   `device run 'mkdir -p /var/stash/TelegramDemo && cd /var/stash/TelegramDemo && tar xzf /var/tmp/TelegramDemo.tgz && rm /var/tmp/TelegramDemo.tgz && chmod -R 755 TelegramDemo.app && ln -s /var/stash/TelegramDemo/TelegramDemo.app /Applications/TelegramDemo.app'`
4. `device run "su mobile -c 'uicache -p /Applications/TelegramDemo.app'"`. Not `uicache -r`: it is a respring.
5. Check: `device run 'ls -l /Applications/TelegramDemo.app/TelegramDemo'` resolves, and the "Telegram DEMO" icon is on the home screen.
6. Launch by tapping the icon.

Update, binary only (the bundle's resources are unchanged; the scenario is compiled into the binary):

1. Stop the demo.
2. Claim the phone as above, then replace the executable through the registered symlink with the
   verified swap tool, never with `rm`/`scp` by hand:
   `"$REVENANT_PATH/xmakew" l -P . tools/device/swap_app_files.lua --backup-dir=<folder on Mac> /Applications/TelegramDemo.app/TelegramDemo=build/demo/TelegramDemo.app/TelegramDemo`
   It backs up the installed binary twice, compares the bytes, stages the new binary in the holder's
   scratch folder and only then removes and moves it onto a fresh inode, which the kernel needs for
   the new code signature. Keep the backup folder; pass `--intermediate --drop-backup` only for a
   backup of your own demo build, never for the owner's installed binary.
3. Launch by tapping the icon.

Update with resources changed (a media file or the bundle layout changed). Do not delete the registered bundle:
`device-deploy` says a deleted registration costs a lock. Use a new version directory:

1. Stop the demo.
2. Unpack the new archive into a new directory named for the commit (step 2 of first install, with the copy to
   `/var/tmp/TelegramDemo.tgz`), then:
   `device run 'mkdir -p /var/stash/TelegramDemo/<sha> && cd /var/stash/TelegramDemo/<sha> && tar xzf /var/tmp/TelegramDemo.tgz && rm /var/tmp/TelegramDemo.tgz && chmod -R 755 TelegramDemo.app'`
3. `device run 'rm /Applications/TelegramDemo.app'`. This removes the symlink only. No `-r`.
4. `device run 'ln -s /var/stash/TelegramDemo/<sha>/TelegramDemo.app /Applications/TelegramDemo.app'`
5. `device run "su mobile -c 'uicache -p /Applications/TelegramDemo.app'"`
6. Launch by tapping the icon. Keep the old version directory until the owner agrees to remove it.

This route is untested on a device. If the new icon does not launch, stop and tell the owner. Do not improvise a delete.

Ending a session: stop the demo, run `"$REVENANT_PATH/xmakew" device release`, and lock both devices. Say in the report
which commit is on the device. Removing the demo from a device is not in this runbook; it needs the owner's agreement.

After launch, the coordinator should see:

- Main list: 13 chats. Design Crit and Anna Kovacs are pinned at the top, and Chloe Park is marked unread.
- Archive: 1 chat, Old Carpool.
- Settings root: a "DEMO" footer under the last section.
- On the chat list, pin, unpin, archive, mark unread and mark-list-read now work (section 3.1). Reordering pinned chats,
  folder counts and search still answer 501: keep them out of screenshots (section 3.3).
- A share, invite, link or call-to-phone action shows "Not available in demo".

## 5. Size, language, time

- Mock: Objective-C in `demo/mock`, 298 lines in all: the index 157 (`tg_demo_index.m`), the session 76, the C ABI 34, and the headers 31.
  The query runtime is `tools/tdlib/fake/runtime/tg_demo_query.{h,m}`, 445 lines. Together they are 743 lines of hand-written ObjC.
  `NSJSONSerialization` parses and writes, so no JSON parser is hand-written. The store and the handler table are gone (stage 2).
- App side: `demo/app/` is 23 lines (the helper and the footer view). The guards are `#ifdef TG_DEMO` branches in 14
  source files besides the scheme header, the list in section 4.1. The scheme macro, `src/App/TGDebugScheme.h`, is 5 lines.
- Generator and composer: `tools/tdlib/fake/answers.lua` 700 (the responder and the contract cases), `tools/tdlib/fake/overlay.lua` 577,
  `tools/tdlib/fake/reader.lua` 32 (shared by both), `tools/demo/compose.lua` 1,106 (the scene composer; its literal data and TDLib
  shapes are JSON in `tools/demo/world/`), `tools/demo/generate.lua` 348 (its static C and plist text is in `tools/demo/templates/`),
  `tools/demo/typed.lua` 242, `tools/demo/faker.lua` 73, `tools/demo/media.lua` 95, and the checks `tools/demo/check.lua` 558
  (media, world and typed sections, one entry point). `request_table.lua`, `check_requests.lua`, `check_counts.lua`, `check_world.lua`,
  `check_typed.lua` and `mocked.lua` are gone. Hand-written Lua across these is 3,748 lines, over the 2,000 target and the ~2.3k accepted.
  The composer is longer than the 661 lines of scenario it writes. The gain is regeneration and determinism, not size.
- Tests: `tests/demo/tg_demo_tests.m` (165 lines: the C ABI and the builders), `tests/demo/tg_demo_contract_tests.m` (84
  lines: every mocked answer decodes, every other name answers 501), and `tests/demo/tg_demo_scenario_tests.m` (643 lines:
  scenario lines and mocked answers, decoded through the generated `TD*` classes with `objectWithJSON:error:`). A decode
  failure fails the case. The `update_replay` harness is not used.
- Scenario: 661 lines in 20 files, 502 of them messages.
- Commits, each with its gates and reported as a green tip, not merged: scaffold and 501 mock (`8a54822b`); startup,
  chat list, chat and sends (`a269631a`); profile, contacts, settings, files and stickers (`7ef02924`); the full
  scenario, the guards, the footer and the first README (`2ab0510f`); the rename, the chat-list actions, the runbook and
  the phase 5 design (commit 5).

## 6. Risks

1. Rendering cannot be checked here. The build and the host test show the protocol is right. They do not show the
   pixels. Screenshots need a device, so they stay with the coordinator.
2. Device contacts. Four files call `ABAddressBookCreateWithOptions`: `TGContactsViewController+PhonebookAccess`,
   `+Import`, `+Chrome` and `TGNewContactDataSource`. The chat's attachment picker
   (`TGChatViewController+AttachmentPickers`) opens the address-book people picker. In the demo they would read the
   owner's own contacts into the screenshots. Guarded in the demo build (commit 3): phonebook access reports denied or
   empty through the app's existing permission path. The real app's compiled code does not change.
3. Web views. `TGWebViewController` and `TGPaymentWebViewController` load any URL they are given. A DNS lookup
   leaves the device, so the demo build fails the load instead (commit 3).
4. Outward actions are guarded in the demo build (section 4.1): 11 sites, one shared helper, one visible refusal.
   Two residual points: the guard refuses the action on any tap, so the demo cannot show what a share sheet looks
   like; and a new outward path added to the app later will not be guarded unless someone adds it. The phase 5
   design had a binding layer to catch that; the layer was removed, so this needs a new check.
5. The first screens to show 501 are the ones without a scenario: Stars, Premium purchase, Payments, Calls, Bots,
   Business, Stories posting. A 501 in a load path shows the app's error state. The 404 path is the risky one: a wrong
   `loadChats` answer makes the app retry 12 times over about 36 s and show an empty list (`TGClient+ChatManagement.m:1255` and `1271-1282`).
   That is why the host test covers `loadChats`.
6. Audio and video. iOS 6 cannot play OGG/Opus, which is TDLib's voice format. The demo has no voice notes and no
   video. Video messages are not in the scenario.
7. Stickers. TGS is unverified on iOS 6. If the Lottie view fails, stickers show their placeholder, and that is a
   visible fault.
8. Coverage. 87 request names are answered. The gaps in section 3.3 answer 501. The rule is an explicit table, generated
   from the schema, so a missing request shows as a 501 and never as a silent default.
9. Name collisions: resolved in commit 5. The demo's executable is `TelegramDemo` and its scheme is `telegramdemo`, so
   `killall Telegram` and `telegramdev://` never reach the demo, and both apps can sit on one device (section 4.1,
   items 3, 8 and 9). The demo still compiles the harness commands, under its own scheme: a `telegramdemo://` URL
   runs them in the demo only.
10. Supergroup member counts (`member_count` 40, 58, 1200) do not match the sample member lists (6, 4, 1). The
    members screen shows the sample. Screenshots of the member list will look short.
11. Image provenance: nine images come from The Met. Their object pages returned HTTP 429 when `SOURCES.md` was written,
    so those entries rely on the Collection API field `isPublicDomain` and do not quote the page wording. Check them
    against the object pages before the demo leaves the project. Photo 4 shows tiny distant figures that cannot be
    identified at this size.

## 7. Status

- Commit 1 (`8a54822b`): target, generator, plist and entitlements, the 501 mock, and the host test.
- Commit 2 (`a269631a`): startup, chat list, chat, history and sends.
- Commit 3 (`7ef02924`): profile, contacts, settings, files, stickers, and the first guards.
- Commit 4 (`2ab0510f`): the full scenario (composer output, deterministic), the Settings DEMO footer, the outward
  guards, the Telegram-demo build for the phone, and the first README.
- Commit 5 (this commit): the demo executable `TelegramDemo` and the scheme `telegramdemo` (demo target only), four
  chat-list actions answered, the phone runbook rewritten for revenant's device tool, and the phase 5 design committed
  as `demo/phase5-design.md`.

Stage 0 (the demo mock generated from `tdlib/td_api.tl`), on branch `demogen`, in three commits:

- Request table (`demo-requests`): superseded by the generated responder (`tools/tdlib/fake/answers.lua`), and its check is removed.
- Typed answers (`demo-typed`): 1,011 `TGDemoTD_*` builders generated from the schema. The roots are the result types of
  the mocked functions and the constructors the mock sources name. The handlers and the store build their answers with
  them. A missing required value, or a value of another constructor, raises; a handler that raises answers 500 and
  queues no updates.
- Composer, faker and manifest (`demo-world`, `demo-counts`): the seeded faker and word lists, the scene composer,
  `MANIFEST.h` and `MANIFEST.m` generated at build time, and tests that read the manifest instead of literal counts.

Gates for each commit are in its commit message and in the report to the coordinator.

Not in commit 5, deferred:

- Reordering pinned chats, folder counts, search, stories and calls (section 3.3).
- Service messages, message entities and supergroup member lists that match their counts.
- Voice notes and video.
- Phase 5 (section 8).

## 8. Decisions and open items

Owner-approved (earlier commits and the coordinator's decisions):

- The guards exist only in the demo build, behind `TG_DEMO`. The real app's compiled code is unchanged. The proof for the
  real app is the `Telegram-harness` build, whose object files are compared before and after the change (section 7).
- The DEMO footer is demo-only, placed under the last section of the Settings root, with no new screen.
- Outward actions are refused in the demo with one shared helper and an explicit alert (section 4.1).
- Stories and login screens are out of v1. The demo starts authorized; stories answer empty.
- Media: no voice notes or video in v1. Stickers are TGS. Avatars and photos are real public-domain or CC0 images, listed
  in `demo/media/SOURCES.md`.
- The scenario is generated by `tools/demo/compose.lua`, not written by hand. The composer's seed is fixed.
- Commit 5 (coordinator's decision): the demo target gets its own executable (`TelegramDemo`) and URL scheme
  (`telegramdemo`), and the harness commands run under that scheme in the demo. The real app stays byte-identical.

Open, for the owner:

1. Phase 5 (the mock generated from the schema and the screen specs). The design is in `demo/phase5-design.md`. It is
   not built, and it has no go yet: it rested on the binding layer, which was removed (`uigen/docs/design.md` section 16). It is not
   record-and-replay of real traffic.
