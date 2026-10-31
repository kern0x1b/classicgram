# Demo mode

Status: design only. Nothing is built; the build waits for the owner's go.

Goal: show every screen with fictional data, and take screenshots, without the real account.
A second app target, `Telegram-demo`, runs the unchanged app code against a mock library that
replaces `libtdjson`. The mock answers the TDLib JSON protocol from scenario data and keeps every
change in memory. It opens no sockets, reads no database and no credential.

## 1. Interface

The app dlopens `Frameworks/libtdjson.dylib` and resolves these symbols (`src/TDLibClient/TGClient.m`,
`start`, lines 199-233). The mock exports the same names with the same signatures.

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
timeout would look like a network fault, which is the wrong message. The dispatch table is an explicit list. No
request falls through to a default answer.

## 2. Scenario data

Location: `demo/scenario/`. Every file is JSON or JSONL, one complete TDLib object per line. Nothing is hand-coded
in the mock. A request's canned answer is the scenario object whose `@type` the dispatch table names: `getStorageStatistics`
answers with the `storageStatistics` object in `settings.jsonl`.

- `users.jsonl`: the signed-in account (`+1 555-0100`, username `demo_me`), about 12 contacts, a bot, and a
  deleted account. Names are invented. Phone numbers are in `+1 555-01xx`, the NANP block reserved for fiction.
  Usernames are `demo_*`.
- `chats.jsonl`, `basic_groups.jsonl`, `supergroups.jsonl`, `full_info.jsonl`: about 15 chats: 6 private, 3 basic
  groups, 2 supergroups, 1 channel, Saved Messages, and 1 archived chat. Two are pinned. Unread counts run 0 to 12.
  One is muted, one is marked unread. A folder "Work" holds 4 of them.
- `messages/<chat_id>.jsonl`: 20 to 50 messages per chat. They include formatted text with entities, replies,
  forwards, reactions, a poll with votes, a photo, a voice note, a file, a sticker, a link preview, and service
  lines (joined, renamed). Messages span several days, so date dividers appear.
- `options.jsonl`, `sessions.jsonl` (the current session and two others), `settings.jsonl` (notification scopes,
  privacy rules, account TTL, autosave, auto-download presets, storage statistics, no password, not Premium,
  no proxies), `stickers.jsonl`.
- Media come from `tools/demo/generate.lua` at build time. No binary is committed. The images are initials on
  gradients and abstract shapes, written as stored-deflate PNG. Stickers are TGS: a gzip stored stream around a
  small Lottie JSON. The app renders TGS through `TGLottieView`. WebP would need an encoder, which we do not have.
  Voice notes are a generated silent MP3. No photograph and no third-party artwork is used anywhere.

Validation: `tools/tdlib/fixtures.lua --check` runs over `demo/scenario/**` as well. It checks constructor names,
unknown fields and missing fields against the pinned `td_api.tl`. Its `--fill` mode writes zero values into missing
fields, so the demo never runs it. Field types are checked by the app's own strict decoder in the host test (section 5).

## 3. Behaviour

Startup, in the order the app sends it (`TGClient+UpdateHandling.m`, `TGClient+ChatManagement.m`):

| App request | Mock |
|---|---|
| `getAuthorizationState` (spawn) | `authorizationStateWaitTdlibParameters` until `setTdlibParameters`, then `Ready`. |
| `setTdlibParameters` | `ok`. Ignores `api_id`, `api_hash`, `database_directory`, `files_directory` and the encryption key. Queues `updateOption` (`my_id`, `version` = `demo`, `unix_time`), `updateConnectionState` ready, `updateAuthorizationState` ready. |
| `setOption` `localization_target` | `ok`, kept in state. |
| `getMe` | The account from `users.jsonl`. |
| `loadChats` main, then archive | Each call announces the next chats of that list (`updateNewChat`, `updateChatPosition`) and answers `ok`. When the list is exhausted it answers 404 `Not Found`. The app treats that 404 as its end-of-list signal (`TGClient+ChatManagement.m:1242`). |
| `getScopeNotificationSettings` (3 scopes) | From `settings.jsonl`. |
| `getAutosaveSettings`, `optimizeStorage` (cache policy, when due) | From `settings.jsonl`; `optimizeStorage` answers `ok` and touches no file. |
| `getOption` for the names the app reads (`language_pack_id`, `animation_search_bot_username`, `premium_expiration_date`, `poll_answer_count_max`, and the others) | From `options.jsonl`. Any other name is 501. |
| `close` (on background) | `ok`, then `updateAuthorizationState` closed. The state is kept. |

Per screen. The names are checked against the pinned `td_api.tl`. "State" means in memory: a relaunch resets to the scenario.

