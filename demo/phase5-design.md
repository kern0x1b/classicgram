# Demo mode of the service generator (phase 5, revised)

Status: design only. No go, nothing built, no xmake run. This revision replaces the screen-based design of commits `3a551cb1` and `a384a171`. The owner's direction: the demo is a backend option of the service generator, at the service and protocol level, not a mock derived from screens. The binding layer is a UI-generator matter now; the demo does not depend on it.

Not record-and-replay: no real traffic is read at any stage, and no owner data enters the scenario.

## Summary (for the owner)

1. The demo is a backend of the service generator: `backend: real | fake`, next to the other generator options. Telegram-demo uses `fake`; the app's code does not change.
2. The input is the neutral service interface: operations, types and errors. It is not in the repo yet. For TDLib, the adapter writes it from `tdlib/td_api.tl` in stage 0: 1,022 operations and 2,192 constructors.
3. Annotations are `x-fake-*` extensions on that interface. TL has no extension syntax, so for TDLib they come from an overlay, `tdlib/fake.json`, checked against the interface.
4. Entities and relations are declared, not inferred. `message.chat_id` references a chat. `chat.last_message` is an inline message, not an id (the schema has no `last_message_id`), so the generator makes it the chat's newest message. Named invariants (unread count, last message, sender is the account) are checked by the generator.
5. Screens and bindings are no longer inputs, so the chat-list and history gap disappears: those operations get annotations, not bindings. N1 to N8 become annotations; N6 (navigation edges) and N8 (count roles) drop out.
6. Two levels. L1, recommended for Classicgram: the fake is a generated transport behind the five `td_json_client_*` symbols that `TGClient` loads with `dlsym`. The sender, receive loop, update routing and TD decoding run unchanged. L2, the library default, later: a generated facade returns typed objects with no transport. It skips the update path, which is the path this demo must show.
7. Hand-written runtime for L1: `tdjson.m` (35), the answer queue (about 80) and the index (about 140). About 255 lines of Objective-C, under 300, unchanged from the earlier design.
8. Lua, estimated (not measured): about 910 lines in the library's fake part, which is reusable, and about 445 in the Classicgram demo part. Total about 1,360, from 2,904 now.
9. Build-time contract: every annotated operation's answer is built from the world and validated against the interface before the build succeeds. Every annotation target is checked against the interface.
10. Stages: 0 writes the interface and the overlay, deletes nothing. 1 is L1 for the mocked operations. 2 deletes the screen-based mock. L2 comes later.
11. Not built, not tested. No xmake run and no code change until the owner's go.
12. The proof is the app against the pinned schema (1.8.67): not the TDLib binary on the device and not the server (section 11).

## 1. The decision

- The demo is `backend: fake` of the service generator. `backend: real` (the default) emits exactly what the generator emits today: the senders, the facade and the routing. `backend: fake` emits the world, the answers and the update stream, and links the fake transport.
- The neutral service interface is the single input, for every adapter. For TDLib, the adapter is `tools/tdlib`, and it writes the interface from `td_api.tl`. The interface holds operations (name, request type, result type, errors), types (constructors with fields; each field has a kind of int32, int53, int64, double, bool, string, bytes, object or list, and is required or optional, and nullable where it is an object), and the error type. It is generated into `build/generated/interface` and never committed.
- Screens, UI specs and bindings are not inputs. The binding layer keeps its UI role (R1 to R4 for the UI generator).

## 2. Two levels, and what the code already shows

### 2.1 The seam exists

- `src/TDLibClient/TGClient.m` lines 207 to 211 `dlsym` the five symbols `td_json_client_execute`, `_create`, `_send`, `_receive` and `_destroy`. The transport is already a swappable seam, and the current `tdjson-mock` exports these five symbols.
- The receive loop (`receiveLoop`, from line 508) parses each line as JSON and passes it to `enqueueUpdate`, which drains on the main queue. Routing is generated: `build/generated/tdlib/TGUpdateRoutes.m`, `TGUpdateRouteTable.h` and `TGUpdateDispatch.inc`. Senders are generated: `build/generated/tdlib-senders/TGClient+TDSenders.m`. A routing test exists (`tests/update_routing`).

### 2.2 Relations in `td_api.tl`

