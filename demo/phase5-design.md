# Demo mode of the TDLib service generator (phase 5)

Status: Stages 0 to 2 are implemented on `demogen`: `68b3ee90`, `696b2c1f`, `ece771bf`, `34e6f7ec`, `80bb8f20`, `9c38a30f`, `99af22f4`, `f3a7c899`, `9fc04435`, `2f026b69`. The coordinator reviews and merges. Not record-and-replay: no real traffic is read at any stage, and no owner data enters the scenario.

## Summary (for the owner)

1. The demo is the `backend: fake` option of the TDLib service generator in this repository (`tools/tdlib`, `services/*.lua`). The external library is the interface generator only; it has no binding generator and no service seam, and this design depends on neither.
2. Inputs of the fake generator: `tdlib/td_api.tl`; our service layer description (`services/*.lua` and `tools/tdlib`); the overlay `tdlib/fake.json` (x-fake annotations: request roles, effect, list semantics, after-answer updates, entities, relations, invariants, value sources); and the world content (Classicgram content as data).
3. Level L1, protocol level. The fake is a generated transport behind the five `td_json_client_*` symbols that `TGClient` loads with `dlsym` (`src/TDLibClient/TGClient.m` lines 207 to 211). The sender, receive loop, update routing and TD decoding run unchanged.
4. Ten entity types, four named invariants, and the reference fields between them (section 4). They are declarations in the overlay, not code.
5. The overlay is checked at build time against `td_api.tl` and `services/*.lua`. Every operation in the mocked set is either annotated (a generated answer and a contract case) or a generated 501. Nothing is a static answer.
6. Hand-written Objective-C at runtime: `tdjson.m` (35 lines), the answer queue (about 80), the index (about 140). About 255 lines, the target.
7. Writes answer by policy: `ok` results answer `ok` and change nothing; object results answer error 403. Nothing the user does persists.
8. Stage 0 writes the overlay and its checker and deletes nothing. Stage 1 generates the answers for the mocked operations and their contract tests, and switches the demo target and the host tests to the generated mock. Stage 2 deletes the screen-based mock after the coordinator's review.
9. The proof is the app against the pinned schema (1.8.67): not the TDLib binary on the device and not the server (section 12).

## 1. Inputs and outputs

Inputs, all in this repository:

- `tdlib/td_api.tl`: 1,022 operations and 2,192 constructors (`types` section, abstract classes included).
- The service layer description: `services/*.lua` (14 files, the facade selectors the app uses) and `tools/tdlib` (the generator that writes the senders, routing and TD model). The fake reads them to know which operations the app calls, and the build checks that every such operation is annotated or a generated 501.
- The overlay `tdlib/fake.json`, format 1. It moves to `adapters/tdlib/fake.json` when the TDLib adapter moves to `adapters/tdlib/` (bindback's task G3).
- World content: `demo/world/classicgram.json`, data. Until the generic world generator lands (section 9, Stage 1b), the world is the composer's output (`demo/scenario/*.jsonl`).

Outputs, generated into `build/generated/demo` and never committed:

- The responder table: one entry per function in `td_api.tl`. A mocked function points to its generated answer; every other entry is a generated 501 `demo: <type> is not mocked`.
- The answers: one generated function per mocked operation. It looks up the request's keys in the index, returns the world object or list, or returns the write policy's answer.
- The world: TDLib JSON objects, one C string per object, indexed at start-up.
- The update stream: the start-up updates and the after-answer updates of each operation.
- The index configuration: the entity keys and the list definitions.
- The contract cases: one per mocked operation (section 11).
- The manifest: per operation, the result counts and the ids the world promises.

## 2. The seam, as the code is today

- `TGClient.m` lines 207 to 211 `dlsym` `td_json_client_execute`, `_create`, `_send`, `_receive` and `_destroy`. The current `tdjson-mock` exports these five symbols.
- The receive loop (`receiveLoop`, from line 508) parses each line as JSON and passes it to `enqueueUpdate`, which drains on the main queue. Routing is generated: `build/generated/tdlib/TGUpdateRoutes.m`, `TGUpdateRouteTable.h` and `TGUpdateDispatch.inc`. Senders are generated: `build/generated/tdlib-senders/TGClient+TDSenders.m`. `tests/update_routing` tests the routing.
- Consequence: the fake needs no change in the app. It is a second implementation of the same five symbols, selected by the build.

## 3. The overlay `tdlib/fake.json`

The overlay has six blocks, each checked against `td_api.tl` by `tools/tdlib/fake/overlay.lua` (section 10):

- `entities`: the entity types and their identity keys (section 4).
- `refs`: the reference fields, `"message.chat_id": "chat"` and so on.
- `inline`: the inline entity fields, `"chat.last_message": "message"`, and vectors such as `"stickerSet.stickers": "sticker"`.
- `invariants`: the named invariants that apply to fields (section 5).
- `states`: the state a call reads or sets, with its class and initial constructor (`authorization`: `AuthorizationState`, starting at `authorizationStateWaitTdlibParameters`).
- `tables`: keyed content that is not an entity (`option` by name, `chatFolder` by id, `privacySetting` by setting, `scopeNotificationSettings` by scope), each with its answer class.
- `operations`: the 87 mocked operations. Each has `x-fake-effect` (`read` or `write`; section 12 gives the write policy), exactly one source per request field, and one answer source:
  - Request field sources: `x-fake-key` (an entity; `entity.field` for a string key such as `user.phone_number`; or `messageSender`), `x-fake-page` (`from`, `offset` or `limit`), `x-fake-filter` (`query`), `x-fake-table` (a keyed table), `x-fake-literal` (a sample value; `null` for an unset object). `x-fake-within` names the request field that scopes a message key.
  - Answer sources: `x-fake-list` (`{entity or inline, sort, scope, where, fields, filter, field}`, sorts `id-desc`, `id-asc`, `position`, `date`, `current-first`), `x-fake-literal` (a constant answer, validated against the result class), `x-fake-world` (the world object of one constructor), `x-fake-derive` (a named rule in `answers.lua`: `internal-link`, `user-link`), `x-fake-account` (`getMe`), `x-fake-error` (404), `x-fake-reads` (a state). With none of these the answer follows from the result type: `ok` (result `Ok`), `entity` (a result entity found by a request key), `owned` (an inline result keyed by its owner), `table`, `write-ok` and `write-refused`.
  - `x-fake-after`: the update constructors enqueued after a read answer. A write enqueues nothing (section 12). `x-fake-sets`: the state a call sets after its answer.

Measured in this stage: 10 entities, 87 operations, 174 request fields, 94 literal values, and 15 answer kinds (`write-ok` 21, `list` 11, `world` 10, `entity` 9, `literal` 7, `owned` 6, `ok` 6, `table` 4, `write-refused` 4, `error` 3, `derive` 2, `account` 1, `first` 1, `nearest` 1, `state` 1). The overlay is checked by `demo-overlay` in `xmake check`.
- `values`: where each required field of an entity type comes from when it is not a reference or an invariant: `x-fake-words`, `x-fake-range`, `x-fake-value` (a path in the content), or `x-fake-zero` at type level for `Bool` and vector fields. Every other required field must have a source, or the build fails.

Example, `getChatHistory`: `chat_id` with `x-fake-key: "chat"`, `from_message_id` with `x-fake-page: "from"`, `offset` with `"offset"`, `limit` with `"limit"`, and the operation with `x-fake-list: {"entity": "message", "sort": "id-desc", "scope": "chat_id"}`, which restricts the messages to that chat. Example, `getChats`: `x-fake-list: {"entity": "chat", "sort": "position"}`; `loadChats` is the operation that enqueues `updateNewChat` (`x-fake-after`).

Overlay size, measured: `tdlib/fake.json` is 138 lines of JSON for 87 operations (one line per operation).

## 4. Entity set (proposed from the TL types)

The entities are the types with an identity field that the 87 mocked operations reach, through their answers or their after-answer updates. The mapping below comes from the result types in `td_api.tl`.

| Entity | Identity | Reached by (mocked operations) | Reference fields |
|---|---|---|---|
| `user` | `id:int53` | `getMe`, `getUser`, `searchUserByPhoneNumber`, `getContacts`, `getImportedContactCount` | none (the account is one user, from the content) |
| `chat` | `id:int53` | `getChat`, `createPrivateChat`, `getChats` (ids), `loadChats` (updates) | `type` (`chatTypePrivate.user_id` to `user`, `chatTypeBasicGroup.basic_group_id` to `basicGroup`, `chatTypeSupergroup.supergroup_id` to `supergroup`); `last_message` is inline (below); `last_read_inbox_message_id` to `message` of the chat |
| `message` | `(chat_id, id)`, both `int53` | `getMessage`, `getChatHistory`, `sendMessage`, `editMessageText`, `forwardMessages`, `searchChatMessages`, `searchMessages`, `getChatPinnedMessage`, `getChatMessageByDate`, `getSavedMessagesTopicHistory` | `chat_id` to `chat`; `sender_id` (`messageSenderUser.user_id` to `user`, `messageSenderChat.chat_id` to `chat`); `reply_to` (`messageReplyToMessage` `chat_id` and `message_id` to `message`) |
| `basicGroup` | `id:int53` | `getBasicGroup` (and `basicGroupFullInfo` by id) | `upgraded_to_supergroup_id` to `supergroup` |
| `supergroup` | `id:int53` | `getSupergroup` (and `supergroupFullInfo`, `getSupergroupMembers` by id) | none |
| `file` | `id:int32` | `getFile`, `downloadFile` | none |
| `stickerSet` | `id:int64` | none directly; `getInstalledStickerSets` lists `stickerSetInfo` (inline), see the open points in section 13 | `stickers` is inline `sticker` values (each carries `set_id`) |
| `sticker` | `id:int64` | none directly: `getRecentStickers`, `getFavoriteStickers` and `getGreetingStickers` answer empty literals | `set_id` to `stickerSet`; `sticker` is `file` (inline) |
| `session` | `id:int64` | `getActiveSessions` | none |
| `savedMessagesTopic` | `id:int53` | `loadSavedMessagesTopics` (updates), `getSavedMessagesTopicHistory` | `last_message` is inline `message` (below) |

Inline values, not entities: `userFullInfo`, `basicGroupFullInfo` and `supergroupFullInfo` (keyed by their owner's id), `chatMember` (keyed by chat and member), `chatPhotos` (keyed by user), `chatAdministrators`, `emojiReaction`, `linkPreview`, `httpUrl`, `userLink`, the settings and statistics types, and the `ok` answer.

Not in the set: `secretChat` and `chatFolderInfo` are not reached by the 87 mocked operations (`getChatFolder` returns a `chatFolder` with no identity). A mocked operation that starts to reach one of them adds it to the set.

## 5. Named invariants

The generator implements each invariant once. The overlay names the fields it applies to.

- `inline-owner`: an inline entity carries its owner's id. `chat.last_message.chat_id` equals `chat.id`; `sticker.set_id` equals its `stickerSet.id`; `savedMessagesTopic.last_message.chat_id` equals the saved-messages chat.
- `unread-count`: `chat.unread_count` equals the number of incoming messages (`is_outgoing` false) with an id above `chat.last_read_inbox_message_id`.
- `newest-is-last`: `chat.last_message`, and a topic's `last_message`, is the message with the largest id in that chat (or topic).
- `sender-is-account`: `message.is_outgoing` is true exactly when the sender is `messageSenderUser` with the account's user id (the account is declared in the content).

These four are the only semantic code in the fake generator. Content rules (topics per chat, no repeats within 10 messages, reactions the app draws) are content checks, not invariants, and stay with the Classicgram content.

## 6. Source of each required field

A generated object is complete: every required field of its constructor has a source, or the build fails. A required field is a primitive or a vector. Object fields are optional in TDLib JSON, so they are written only when the overlay gives them a source, and absence is never a default.

Sources, in order of precedence:

1. A reference (`refs`) to an entity: the id of a generated entity of that type.
2. An invariant (`invariants`).
3. `x-fake-value`: a path in the content file.
4. `x-fake-words` or `x-fake-range`: seeded generation.
5. `x-fake-zero` at type level, for `Bool` and vector fields. This is a declared zero in the overlay, reviewed like any other value, not a silent default. The build lists every field that takes it, so the list can be reviewed.

Ids are generated by the entity's identity rule (section 4) and are unique by construction.

## 7. Generated outputs and what changes from the current generator

| Output (`build/generated/demo`) | From today's generator | Change |
|---|---|---|
| `tg_demo_responder.m`: the 1,022-entry table | `tg_demo_requests.m` | Points to generated answers instead of store handlers; the 935 unmocked entries answer HTTP 501, as now (1,022 minus the 87 mocked) |
| `tg_demo_answers.m`: one function per mocked operation | `tg_demo_typed.m` plus `tg_demo_handlers.m` (hand-written) | Generated. Answers are the world objects, which are complete TDLib JSON, so the builders are no longer needed for answers |
| `tg_demo_world.m`: the world, one C string per object | `TGDemoScenario.m` | Same form. The world's source changes in Stage 1b |
| `tg_demo_updates.m`: start-up and after-answer updates | none (hand-written in the store) | Generated from `x-fake-after` and the world |
| `tg_demo_index_config.m`: keys and lists | none (hand-written in the store) | Generated from `entities` and `x-fake-list` |
| `tg_demo_contract_cases.m` | none | Generated, one per mocked operation (section 11) |
| `MANIFEST.h/.m`: per operation | per screen | Per operation: result counts and promised ids |
| `tg_demo_typed.m` (builders) | yes | Kept for the typed answers that are not world objects (lists and wrappers); the closure is smaller |

The faker (`tools/demo/faker.lua`, 64 lines) moves into `tools/tdlib/fake/faker.lua` with its word lists (`tools/demo/words/*.txt`, moved to `tools/tdlib/fake/words/en/`). Its logic is unchanged; the locale becomes a parameter.

## 8. Hand-written runtime and the KEPT list

| File | Lines (now, target) | Callers | Reason |
|---|---|---|---|
| `demo/mock/tdjson.m` | 35, 35 | 5 symbols, loaded at `TGClient.m` 207 to 211 | The five exported C functions the app `dlsym`s. Unchanged. |
| `demo/mock/tg_demo_session.h`, `.m` | 27 and 87, about 80 | 3 transport functions (`send`, `receive`, `execute`) | The answer queue and the update queue. Trimmed to the generic queue. |
| `demo/mock/tg_demo_index.h`, `.m` | new, about 140 | every generated answer for an annotated operation | Entity index by type and key, list windows (TDLib paging, sort, scope). Relations are resolved at build time, so the index does not grow. |
| `demo/mock/tg_demo_store.h`, `.m`; `tg_demo_handlers.m` | 68, 871; 580 | none after Stage 2 | Screen-based state. Deleted in Stage 2. |

Hand-written Objective-C at runtime: 255 lines after Stage 2 (35, about 80, about 140). Under 300.

## 9. Lua, by file

Kept, with the reason and the caller count:

| File | Lines now | Target | Callers | Reason |
|---|---|---|---|---|
| `tools/tdlib/fake/faker.lua` (from `tools/demo/faker.lua`) | 64 | 64 | 2 (the world generator, the text fields) | Seeded generator, the only RNG |
| `tools/tdlib/fake/overlay.lua` (new) | 0 | 608 (measured at Stage 0; target was about 200) | 1 (the build) | Reads `tdlib/fake.json` and checks it against `td_api.tl`, the mocked set and the app's use of the TD classes; carries the literal validator (the schema types, one function) and a self-test with planted faults |
| `tools/tdlib/fake/answers.lua` (new) | 0 | about 250 | 1 (the build) | Emits the responder table, the answers, the update stream and the index config |
| `tools/tdlib/fake/world.lua` (new, Stage 1b) | 0 | about 300 | 1 (the build) | Generates the world from the entities, the values and the content |
| `tools/tdlib/fake/contract.lua` (new) | 0 | about 120 | 1 (the build) | Emits one contract case per mocked operation; validates each answer against its result type |
| `tools/tdlib/fake/checks.lua` (new) | 0 | about 150 | 1 (the build) | The four invariants and the content checks that stay with Classicgram |
| `tools/demo/media.lua` | 95 | 95 | 1 (the build) | Media manifest and JPEG checks for the Classicgram images |
| `tools/demo/check.lua` | 212 | about 120 | 1 (the build) | Media checks only; the scenario checks move into `checks.lua` |
| `tools/demo/generate.lua` | 382 | about 150 | 1 (the build) | Packaging only (Info.plist, entitlements), the Classicgram demo target |
| `tools/demo/compose.lua` | 1,224 | about 400 (Stage 1b) | 1 (the world, until Stage 1b) | The Classicgram content shaper after Stage 1b; until then the world source |

Deleted or folded: `tools/demo/typed.lua` (the builders are kept for lists and wrappers; see section 7, so it is trimmed to about 180), `request_table.lua` (into `answers.lua`), `mocked.lua` (the mocked set comes from the overlay), `check_requests.lua`, `check_typed.lua`, `check_counts.lua` (into `checks.lua`), `check_world.lua` (into `checks.lua` and the content checks), `write_world.lua`.

Checked-in data, outside the Lua count: word lists (17 files, 183 lines), the world content file (Stage 1b), the overlay (about 200 lines of JSON), 27 JPEG files, `manifest.tsv`, `SOURCES.md`.

## 10. Build-time checks (each an error)

1. Every key in the overlay exists in `td_api.tl` (types, fields, operations).
2. Every `refs` target and every `x-fake-key` type is an entity in the overlay.
3. Every mocked operation is annotated, and every operation the app's service layer calls is annotated or listed as a generated 501. The list is printed, so its size is reviewed.
4. Every request sample is valid against the request type. A required request field with no key, literal, words or generator is an error.
5. Every required field of a generated object has a source (section 6). The build prints the fields that take `x-fake-zero`.
6. Every answer built from the world is validated against its result type: kinds, int64 as decimal strings, reference targets present, and the four invariants.
7. Every generated update is validated against its update type.
8. The responder table has one entry per `td_api.tl` function.

## 11. Contract tests

- `tg_demo_contract_cases.m` (generated) holds one case per mocked operation: the function name, a request sample from the index (key values are ids of world entities), the expected answer type, and the write policy.
- The host test runs each case through the responder and decodes the answer with the call verified in the source (`src/Wire/TD/TDAnswer.h`):

  ```
  Class request = NSClassFromString(@"TDGetChat");      // "TD" + capitalised function name, generated in build/generated/tdlib
  TDError *error = nil;
  id answer = TDDecodeAnswer(answerJSON, [request resultClass], &error);
  ```

  `resultClass` is generated on each `TDFunction` subclass (`TDGetChat` returns `[TDChat class]`). `TDClassForTypeName` covers type names only, so the request class is looked up by name.
- The driver asserts that `@extra` is echoed and that `@type` is the expected result, or `error` for an absent key and for the write policy.
- Each generated update is decoded with its `TDUpdate` class, as `tests/update_routing` does.
- The full `TGClient` path (receive loop, drain, routing) runs in the demo build on the harness, not in the host test.
- The existing host tests `tests/demo/tg_demo_tests.m` (the C functions and the queue) and `tests/demo/tg_demo_scenario_tests.m` run against the generated mock in Stage 1. The scenario assertions that expect state to change (send, read marks, edits) are rewritten to the write policy; they are a change, not a deletion.

## 12. Writes, what no longer persists, and what this does not prove

Writes answer by policy, driven by `x-fake-effect`. A `write` with result `ok` answers `ok` and changes nothing. A `write` with an object or vector result answers error 403 `demo: read-only`. Echoing a saved object is rejected: it would be a fake success.

What no longer persists, per operation: `viewMessages` (the unread count stays), `sendMessage` (error), `editMessageText` and `forwardMessages` (error), `deleteMessages` (ok, the messages stay), `addMessageReaction` and `setPollAnswer` (ok, nothing counted), the pin operations (ok, no change), the chat-list operations (ok, the chat stays put), the profile, session, TTL, privacy and option writes (ok, unchanged). `optimizeStorage` returns the statistics today; its result is an object, so it is refused (403) under the policy.

Screen-level expectations are out of the demo. Which screen shows which break is checked by the look checks and the app's own tests.

The outward functions in `src/Utilities/TGFlavorHooks.h` (demo implementation in `demo/app`) stay app-side. Its guards are derived from `x-fake-effect` once that annotation is used by the app's own generator.

What the fake proves: the app decodes and routes answers and updates built from our pinned `td_api.tl` (1.8.67). It does not prove that the TDLib binary on the device speaks that schema, and it does not prove the server's behaviour: ordering under load, flood waits, error codes beyond those returned, and updates a real account would receive. Screen-level correctness needs the look checks and a device run.

Armv7: the generated answers, the index and the world are Objective-C over Foundation, and they compile into `tdjson-mock`, which links only Foundation, as now. No `TGClient` and no TDLib code. The app's generated TD model (263,132 lines of `.h` and `.m` in `build/generated`) is not linked into the mock; it stays in the host test. Not measured: the armv7 size with the generated answers. Stage 1 measures it on the first build.

## 13. Stages

- Stage 0: the overlay `tdlib/fake.json` for the entities, refs, inline, invariants, states, tables and the 87 mocked operations; `overlay.lua` and its checks (section 10, items 1 to 3 and 8). Done: the overlay checks pass (`demo-overlay`), and the mocked set agrees with `tools/demo/mocked.lua`. The responder is generated by `tools/tdlib/fake/answers.lua` (87 branches; every other name answers 501 by the generated default). Nothing is deleted yet.
- Open for the coordinator, from Stage 0: (a) `stickerSet` and `sticker` are reached only through `stickerSet.stickers`, `sticker.set_id` and the `stickerSetInfo` list (`getInstalledStickerSets`); the three sticker-list operations answer empty literals, as the handlers do. Confirm the entity set with that in mind. (b) `getPremiumState`, `getStorageStatistics` and the other `x-fake-world` singletons read the world, which is the composer's output until Stage 1b. (c) The privacy rules are keyed by setting, a union key rather than an entity; the world must hold one object per setting.
- Stage 1: the answers, the update stream, the index configuration, the contract cases, and the `backend` option. The demo target and the host tests use the generated mock. The world source is still the composer's output (`demo/scenario/*.jsonl`). Status: the gates pass on the generated mock (`run-host`: 1777 cases, 122085 checks, 0 failures; `build-demo`, `build-harness` and `check` exit 0). The hand-written runtime is 766 lines (index 611, session 79, C ABI 35, headers 41), above the ~255 target; the index is the overrun.
- Stage 1b: the world generated from the entities, the values and `demo/world/classicgram.json`. The composer is reduced to the content shaper. Still inside Stage 1; reported separately.
- Stage 2: delete the screen-based mock (`tg_demo_store`, `tg_demo_handlers`, `tests/demo/tg_demo_scenario_tests.m` where replaced, the scenario JSONL once Stage 1b passes). Only after the coordinator has reviewed the Stage 1 report.

Config (`tools/tdlib`, called from `xmake.lua` lines 620 and 621, and `tests/xmake.lua` line 704): `backend = "real"` (default; the app's generated output, no fake) or `backend = "fake"` (the answers, the world, the update stream, the contract cases, and the fake transport `tdjson-mock`). The Telegram target uses `real`; Telegram-demo uses `fake` with no change in the app. Options: `seed` (20261101), `world` (`"classicgram"`), `locale` (`"en"`), `size` (`"small"`).

## 14. Faker and tools searched

- Lua fakers: `fast-faker`, `faker`, `faker2` and `lua-namegen` were searched once in standard mode in an earlier pass. Only `fast-faker`'s licence was confirmed; none was verified for seeding or size. Decision unchanged: the minimal seeded faker in `tools/tdlib/fake/faker.lua`.
- Prism, json-server, MSW, Hypothesis and Schemathesis were not searched online in this pass. They are references, not dependencies: Prism generates responses from OpenAPI schemas, which is close to the overlay's idea, but it runs on Node and does not know TDLib's TL schema.

## 15. Decisions and open points

Decided by the coordinator:

1. Write answers: `ok` with no change for `ok` results; error 403 for object results.
2. Unannotated mocked functions: a generated explicit 501, `demo: <type> is not mocked`. Never a static answer.
3. The Lua budget is not a hard 1,200; keep it as small as the KEPT list allows; check scripts count.
4. The outward functions in `src/Utilities/TGFlavorHooks.h` stay app-side for now.
5. `xmake-requires.lock` is never committed.
6. L1 for Classicgram; L2 is a later option for libraries that are not update-driven, not part of this work.
7. The overlay is `tdlib/fake.json` now, moving to `adapters/tdlib/fake.json` with bindback's G3.
8. Screen-level expectations leave the demo.
9. Content data counts as data, not code.
10. The fake generator is part of the TDLib service generator in this repository, not extracted.
11. Stage 2 waits for the coordinator's review of the Stage 1 report.

Still open, for the coordinator:

1. The entity set in section 4 (ten entities), to confirm before Stage 0 commits.
2. The `x-fake-zero` declaration for `Bool` and vector fields (section 6): a reviewed declared zero, not a silent default. Confirm, or name another source for those fields.
3. The request and response log (earlier design, section 2.6): not in Stages 0 to 2.