| Screen | Requests answered | Mock behaviour |
|---|---|---|
| Chat list | `getChats`, `getChat`, `readChatList`, `toggleChatIsPinned`, `setPinnedChats`, `addChatToList`, `toggleChatIsMarkedAsUnread`, `getChatFolder`, `getChatFolderChatCount` | Positions come from state. Pin, archive and read change state and emit `updateChatPosition` or `updateChatReadInbox`. |
| Search | `searchChats`, `searchRecentlyFoundChats`, `searchPublicChats`, `searchContacts` | Local match over the scenario. The public directory is empty by scenario, since the demo has no network. |
| Chat | `openChat`, `closeChat`, `getChatHistory`, `viewMessages`, `sendMessage`, `sendMessageAlbum`, `sendChatAction`, `getMessage`, `getMessageThreadHistory`, `getSavedMessagesTopicHistory` | History is newest first, with TDLib's `from_message_id`, `offset` and `limit` slicing. A send appends to state, answers a pending message, then `updateMessageSendSucceeded`. `sendChatAction` answers `ok` and records nothing. |
| Chat actions | `editMessageText`, `deleteMessages`, `forwardMessages`, `addMessageReaction`, `removeMessageReaction`, `setPollAnswer`, `pinChatMessage`, `unpinChatMessage`, `getChatPinnedMessage`, `getMessageLink`, `getMessageAvailableReactions`, `searchChatMessages`, `getChatSparseMessagePositions`, `getChatMessageCalendar`, `getChatMessageByDate` | State changes, each with its update: `updateMessageContent`, `updateMessageEdited`, `updateDeleteMessages`, `updateMessageInteractionInfo`, `updatePoll`, `updateMessageIsPinned`. A message link is a string under a fictional `t.me/demo_*` name. |
| Profile, group, channel | `getUser`, `getUserFullInfo`, `getUserProfilePhotos`, `getSupergroup`, `getSupergroupFullInfo`, `getBasicGroupFullInfo`, `getSupergroupMembers`, `getChatMember`, `getChatAdministrators`, `getChatInviteLinks` | From the scenario. `getChatStatistics` and `getStatisticalGraph` are 501 in v1. |
| Contacts | `getContacts`, `createPrivateChat`, `searchUserByPhoneNumber`, `checkChatUsername`, `importContacts` | From the scenario. `importContacts` is always 501, so device contacts never reach the mock. |
| Settings | `getActiveSessions`, `terminateSession`, `setName`, `setBio`, `setUsername`, `setProfilePhoto`, `getAccountTtl`, `setAccountTtl`, `getUserPrivacySettingRules`, `setUserPrivacySettingRules`, `getBlockedMessageSenders`, `getPasswordState`, `getStorageStatistics`, `getNetworkStatistics`, `getAutoDownloadSettingsPresets`, `getPremiumState`, `getCountryCode`, `getProxies` | Reads come from the scenario. Writes change state and emit the matching update. |
| Files | `getFile`, `downloadFile`, `cancelDownloadFile` | Each file is complete and points at a file in the bundle's media directory. |
| Stickers, GIFs | `getInstalledStickerSets`, `getRecentStickers`, `getFavoriteStickers`, `getSavedAnimations`, `getGreetingStickers` | Sets from `stickers.jsonl`. |
| Stories | `loadActiveStories`, `getChatActiveStories` | Empty by scenario. The stories row stays hidden. |
| Calls | `createCall`, `acceptCall`, `discardCall` | 501. The call engine never starts. |

Explicit 501, never answered: `logOut`, `deleteAccount`, `registerDevice`, every login request after ready,
payments, gifts, Stars and Premium purchases, bots and inline queries, Business, collectibles, posting stories,
call history, message viewers and read dates, and sponsored messages (never implemented, per `AGENTS.md`). Ninety
functions are answered. The app references 630 of the 1,022 functions in the pinned schema, by name.

Stateful: sends, edits, deletes, forwards, reactions, poll votes, pins, read marks, profile edits, session terminations
and setting changes. All of it is in memory. The mock writes no file.

## 4. Build and run

- `telegram_application("demo")` in `xmake.lua`, target `Telegram-demo`, output `build/demo/Telegram.app`. It sits beside
  `Telegram` and `Telegram-harness`, and differs in five places:
  1. `packages` loses `tdlib` (`xmake.lua:525`), and `app.frameworks` takes the mock target instead of `tdlib`
     (`xmake.lua:599`). The real libtdjson is neither built nor bundled.
  2. A `library` target `tdjson-mock`, with basename `tdjson`, produces `libtdjson.dylib` with install name `@rpath/libtdjson.dylib`.
  3. Identity: the bundle id `com.kern0x1b.telegram.demo` and the display name `Telegram DEMO` are `app.plist` overrides.
     The entitlements are the real ones with the identifier and keychain group changed, written by
     `tools/demo/generate.lua`. The real entitlements name `com.kern0x1b.telegram` as their keychain group, so the
     demo must not reuse them.
  4. Credentials: `demo/config/api_id.h` and `demo/config/tg_config.h` are checked-in placeholders. The demo target puts
     `demo/config` first on the include path, so `api_id.h` resolves there and the real header is never opened. The demo
     target also skips the check for `src/Resources/Config/tg_config.h`, so it builds on a machine without credentials.
  5. `TG_DEMO` is defined for this target only. The app's demo-only guards (section 6) are `#ifdef TG_DEMO` branches.
