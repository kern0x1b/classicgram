# Demo mode

Status: commit 4 is the full scenario. It adds 14 chats and 431 messages, the Settings DEMO footer, the
outward-action guards, and this README's final state. Section 4.2 is the phone install runbook. It is written here
and has not been run on a device: the coordinator deploys. Phase 5 (generating the mock from the schema and the
screen specs) is designed, not built, and waits for the owner's go (section 8).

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
timeout would look like a network fault, which is the wrong message. The dispatch table is an explicit list of 73
request names (`demo/mock/tg_demo_handlers.m`). No request falls through to a default answer.

## 2. Scenario data

Location: `demo/scenario/`, 19 JSONL files, 544 lines, one TDLib object per line. Everything in it is fictional:
names, usernames (`demo_*`), and phone numbers in `+1 555-01xx`, the block reserved for fiction. No photograph and no
third-party artwork is used.

`tools/demo/compose.lua` writes the scenario from a fixed seed (20261101) and a fixed clock. Run it with
`xmake lua tools/demo/compose.lua` from the worktree root. Two runs give identical bytes (checked with `diff -r`). The
committed files are its output; nobody edits them by hand. The composer emits every object's keys in sorted order,
because Lua's table order changes from one process to the next.

`tools/demo/generate.lua` checks every line against the pinned `td_api.tl` at build time: constructor names, unknown
fields, field types, and int64 values written as decimal strings. It fills every omitted primitive, string, bool and
vector field. Object-typed fields that are left out stay absent, which the app's decoder accepts at depth 0. The mock
holds no canned data: a handler answers with the scenario object of the type it names.

| File | Lines | Content |
|---|---|---|
| `users.jsonl` | 12 | The signed-in account (`+1 555-0100`, `demo_me`) and 11 contacts, all regular users. Three are online. |
| `chats.jsonl` | 14 | 6 private contacts, Saved Messages, 4 basic groups, 2 supergroups and 1 channel (Morning Brief). |
| `folders.jsonl` | 2 | Two chat folders. "Work" holds Dmitri Sorokin, Elena Ruiz, Design Crit and Morning Brief. |
| `groups.jsonl` | 14 | Basic group, supergroup and full-info objects for the seven groups. |
| `group_<id>.jsonl` | 1 to 6 each | Member lists for the seven groups. |
| `messages.jsonl` | 431 | Every message, with its `chat_id`. |
| `profile.jsonl` | 12 | Full info for the 12 users. |
| `account.jsonl` | 11 | Three sessions (iPhone, iPad, Mac), account TTL, privacy rule for status, password state, network statistics, auto-download presets, Premium state, country code, proxies. |
| `settings.jsonl` | 5 | Three notification scopes, autosave settings, storage statistics. |
| `options.jsonl` | 11 | TDLib options, among them `my_id` and `version` = `demo`. |
| `stickers.jsonl` | 1 | One regular set of three TGS stickers. |
| `reactions.jsonl` | 1 | The five reactions the picker offers. |
| `typing.jsonl` | 1 | Anna Kovacs is typing. The mock sends it when her chat opens. |

Chats and unread state:

- Pinned, at the top of the main list: Design Crit and Anna Kovacs.
- Archive: Old Carpool (1 chat).
- Marked as unread: Chloe Park, with 4 unread messages.
- Unread counts run from 0 to 11.

Messages (431 in 14 chats, 21 to 46 per chat, over 5 days):

- 383 text messages, 16 of them with a link preview.
- 23 photos, 14 stickers, 9 files, 2 polls.
- 47 replies, 16 forwards, 120 messages with reactions, 12 edited, 3 pinned.
- No service messages (joined, renamed). No formatted entities: all text is plain.

Groups: the three supergroups have `member_count` 40, 58 and 1200, and their sample member lists hold 6, 4 and 1 lines.
The four basic groups' counts match their lists (6, 4, 5 and 3). The members screen shows the sample; the count line
shows the count.

Media come from `tools/demo/media.lua`, through `tools/demo/generate.lua`, at build time. No binary is committed.
The 31 files in `build/generated/demo/media` are:

- 12 avatars and 7 group avatars: 160 by 160 PNG gradients with a lighter circle, no text.
- 8 photos: 320 by 240 PNG gradients, the attachments in the photo messages.
- 3 stickers: TGS, a gzip stored stream around a small Lottie JSON. The app renders TGS through `TGLottieView`.
- 1 file: `itinerary.txt`, the document attachment.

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
| `loadChats` main, then archive | Each call announces the next chats of that list (`updateNewChat`, `updateChatPosition`, and the group objects before them) and answers `ok`. When the list is exhausted it answers 404 `Not Found`. The app treats that 404 as its end-of-list signal (`TGClient+ChatManagement.m:1242`). |
| `getScopeNotificationSettings` (3 scopes) | From the `updateScopeNotificationSettings` lines of `settings.jsonl`, keyed by scope. |
| `getAutosaveSettings`, `optimizeStorage` (cache policy, when due) | From `settings.jsonl`. `optimizeStorage` answers the `storageStatistics` object and touches no file. |
| `getOption` | From `options.jsonl`. Any other name is 501. |
| `close` (on background) | `ok`, then `updateAuthorizationState` closed. The state is kept. |

### 3.1 Per screen

"State" means in memory: a relaunch resets to the scenario. Names are the pinned `td_api.tl` names.

| Screen | Requests answered | Mock behaviour |
|---|---|---|
| Chat list | `getChats`, `getChat`, `getChatFolder` | Positions come from state, pinned first. Pin, archive, read and mark-unread are not mocked (3.3). |
| Search | `searchMessages` | Local match over the scenario text. Chat, contact, public and recent searches are not mocked (3.3). |
| Chat | `openChat`, `closeChat`, `getChatHistory`, `viewMessages`, `getMessage`, `getChatMessageByDate`, `sendMessage`, `sendChatAction` | History is newest first, with `from_message_id`, `offset` and `limit` slicing. A send appends to state as pending, then as sent (section 3.2). `viewMessages` clears the unread count. `sendChatAction` answers `ok` and records nothing. `openChat` sends the typing update of that chat, if the scenario has one. |
| Message actions | `editMessageText`, `deleteMessages`, `forwardMessages`, `addMessageReaction`, `setPollAnswer`, `pinChatMessage`, `unpinChatMessage`, `unpinAllChatMessages`, `getChatPinnedMessage`, `getMessageAvailableReactions`, `searchChatMessages` | Each change emits its update: `updateMessageContent`, `updateMessageEdited`, `updateDeleteMessages`, `updateMessageInteractionInfo`, `updatePoll`, `updateMessageIsPinned`, `updateChatLastMessage`. Edits apply to the account's own text messages only. A poll vote recounts the options. |
| Profile, group, channel | `getUser`, `getUserFullInfo`, `getUserProfilePhotos`, `getBasicGroup`, `getBasicGroupFullInfo`, `getSupergroup`, `getSupergroupFullInfo`, `getSupergroupMembers`, `getChatMember`, `getChatAdministrators` | From the scenario. |
| Contacts | `getContacts`, `createPrivateChat`, `searchUserByPhoneNumber`, `checkChatUsername` | From the scenario. `importContacts` is not mocked, so device contacts never reach the mock. |
| Settings | `getActiveSessions`, `terminateSession`, `setName`, `setBio`, `setUsername`, `getAccountTtl`, `setAccountTtl`, `getUserPrivacySettingRules`, `setUserPrivacySettingRules`, `getBlockedMessageSenders`, `getPasswordState`, `getStorageStatistics`, `getNetworkStatistics`, `getAutoDownloadSettingsPresets`, `getPremiumState`, `getCountryCode`, `getProxies` | Reads come from the scenario. Writes change state and emit the matching update. |
| Files | `getFile`, `downloadFile`, `cancelDownloadFile` | Each file is complete. Its local path is the file in the bundle root (`app.resources` flattens `build/generated/demo/media`), and its size is read from that file. An unknown id answers 404. |
| Stickers, GIFs | `getInstalledStickerSets`, `getRecentStickers`, `getFavoriteStickers`, `getSavedAnimations`, `getGreetingStickers` | The regular set from `stickers.jsonl`. The recent, favourite, saved and greeting lists are empty by scenario. |
| Stories | `getChatActiveStories` | Empty, so the stories row stays hidden. `loadActiveStories` is not mocked. |
| Settings footer | none | Demo build only: a "DEMO" footer under the Settings root (section 4.1). |