- `chat`: `id:int53`, `last_message:message` (inline, no id), `last_read_inbox_message_id:int53`, `unread_count:int32`, `type:ChatType`.
- `message`: `id:int53`, `chat_id:int53`, `sender_id:MessageSender`, `is_outgoing:Bool`.
- `chatTypePrivate.user_id`, `chatTypeBasicGroup.basic_group_id` and `chatTypeSupergroup.supergroup_id` reference `user`, `basicGroup` and `supergroup`. `messageSenderUser.user_id` references `user`.
- Entity identities: `chat.id`, `message` (`chat_id` and `id` together), `user.id`, `basicGroup.id`, `supergroup.id`, `file.id` (int32).

### 2.3 L1: protocol level (recommended for Classicgram)

- The fake is a generated transport. It exports the same five symbols, so `TGClient` is unchanged.
- Generated: a responder (the request's `@type` selects the answer, built from the world, with `@extra` echoed) and the initial update stream (built from the world, and from `x-fake-after` on each operation).
- Exercised by the demo: the receive loop, enqueue and drain, generated update routing, generated senders (the request JSON), and TD decoding of answers and updates.
- Not exercised: the server's behaviour, and TDLib's own threading.

### 2.4 L2: service level (library default, later)

- A generated facade returns seeded typed objects, with no transport. It suits libraries whose clients call functions and do not depend on an update stream.
- For Classicgram, L2 skips the update path, which the demo must show. It also needs a second answer path (typed objects instead of JSON) and a second update emitter. The saving over L1 is JSON writing and parsing, which is small in a demo.

### 2.5 Recommendation and costs

- Classicgram uses L1. `TGClient` is update-driven, the seam already exists, and the current mock already plugs into it.
- The library default is L2, for libraries that are not update-driven. Both levels share the world generator, the faker and the annotations. The only difference is the serialiser (a JSON writer for L1, a typed constructor for L2), so L2 is an added backend, not a rewrite.
- Cost of L1: one generated responder case per annotated operation (the request table is reused), a generated update stream, and no change to the app. Runtime stays at about 255 lines.
- Cost of L2: a generated facade per service (the facade generator exists, `tools/services/facade.lua`, 275 lines, for 14 service specs in `services/`), a second answer serialiser, and a generated update emitter. Not estimated in lines this pass.

## 3. Interface, entities and annotations

### 3.1 Step 0: the interface

- The TDLib adapter writes the interface as JSON from `td_api.tl`: operations with request and result types, constructors with fields, and the `error` type.
- The overlay `tdlib/fake.json` holds the annotations, keyed by the operation or type and field name. Every key is checked against the interface at build time.

### 3.2 Entities and relations

- `x-fake-entity` on a type declares an entity and its identity: `{"id": "id"}`, or `{"key": ["chat_id", "id"]}` for a message. The entity set is declared, not inferred. A first proposal for Classicgram: `chat`, `message`, `user`, `basicGroup`, `supergroup` and `file`. Everything else is an inline value, generated with its owner. To confirm in stage 0.
- `x-fake-ref` on a field names the entity it references: `message.chat_id` to `chat`, `chatTypePrivate.user_id` to `user`, and so on. The generator checks that the target exists.
- `x-fake-derive` on a field names an invariant the generator implements once: `unread-count` (the chat's `unread_count` is the number of incoming messages after `last_read_inbox_message_id`), `last-message` (the inline `last_message` is the chat's newest message) and `sender-is-account` (`is_outgoing` matches the sender). These three are the only semantic code the generator keeps.
- Relations replace navigation edges. Ids are consistent by construction, and referential integrity is a build check, so no edge list is written.

### 3.3 Operation and field annotations (replacing N1 to N8)

| Earlier item | Annotation in the interface | Note |
|---|---|---|
| N1 request roles | `x-fake-key: "<type>"` (selects one entity), `x-fake-page: "from" \| "offset" \| "limit"`, `x-fake-filter: "query" \| "pinned"`, `x-fake-literal: <value>` | `@extra` is implicit. A list's scope is the `scope` field of its `x-fake-list`, not a request role |
| N2 result form | none | Taken from the result type in the interface |
| N3 effect | `x-fake-effect: "read" \| "write"` on the operation | Drives the write policy (section 9) |
| N4 after-answer updates | `x-fake-after: ["updateNewChat", ...]` on the operation | Each update's entity type comes from the update's field type |
| N5 list semantics | `x-fake-list: {"type": "message", "sort": "id-desc", "scope": "chat_id"}` | The paging algorithm lives once, in the index |
| N6 navigation edges | dropped | Replaced by `x-fake-ref` and the build check |
| N7 samples | `x-fake-words: "<list>"` on a text request field | Otherwise the sample is generated from the type; a required field with neither is a build error |
| N8 count roles | dropped | Counts are computed per operation from the world |

Example: `getChatHistory` has `chat_id` with `x-fake-key: "chat"` (the chat it selects), `from_message_id` with `x-fake-page: "from"`, `offset` with `"offset"`, `limit` with `"limit"`, and the operation has `x-fake-list: {"type": "message", "sort": "id-desc", "scope": "chat_id"}`, which restricts the messages to that chat. `getChats` has `x-fake-list: {"type": "chat", "sort": "position"}` and `x-fake-after: ["updateNewChat"]`.

The overlay burden is about two annotation lines per mocked operation, so roughly 200 lines for the 87 operations mocked today. This is an estimate, not measured.

## 4. Generated outputs, by level

| Artifact | L1 | L2 | Source |
|---|---|---|---|
| Request table, 1,022 entries (mocked to responder case; the rest a generated 501 `demo: <type> is not mocked`) | yes | yes (facade selectors) | interface |
| Typed builders for the reachable result types | JSON writers | typed constructors | interface |
| World: entities, relations, derived fields | yes | yes | annotations, faker, word lists |
| Initial and after-answer update stream | yes | yes (facade update hook) | world, `x-fake-after` |
| Five transport symbols (`tdjson-mock`) | yes | no | fixed ABI |
| Facade per service | no | yes | `tools/services/facade.lua` |
| Manifest per operation (result counts, ids) | yes | yes | world |
| Contract cases (section 9) | yes | yes | interface, world |

## 5. What moves into the library's fake part, and what changes

Unchanged in logic, moved into the library's fake part:

- The request table generator (`tools/demo/request_table.lua` and its output `tg_demo_requests.m`): the responder's dispatch table.
- The typed builders (`tools/demo/typed.lua`, output `tg_demo_typed.m`): the JSON writers. Their input becomes the interface's types, not the composer's needs.
- The faker (`tools/demo/faker.lua`, 64 lines): the seeded generator, `derive` and `fill`. The word lists move to per-locale directories (`words/<locale>/`), selected by the `locale` option.
- The answer queue (`tg_demo_session`): unchanged logic; it replays the generated update stream.
- `tdjson.m`: unchanged; it is the L1 transport.
- The index (`tg_demo_index`, new): unchanged in concept; its keys come from `x-fake-entity` and `x-fake-key`, not from a hand-written list.
- The coherence checks (`check_world.lua`): the generic part (relations, required fields, named invariants) moves into the library; the content part stays with Classicgram (section 6).

Changed:

- `tools/demo/generate.lua` (382 lines): becomes the library generator, with the interface reader and the `backend` option. The packaging code (`entitlements_source`, `info_plist_source`, `plist_string`) is not library code; it moves to the Classicgram demo part.
- `tools/demo/compose.lua` (1,224 lines): splits in two. The generic world generator (entities by annotation, seeded counts, relations, derived fields) joins the library part. The Classicgram scenes (the 14 chats, their titles and topics, Saved Messages, the reply, forward and reaction rules by topic) become a content file, which is data, plus a small shaper in Lua.
- The per-screen manifest becomes a per-operation manifest. The demo has no screens, so screen-level expectations are not checked by it.
- `demo/scenario/*.jsonl` (620 lines) is removed once the generated world passes the same checks.
- `tg_demo_store.m` and `tg_demo_handlers.m` (1,451 lines) are deleted: the responder and the index replace them.
- `mocked.lua`, `check_requests.lua`, `check_typed.lua`, `check_counts.lua`, `write_world.lua` and `request_table.lua` are folded into the library generator or deleted.
- `media.lua`, `check.lua`, the JPEGs and `manifest.tsv` are Classicgram content and stay with the Classicgram demo part.

## 6. Hand-written runtime (L1) and the KEPT list

| File | Lines | Caller count | Reason |
|---|---|---|---|
| `demo/mock/tdjson.m` | 35 | 5 symbols, loaded at `TGClient.m` 207 to 211 | The five exported C functions the app `dlsym`s. Unchanged. |
| `demo/mock/tg_demo_session.h`, `.m` | about 80 (114 now) | 3 transport functions (`send`, `receive`, `execute`) | The answer queue and the update queue. Trimmed. |
| `demo/mock/tg_demo_index.h`, `.m` | about 140 (new) | every annotated operation's generated answer (87 today) | Entity index by type and key, and list windows (TDLib paging, sort, scope). Relations are resolved at build time, so the index does not grow. |
| Classicgram content (chats, titles, topics) | data | 1 (the world generator) | Content, not code. |
| Classicgram media (27 JPEG, `manifest.tsv`, `SOURCES.md`) | data | 1 (the world generator) | Licensed images and their record. |
| `tdlib/fake.json` (overlay) | data | 1 (the TDLib adapter) | The annotations; checked against the interface. |
| `tools/demo/faker.lua` | 64 | 2 (the world generator, the typed text fields) | Seeded generator. |
| Named invariants (`unread-count`, `last-message`, `sender-is-account`) | in the library generator | 1 (the world generator) | The only semantic code. |

Hand-written Objective-C at runtime: 255 lines (35, about 80 and about 140). Under 300.

## 7. Lua, estimated

| Part | Estimate | Note |
|---|---|---|
| Library: faker | 64 | Unchanged logic |
| Library: generator core (interface reader, responder, JSON writers, update stream, manifest, backend switch) | about 400 | From `generate.lua` and `typed.lua` |
| Library: generic world generator | about 300 | From `compose.lua`, generic part |
| Library: generic checks (relations, required fields, named invariants) | about 150 | From `check_world.lua`, generic part |
| Library subtotal | about 910 | Reusable for other libraries |
| Classicgram: content shaper | about 150 | Reads the content data |
| Classicgram: `media.lua` | 95 | Unchanged |
| Classicgram: packaging (Info.plist, entitlements) | about 80 | Moved out of `generate.lua` |
| Classicgram: content checks (repeats, reactions drawn, topic words) | about 120 | From `check_world.lua`, content part |
| Classicgram subtotal | about 445 | |
| **Total** | **about 1,360** | From 2,904 now. Estimates, not measured. |

## 8. Configuration

```
generate(schema, out, {backend = "fake", seed = 20261101, world = "classicgram", locale = "en", size = "small"})
```

- `backend`: `real` (default) or `fake`.
- `real`: today's generator output. The Telegram target uses it, and the fake is not emitted at all.
- `fake`: the world, the responder, the update stream and the contract cases, and the fake transport (`tdjson-mock`). Telegram-demo uses it, with no code change in the app.
- Fake options: `seed` (20261101), `world` (a named content set), `locale` (the word-list directory), and `size` (the entity counts per type, default small).
- The options sit beside the existing generator calls: `xmake.lua` lines 620 and 621, and `tests/xmake.lua` line 704.

## 9. Build-time contract and writes

Build-time checks, each an error:

1. Every annotation key and target exists in the interface (the overlay is checked against the schema).
2. Each annotated operation's answer is built from the world and validated against its result type: required fields present, kinds right, int64 as decimal strings, every `x-fake-ref` target present, and the named invariants hold.
3. Each request sample is validated against the request type. A required field with neither a role, a sample nor a generator is a build error.
4. Every operation is either annotated (a responder case) or a generated 501. None is a static answer.
5. Each generated update is validated against the update type.

Run-time checks (the host test):

- For each case, the driver sends the sample through the responder and decodes the answer with the call verified in the source (`src/Wire/TD/TDAnswer.h`):

  ```
  Class request = NSClassFromString(@"TDGetChat");      // "TD" + capitalised function name, generated in build/generated/tdlib
  TDError *error = nil;
  id answer = TDDecodeAnswer(answerJSON, [request resultClass], &error);
  ```

  `resultClass` is generated on each `TDFunction` subclass (`TDGetChat` returns `[TDChat class]`). `TDClassForTypeName` covers type names only, so the request class is looked up by name. The driver asserts that `@extra` is echoed and that `@type` is the expected result, or `error`.
- Each generated update is decoded with its `TDUpdate` class, as `tests/update_routing` does.
- The full `TGClient` path (receive loop, drain, routing) is exercised in the demo run on the harness, not in the host test.

Writes: the policy is unchanged, now driven by `x-fake-effect`. A `write` with result `ok` answers `ok` and changes nothing. A `write` with an object or vector result answers error 403 `demo: read-only`. Echoing a saved object is rejected: it would be a fake success.

The behaviour that no longer persists, and the screen-level breaks, are the same list as before, now stated per operation: `viewMessages` (unread stays), `sendMessage` (error), `editMessageText` and `forwardMessages` (error), `deleteMessages` (ok, messages stay), `addMessageReaction` and `setPollAnswer` (ok, nothing counted), the pin operations (ok, no change), the chat-list operations (ok, the chat stays put), profile, session, TTL, privacy and option writes (ok, unchanged). Which screen shows which break is an app-level observation, not something the demo checks.

`TGDemoRefuseOutwardAction` (`demo/app`) stays app-side. Its target is unchanged: once `x-fake-effect: write` is in the interface, its guards are derived from the annotations.

## 10. Stages

- Stage 0 (after the owner's go): the TDLib adapter writes the interface JSON from `td_api.tl`; the overlay format and its checks; the generated 501 table. Nothing is deleted.
- Stage 1: L1 for the mocked operations: annotations for the 87 operations (or the subset the services use), the responder, the update stream, the contract cases, the `backend` option, and the Telegram-demo target switched to `fake`. The old mock still builds until stage 2.
- Stage 2: delete the screen-based mock (`tg_demo_store`, `tg_demo_handlers`, `tests/demo/tg_demo_scenario_tests.m`, the scenario JSONL), once every annotated operation's contract case passes.
- Stage 3 (later): the L2 backend for libraries that are not update-driven. Not for Classicgram now.

No binding is needed for any of these stages. The binding worker's N1 to N8 requests for the demo are superseded by the annotations; the binding restoration continues for the UI generator (R1 to R4) only.

## 11. Armv7 packaging, and what this does not prove

- The generated responder, builders and world are Objective-C over Foundation. They compile into `tdjson-mock`, which links only Foundation, as now. No `TGClient` and no TDLib code.
- The app's generated TD model (263,132 lines of `.h` and `.m` in `build/generated`, measured earlier) is not linked into the mock. It stays in the host test.
- Not measured: the armv7 size with the generated builders. Stage 1 measures it on the first build.
- The fake proves that the app decodes and routes answers and updates built from our pinned `td_api.tl` (1.8.67). It does not prove that the TDLib binary on the device speaks that schema, and it does not prove the server's behaviour: ordering under load, flood waits, error codes beyond those returned, and updates a real account would receive. Stage 2 does not change that. Screen-level correctness is the look checks' job.

## 12. Faker and tools searched

- Lua fakers: the four LuaRocks and GitHub candidates from the earlier pass (`fast-faker`, `faker`, `faker2`, `lua-namegen`) were searched once in standard mode. Only `fast-faker`'s licence was confirmed; none was verified for seeding or size. Decision unchanged: a minimal seeded faker, `tools/demo/faker.lua`, with checked-in word lists.
- Prism, json-server, MSW, Hypothesis and Schemathesis were not searched online in this pass. From general knowledge: Prism generates responses from OpenAPI schemas, which is close to the interface format proposed here, but it runs on Node and does not know TDLib's TL schema. Neither that nor any of the others runs on iOS 6 armv7 or fits a build without a Node or Python runtime. They are references, not dependencies.

## 13. Decisions and open points

Decided by the coordinator (recorded):

1. Write answers: `ok` with no change for `ok` results; error 403 for object results.
2. Unbound (unannotated) mocked functions: a generated explicit 501, `demo: <type> is not mocked`. Never a static answer.
3. The Lua budget is not a hard 1,200. Keep it as small as the KEPT list allows; check scripts count.
4. `TGDemoRefuseOutwardAction` stays app-side for now; its guards are derived from the annotations once `x-fake-effect` lands.
5. `xmake-requires.lock` is never committed.
6. `xmake.lua` line 8 `os.raise` is fixed on `main` (`cbcbf302`).
7. The decoder entry point is verified (section 9).
8. The owner's architecture: the demo is a generator backend (`backend: real | fake`), with L1 for Classicgram and L2 as the library default.

Still open:

1. Confirm L1 for Classicgram. This revision recommends it; section 2.5 gives the costs.
2. The overlay's location: `tdlib/fake.json`, next to `td_api.tl`. Recommended, so the adapter owns its annotations.
3. Screen-level expectations (what a screen shows after an action): the demo no longer checks them. They belong to the look checks and the app's own tests. Confirm.
4. The entity set for Classicgram (section 3.2) is a proposal, to confirm in stage 0.
5. Content data (the word lists, the scene content, the 27 images) counted as data, not code. The owner's rule is zero hand-written code except the generator, so this revision counts them as data. Confirm.
6. The request and response log (earlier section 2.6): stage 0 or stage 1?