- Isolation: a different bundle id gives a different sandbox (Documents, Caches), keychain group and
  `NSUserDefaults`. The mock never opens a database directory and ignores the encryption key the app passes.
- Marker: home-screen name "Telegram DEMO", TDLib `version` option `demo`. Optionally, one line in the Settings screen
  shows "DEMO, fictional data". That is an app change and needs the owner's OK.
- Install on a device with the `device-deploy` skill, using the demo bundle id. I do not touch the device.
- Gates as usual: host-tests, `Telegram-harness`, `check`, plus `Telegram-demo`.

## 5. Size, language, time

- Mock: Objective-C, about 550 lines: the C ABI about 60, JSON and state about 200, the handler table about 300.
  `NSJSONSerialization` parses and writes, so no JSON parser is hand-written.
- Generator: Lua, about 250 lines: scenario validation, embedding the JSONL as literals (the pattern of
  `tests/update_replay/fixtures.lua`), PNG, TGS and MP3 writers, and the plist and entitlements.
- Host test: about 150 lines, on the `tests/update_replay` harness. Each scenario update goes through
  `TGClient`'s update route, and each mocked answer goes through its typed decoder. Any `TGDecodeFault` fails the test.
- Scenario: about 1,000 JSONL lines, about 500 of them messages, about 1 KB each.
- Commits, each with its gates and reported as a green tip, not merged:
  1. Target, generator, plist and entitlements, a mock that answers 501 to everything, and the host test.
  2. Startup, chat list, chat, history and sends.
  3. Profile, contacts, settings, files, stickers.
  4. The full scenario, then a walk through every screen with the logs open.
- Estimate: about four working sessions. Most of it is scenario writing and the handler tests.

## 6. Risks

1. Rendering cannot be checked here. The build and the host test show the protocol is right. They do not show the pixels.
   Screenshots need a device, so they stay with the owner or a device worker.
2. Device contacts. Four files call `ABAddressBookCreateWithOptions`: `TGContactsViewController+PhonebookAccess`,
   `+Import`, `+Chrome` and `TGNewContactDataSource`. The chat's attachment picker
   (`TGChatViewController+AttachmentPickers`) opens the address-book people picker. In the demo they would read the
   owner's own contacts into the screenshots. Decided by the owner: a compile-time guard (`#ifdef TG_DEMO`) only in the
   demo build. Phonebook access reports denied or empty through the app's existing permission path. The real app's
   compiled code does not change.
3. Web views. `TGWebViewController` loads any URL it is given (`loadRequest`). `TGPaymentWebViewController` does the same
   for payment pages. A demo link must not load. The scenario uses reserved hosts, but a DNS lookup still leaves the device, so the guard is
   required, not just the data. Decided by the owner: the same `TG_DEMO` guard, under which the web views refuse to load
   and show the app's normal failed state.
4. User-initiated outward paths, not through TDLib: `UIActivityViewController` (4 files) and `MFMessageComposeViewController`
   (1 file). They act only on the user's tap. The demo runbook says: do not send from them. No code change.
5. The first screens to show 501 are the ones without a scenario: Stars, Premium purchase, Payments, Calls, Bots, Business,
   Stories posting. A 501 in a load path shows the app's error state. The 404 path is the risky one: a wrong `loadChats`
   answer makes the app retry 12 times over about 36 s and show an empty list (`TGClient+ChatManagement.m:1270-1280`).
   That is why the host test covers `loadChats`.
6. Audio and video. iOS 6 cannot play OGG/Opus, which is TDLib's voice format. The demo uses generated MP3, and only
   a device run can confirm playback. Video messages show their thumbnail, with no playback.
7. Stickers. TGS is unverified on iOS 6. If the Lottie view fails, stickers show their placeholder, and that is a visible fault.
8. Coverage. The demo answers 90 of the 630 functions the app references. The rest are explicit 501s, by design.

## Decisions (owner, approved)

- The two guards (items 2 and 3) exist only in the demo build, behind `TG_DEMO`. The real app's behaviour is unchanged;
  the proof is the harness build, whose object files are compared before and after the change.
- A "DEMO" line in Settings, also demo-only.
- Stories and login screens are out of v1. The demo starts authorized; stories answer empty or 501.
- Outward paths (`UIActivityViewController`, `MFMessageComposeViewController`): guarded in the demo build with the same
  explicit refusal if that is cheap, otherwise kept in the runbook.
- Media: the choice of what plays on iOS 6 is recorded here when commit 3 is built. Voice notes may be left out of the
  scenario if they cannot be played.
- Commit order: scaffold and 501 mock; startup, chat list, chat and sends; profile, contacts, settings, files and
  stickers; the full scenario and a walk-through. Each commit passes the gates, is reported, and is not merged.