The mock answers 73 request names in total (commit 3 had 51, commit 4 adds 22).

### 3.2 Send and read rules

A send copies the chat's newest message, removes the object-typed reply, forward, interaction, markup, sending and
scheduling keys, and gives the copy the next id (newest id + 1048576, TDLib's id step). It is announced as pending
(`updateNewMessage`) before the answer. The confirmation (`updateMessageSendSucceeded`) and the new last message
(`updateChatLastMessage`) follow the answer. Pending and final messages share one id, since the mock has no temporary
ids. The chat moves to the top of the main list. `viewMessages` sets the unread count to zero and emits
`updateChatReadInbox`.

Stateful, in memory only: sends, edits, deletes, forwards, reactions, poll votes, pins, chat read marks, profile edits,
session terminations and setting changes. The mock writes no file.

### 3.3 Not mocked: 501 by design or by gap

These requests answer 501 and the app shows its error state. Names are the TD classes the app uses (grep `TD<Name>`).

Gaps, which a screen can reach in the demo:

- Chat list: `readChatList`, `toggleChatIsPinned`, `setPinnedChats`, `addChatToList`, `toggleChatIsMarkedAsUnread`,
  `getChatFolderChatCount`. Pin, archive, read and mark-unread on the chat list show an error. Do not use them in
  screenshots.
- Search: `searchChats`, `searchContacts`, `searchPublicChats`, `searchRecentlyFoundChats`.
- Chat: `sendMessageAlbum`, `getMessageThreadHistory`, `getSavedMessagesTopicHistory`, `getMessageLink`,
  `getChatSparseMessagePositions`, `getChatMessageCalendar`.
- Groups and contacts: `getChatInviteLinks`, `getChatStatistics`, `getStatisticalGraph`, `importContacts`.
- Stories: `loadActiveStories`. Profile: `setProfilePhoto`.
- Calls: `createCall`, `acceptCall`, `discardCall`. The call engine never starts.

Never answered, by design: `logOut`, `deleteAccount`, `registerDevice`, every login request after ready, payments,
gifts, Stars and Premium purchases, bots and inline queries, Business, collectibles, posting stories, call history,
message viewers and read dates, sponsored messages.

The pinned schema has 1,022 functions. The app references 630 of them by name (measured in commit 3; the schema and the
app have not changed since). Phase 5 would generate the full table instead of listing it by hand.

## 4. Build and run

### 4.1 Build

- `telegram_application("demo")` in `xmake.lua`, target `Telegram-demo`, output `build/demo/Telegram.app`. It sits
  beside `Telegram` and `Telegram-harness`, and differs in these places:
  1. `packages` loses `tdlib` (`xmake.lua:525`), and `app.frameworks` takes the mock target instead of `tdlib`
     (`xmake.lua:599`). The real libtdjson is neither built nor bundled.
  2. A `library` target `tdjson-mock`, with basename `tdjson`, produces `libtdjson.dylib` with install name
     `@rpath/libtdjson.dylib`.
  3. Identity: the bundle id `com.kern0x1b.telegram.demo` and the display name `Telegram DEMO` are `app.plist`
     overrides. The entitlements are the real ones with the identifier and keychain group changed, written by
     `tools/demo/generate.lua`. The real entitlements name `com.kern0x1b.telegram` as their keychain group, so the
     demo must not reuse them.
  4. Credentials: `demo/config/api_id.h` and `demo/config/tg_config.h` are checked-in placeholders. The demo target puts
     `demo/config` first on the include path, so `api_id.h` resolves there and the real header is never opened. The
     demo target also skips the check for `src/Resources/Config/tg_config.h`, so it builds on a machine without
     credentials.
  5. `TG_DEMO` is defined for this target only. The demo-only guards are `#ifdef TG_DEMO` branches (section 4.1, below).
  6. Media: `app.resources` adds `build/generated/demo/media`, so the generated images and TGS files sit at the bundle root.
  7. Source: `demo/app/*.m` (the shared refusal helper and the footer view) is added to this target only.
  8. The file set is `harness or demo` in `xmake.lua:593`, so `AppDelegate+DebugHarness.m` is compiled into the demo.
     The `telegramdev://` harness commands are live in the demo build (section 6, item 9).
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
- Size: the bundle is 43 MB, of which the armv7 binary is 14.4 MB. The media are 31 files.

### 4.2 Install on the iPhone 4S (runbook, not run)

Scope: the iPhone 4S only (iOS 6.1.3, armv7). The iPad is not in this runbook. The coordinator deploys and takes the
screenshots; no worker touches a device.

What lands on the device: `build/demo/Telegram.app`, copied as `/var/stash/TelegramDEMO/TelegramDEMO.app`, with a
symlink `/Applications/TelegramDEMO.app` pointing at it. Bundle id `com.kern0x1b.telegram.demo`, display name
"Telegram DEMO", executable `Telegram`. Nothing is installed directly under `/Applications`.

Before any device step:

- `TG_DEVICE` (the device address) and `TG_DEVICE_PASSWORD` are exported in the shell. They are not in this repository.
  Do not echo them or write them to a file. If the address has changed, find it with the scan in the `device-deploy`
  skill.
- `sshpass` is not installed on this Mac (`which sshpass` finds nothing), and the `device-deploy` skill uses it. Install
  it before the first device step.
- Write the legacy ssh flags inline in each command, as `device-deploy` requires:

  ```
  sshpass -p "$TG_DEVICE_PASSWORD" ssh -o StrictHostKeyChecking=no -o ConnectTimeout=5 \
    -o HostKeyAlgorithms=+ssh-rsa -o PubkeyAcceptedAlgorithms=+ssh-rsa \
    -o KexAlgorithms=+diffie-hellman-group1-sha1,diffie-hellman-group14-sha1 \
    -o Ciphers=+aes128-cbc,3des-cbc \
    root@"$TG_DEVICE" '<command>'
  ```

  `scp -r` takes the same `-o` flags. If the client uses SFTP and the device refuses it, add `-O` (the legacy protocol).
  The first run decides this; it has not been tried on the device.

Mac side, once per build:

1. `export REVENANT_PATH=/Users/alexanderhavrysh/Git/projects/ios/revenant`
   `"$REVENANT_PATH/xmakew" f -P . -p iphoneos -a armv7 -y` (only the first time in this worktree), then
   `"$REVENANT_PATH/xmakew" build -P . -y Telegram-demo`. The result is `build/demo/Telegram.app`.
2. `plutil -p build/demo/Telegram.app/Info.plist` must show `CFBundleIdentifier` `com.kern0x1b.telegram.demo` and
   `CFBundleDisplayName` `Telegram DEMO`.
3. `ldid -e build/demo/Telegram.app/Telegram` must show `application-identifier` and `keychain-access-groups` both
   naming `com.kern0x1b.telegram.demo`. Only if it does not, re-sign before the copy with
   `ldid -S build/generated/demo/entitlements.plist build/demo/Telegram.app/Telegram`. The build already signs with
   these entitlements, so this should not be needed.
4. Note the commit: `git rev-parse --short HEAD`. The version directory below uses it.

First install (no `TelegramDEMO` on the device yet):

1. `mkdir -p /var/stash/TelegramDEMO`
2. Copy the bundle: `scp -r build/demo/Telegram.app root@"$TG_DEVICE":/var/stash/TelegramDEMO/TelegramDEMO.app`
3. `ln -s /var/stash/TelegramDEMO/TelegramDEMO.app /Applications/TelegramDEMO.app`
4. `su mobile -c 'uicache -p /Applications/TelegramDEMO.app'`. Do not use `uicache -r`: it is a respring.
5. Check: `ls -l /Applications/TelegramDEMO.app/Telegram` resolves, and the "Telegram DEMO" icon is on the home screen.
6. Launch by tapping the icon. Do not launch it with `uiopen telegramdev://...` (section 6, item 9).

Update, binary only (the bundle's media are unchanged; the scenario is compiled into the binary):

1. Stop the demo (see "Stopping" below).
2. `rm -f /var/stash/TelegramDEMO/TelegramDEMO.app/Telegram`. Remove the file first, so the copy gets a new inode. Never
   overwrite a Mach-O in place: the kernel caches its signature against the inode.
3. Copy the binary: `scp build/demo/Telegram.app/Telegram root@"$TG_DEVICE":/var/stash/TelegramDEMO/TelegramDEMO.app/Telegram`
4. Launch by tapping the icon.

Update with resources changed (a media file or the bundle layout changed). Do not delete the registered bundle:
`device-deploy` says a deleted registration costs a lock. Use a new version directory instead:

1. Stop the demo.
2. `mkdir -p /var/stash/TelegramDEMO/<sha>`, then `scp -r build/demo/Telegram.app root@"$TG_DEVICE":/var/stash/TelegramDEMO/<sha>/TelegramDEMO.app`
3. `rm /Applications/TelegramDEMO.app`. This removes the symlink only. No `-r`.
4. `ln -s /var/stash/TelegramDEMO/<sha>/TelegramDEMO.app /Applications/TelegramDEMO.app`
5. `su mobile -c 'uicache -p /Applications/TelegramDEMO.app'`
6. Launch by tapping the icon. Keep the old version directory until the owner agrees to remove it.

This route is untested on a device. If the new icon does not launch, stop and tell the owner. Do not improvise a delete.

Stopping:

- `killall Telegram` (SIGTERM, so TDLib flushes its state), `sleep 3`, then `killall -9 Telegram` only if it is still
  running.
- The demo's process is named `Telegram`, the same as the real app. `killall Telegram` stops the real app too if it is
  running. Run it only when the real app is not running, or with the owner's agreement.
- Never `killall SpringBoard`, never `killall backboardd`, and never `uicache -r`.

After launch, check what the coordinator should see:

- Main chat list: 13 chats. Design Crit and Anna Kovacs are pinned at the top. Chloe Park is marked unread.
- Archive: 1 chat, Old Carpool.
- Settings root: a "DEMO" footer under the last section.
- Tapping pin, archive, read or mark-unread on the chat list gives an error (section 3.3). Leave those out of screenshots.
- A tap on share, invite, a link or a call-to-phone action shows "Not available in demo".

Ending a session: stop the demo as above, and lock both devices. Say in the report which commit is on the device.
Removing the demo from a device is not in this runbook; it needs the owner's agreement.

## 5. Size, language, time

- Mock: Objective-C, 1,335 lines in `demo/mock`: the store 744, the handler table 396, the session 79, the C ABI 35,
  and the headers 81. `NSJSONSerialization` parses and writes, so no JSON parser is hand-written.
- App side: `demo/app/` is 23 lines (the helper and the footer view). The guards are `#ifdef TG_DEMO` branches in 14
  source files, the list in section 6.
- Generator and composer: `tools/demo/compose.lua` 640 lines, `tools/demo/generate.lua` 194, `tools/demo/media.lua` 180.
  The composer is longer than the 544 lines of scenario it writes. The gain is regeneration and determinism, not
  size.
- Tests: `tests/demo/tg_demo_tests.m` (101 lines: the C ABI) and `tests/demo/tg_demo_scenario_tests.m` (414 lines:
  scenario lines and mocked answers, decoded through the generated `TD*` classes with `objectWithJSON:error:`). A decode
  failure fails the case. The `update_replay` harness is not used.
- Scenario: 544 lines in 19 files, 431 of them messages. The first estimate was about 1,000 lines; the committed
  scenario is 544.
- Commits, each with its gates and reported as a green tip, not merged: scaffold and 501 mock (`8a54822b`); startup,
  chat list, chat and sends (`a269631a`); profile, contacts, settings, files and stickers (`7ef02924`); the full
  scenario, the guards, the footer and this README (commit 4).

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
   like; and a new outward path added to the app later will not be guarded unless someone adds it. Phase 5's
   binding layer is the place to catch that.
5. The first screens to show 501 are the ones without a scenario: Stars, Premium purchase, Payments, Calls, Bots,
   Business, Stories posting. A 501 in a load path shows the app's error state. The 404 path is the risky one: a wrong
   `loadChats` answer makes the app retry 12 times over about 36 s and show an empty list (`TGClient+ChatManagement.m:1270-1280`).
   That is why the host test covers `loadChats`.
6. Audio and video. iOS 6 cannot play OGG/Opus, which is TDLib's voice format. The demo has no voice notes and no
   video. Video messages are not in the scenario.
7. Stickers. TGS is unverified on iOS 6. If the Lottie view fails, stickers show their placeholder, and that is a
   visible fault.
8. Coverage. 73 request names are answered; the chat-list actions and the other gaps in section 3.3 answer 501.
   The rule is an explicit table, so a missing request shows as a 501 and never as a silent default.
9. Name collisions with the real app. The demo's executable is named `Telegram`, the same as the real app's, and the
   demo registers the `telegramdev` URL scheme, as the real app does. On a device with both installed:
   - `killall Telegram` stops both apps (section 4.2).
   - `telegramdev://` URLs may open either app. The demo also compiles the harness commands (section 4.1, item 8), so a
     harness URL can run in the demo. Do not use harness URLs while the demo is installed.
   Both are open decisions (section 8).
10. Supergroup member counts (`member_count` 40, 58, 1200) do not match the sample member lists (6, 4, 1). The
    members screen shows the sample. Screenshots of the member list will look short.

## 7. Status

- Commit 1 (`8a54822b`): target, generator, plist and entitlements, the 501 mock, and the host test.
- Commit 2 (`a269631a`): startup, chat list, chat, history and sends.
- Commit 3 (`7ef02924`): profile, contacts, settings, files, stickers, and the first guards.
- Commit 4 (this commit): the full scenario (composer output, deterministic), the Settings DEMO footer, the outward
  guards, the Telegram-demo build for the phone, and this README.

Gates for commit 4 are in the commit message and in the report to the coordinator. The short version: host tests
green, the harness object files identical to the baseline, `Telegram-demo` builds, the full `xmake check` passes, and
the source-comments lint is clean.

Not in commit 4, deferred:

- The chat-list actions, search, folder counts, stories and calls (section 3.3).
- Service messages, message entities and supergroup member lists that match their counts.
- Voice notes and video.
- Phase 5 (section 8).

## 8. Decisions and open items

Owner-approved (earlier commits and the coordinator's commit 4 decisions):

- The guards exist only in the demo build, behind `TG_DEMO`. The real app's compiled code is unchanged. The proof for the
  real app is the `Telegram-harness` build, whose object files are compared before and after the change (section 7).
- The DEMO footer is demo-only, placed under the last section of the Settings root, with no new screen.
- Outward actions are refused in the demo with one shared helper and an explicit alert (section 4.1).
- Stories and login screens are out of v1. The demo starts authorized; stories answer empty.
- Media: no voice notes or video in v1. Stickers are TGS. Avatars are gradients with a lighter circle and no text.
- The scenario is generated by `tools/demo/compose.lua`, not written by hand. The composer's seed is fixed.

Open, for the owner:

1. The executable name `Telegram` and the URL scheme `telegramdev` collide with the real app on a shared device
   (section 6, item 9). The choice is between renaming the demo's executable and scheme, which changes the demo target's
   `Info.plist` and build only, and keeping them and never running both apps on one device. The first is the one I
   would take; it is not done here because it changes the runbook and the harness.
2. Phase 5 (the mock generated from the schema and the screen specs). The design is written and sent to the owner
   separately, not committed. It is not built. It waits for the owner's go, and it is not record-and-replay of real
   traffic.
