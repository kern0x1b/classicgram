# Demo mock, phase 5: generated from the specs and the schema

Status: design only. No go, nothing built, no xmake run. The binding layer this design needs was removed (`uigen/docs/design.md` section 16; it bound four screens, none of them the chat list or the chat screen) and is being restored with an extended format by the bindback worker. Section 4 lists what the generator needs from that spec; the format is theirs to settle. Stage 0 (section 10) needs no binding.

Not record-and-replay: no real traffic is read at any stage, and no owner data enters the scenario.

## Summary (for the owner)

1. The whole mock is generated: request table, handlers, typed answers, world, manifest and contract cases. Inputs: the UI specs, the binding spec, `tdlib/td_api.tl` and the generated service layer.
2. Hand-written at runtime: the five C functions (`tdjson.m`, 35 lines), the answer queue (about 80 lines) and one generic indexed loader (about 140 lines). About 255 lines of Objective-C, under the 300 target.
3. No DATA table. The binding spec already says which request field keys which object and which fields a screen consumes. A second table would repeat it and drift.
4. Every required field of every answer has a source: the world object carries it, and the build checks every world object against the schema. A missing field is a build error. The generator has no default-value path.
5. The mock keeps no state. Writes answer by policy: `ok` results answer `ok` and change nothing; object results answer an error. Nothing the user does persists.
6. Lua: about 1,400 lines after the cut (2,904 now), check scripts included. The owner's rule is zero hand-written code except the generator, so the budget is not a hard 1,200; the aim is as small as the KEPT list allows (section 9).
7. Existing files: 1,519 lines of hand-written Objective-C are deleted (store, handlers, store header); 149 are kept (C functions and session, the session trimmed). 651 lines of scenario tests are deleted. No existing file becomes generated in place: generated outputs are new files in `build/generated/demo`, never committed.
8. Not built, not tested: the generator and the binding format do not exist yet.
9. An unbound mocked function gets a generated explicit 501, `demo: <type> is not mocked`, never a static answer (decided by the coordinator; section 13, point 2).
10. The proof is app versus our pinned schema (1.8.67). It is not the TDLib binary on the device and not the server (section 11).

## 1. Question and answer

Can the mock be generated from the original library? Yes, with one dependency. The schema alone gives the shapes: the request table, the answer types and the JSON conventions. It does not say which data a screen needs, or which request field a screen keys on. That comes from the UI specs and the binding spec. Without the restored binding, the generator can produce the request table and the typed builders, but not the world or the handlers.

The earlier draft's "hand-written state code" is removed from the plan. Writes are answered by policy (section 6), so no hand-written state remains.

## 2. Architecture

### 2.1 Inputs

- UI specs (uigen): screens, their DTOs, their delegate methods.
- Binding spec (restored, extended per section 4): each delegate method to a service operation, with request roles, response roles, effect, updates and navigation edges.
- `tdlib/td_api.tl`: 1,022 functions, the types, required and optional fields.
- The generated service layer: the app's service functions, generated from the same binding. The generator checks that each bound service exists there.
- Content data, not code: word lists (`tools/demo/words`, 183 lines in 17 files), media (`demo/media`, 27 JPEG files), scene parameters in the composer.

### 2.2 Outputs (`build/generated/demo`, never committed)

| File | Content | Source |
|---|---|---|
| `TGDemoRequestTable.m` | One entry per function in `td_api.tl` (1,022). A mocked function points to its handler; every other entry is a generated 501 `demo: <type> is not mocked`. | `td_api.tl`, binding |
| `TGDemoHandlers.m`, `.h` | One function per mocked function: key lookup by role, typed answer, 404 when the key is absent, write policy. | binding, world |
| `TGDemoTypes.m`, `.h` | Typed builders for the result types reachable from mocked functions. The closure measured 1,011 types in the earlier build check. | `td_api.tl` |
| `TGDemoScenario.m` | The world, one TDLib JSON object per C string, as now. | composer, schema check |
| `TGDemoIndexConfig.m` | Id keys per type (a message is keyed by `chat_id` and `id`); per list service its type, sort and scope. | binding, `td_api.tl` |
| `MANIFEST.h`, `.m` | Per screen: the requests it makes, the consumed fields with roles, counts and ids derived from the world. | binding, world |
| `TGDemoContractCases.m` | One case per mocked function (section 7). | binding, world |

### 2.3 Runtime (hand-written, the only non-generated code)

- `demo/mock/tdjson.m` (35 lines): the five exported C functions. Unchanged.
- `demo/mock/tg_demo_session.h`, `.m` (about 80 lines after the trim): the answer queue. It looks up the request table, echoes `@extra`, answers 500 when a handler throws, and enqueues the after-answer updates (N4).
- `demo/mock/tg_demo_index.h`, `.m` (about 140 lines, new): loads `TGDemoScenario`, indexes objects by `@type` and id (and by the declared keys), and implements the generic list operations: TDLib paging (`from_message_id`, `offset`, `limit`), the declared sort, the scope filter and the query filter. It holds no per-function code.

## 3. Where each answer's data comes from

The DATA table of the earlier draft (function to world path) is dropped. The binding spec already holds that information once, so a second table would repeat it.

Three kinds of answer:

- Object: a key role on a request field selects one world object (`getChat.chat_id` selects the chat with that id). The handler projects it through the result type's builder.
- List: a list service (N5) returns a vector of objects of its list type, sorted, limited to its scope, and windowed by the paging roles.
- Write: the policy in section 6. No world lookup.

Completeness replaces per-field sources:

- The generator checks every world object of type T against `td_api.tl`: every required field of T is present, recursively for nested required objects; int64 values are decimal strings; int53 values are numbers. A missing field is a build error naming the object and the field.
- An optional object field that the world omits is left out of the answer. The builder never writes a default.
- Derived fields (`is_outgoing`, the unread count, a chat's last message, the pinned position) are computed when the composer writes the world, and checked by the coherence checks (section 8, item 11). Handlers copy them and never compute them.

A request field with no role is ignored. A required request field with no role needs a sample in the binding (N7), or the build fails.

## 4. What the generator needs from the binding spec

The prototype (uigen design section 16) had R1 to R4. The generator needs these beyond them:

- N1 (extends R1): each `request_map` entry carries a role: `key:<type>` (an id that selects one object), `page:from`, `page:offset` or `page:limit` (TDLib paging), `scope:<name>` (chat id, saved topic, chat list), `filter:<kind>` (query text, pinned only), `echo` (`@extra`), or `literal:<value>` (fixed by the screen, for example `limit` 20). Unmapped request fields need no role.
- N2 (extends R1): each service entry names its result: `object:<type>`, `vector:<type>` or `ok`. The generator checks it against the result in `td_api.tl`.
- N3 (new): `effect`, `read` or `write`. The binding states it; the generator does not infer it from names.
- N4 (new): `after`, the update types enqueued after the answer, each with the world type it carries (`loadChats`: `updateNewChat` for each chat in the list). The app learns chats from updates before it reads them.
- N5 (new): `list`, `{type, sort: id-desc | position | date, scope}`. The paging algorithm lives once, in `tg_demo_index`; the binding names the list, not the rule.
- N6 (extends R2): navigation edges with the id carried: from screen, row or action, to screen, the parameter (for example `chatId`) and the entity type it must resolve to. Referential integrity follows: every id a screen can pass exists in the world and answers that screen's first call.
- N7 (new): for a required request field with no role, a `sample` value in the binding. The contract cases use it, so no hand-written list is needed.
- N8 (new): `count:<list>` roles on consumed response fields, so the MANIFEST counts come from the world, not from a literal.
- R3 (kept): explicit no-call marks for pure UI delegate methods. A delegate method with neither a binding nor a mark is a build error.
- R4 (kept, extended): schema lints for every entry. The service is in `td_api.tl` and in the generated service layer; every request path is a field of the request type; every response path is a field of the result type; every referenced DTO field exists.

## 5. The request table and the 501s

Generated from `td_api.tl`, one entry per function (1,022). Mocked entries point to a handler; the rest answer the generated 501 (`demo: <type> is not mocked`, as now). Lints: every mocked function is in the table; every binding entry is used by a screen or a test; the table has exactly one entry per schema function.

## 6. Writes, and the state the mock no longer keeps

The mock keeps no state. A write answers by a policy the generator emits from the binding's `effect` and the result type in `td_api.tl`:

- result `ok`: answer `ok` and change nothing. A toggle or a rename reverts on the next read.
- result an object or a vector: answer error 403 `demo: read-only`. The send, edit or forward shows an error.

Rejected: echoing the object as if it were saved. That is a fake success and would hide the drop.

Behaviour that no longer persists (the results below follow the schema's result types for the 87 functions as they are today):

- Opening a chat: the unread count stays (`viewMessages` returns ok).
- Send message (returns a message): no message appears; the send fails with the error.
- Edit text (returns a message) and forward (returns messages): error. Delete messages (ok): the messages stay.
- Reactions (`addMessageReaction`) and poll votes (`setPollAnswer`): ok, nothing is counted.
- Pin, unpin and unpin all (ok): the pinned message does not change.
- Chat list actions (pin chat, add to list, mark unread, read the list; ok): the chat stays where it was.
- Profile (name, bio, username), session termination, account TTL, privacy rules and options (ok): unchanged.
- Visible breaks: a screen that expects the new state after an action shows the old state (the chat list after a pin or a move, the reaction chip, the poll count, the sessions list after a terminate, the name after a rename), or an error alert where the write returns an object (send, edit, forward).
- Not affected: `TGDemoRefuseOutwardAction` in `demo/app`, which refuses outward actions on the app side. It stays app-side for now. Target: once the binding spec carries N3 `effect=write`, its guards are derived from the bindings (each write that must be refused outward is a binding entry), and the hand-written guard goes.

## 7. Contract tests, generated from the table

- `TGDemoContractCases.m` holds one case per mocked function: the function name; a sample request built by the generator (key roles from world ids, scope from a world object, `page:` from 0, offset 0 and limit 10, filter from a word-list line or the binding's sample, literals as given); the expected result (`object`, `vector` or `ok`); and the write policy.
- The host test runs each case through the session. It decodes the answer with the app's generated TD model, and asserts: the answer decodes; `@extra` is echoed; `@type` is the expected result, or `error` for an absent key and for writes. The request is schema-valid before it is sent, because the generator checked it.
- Decoder entry point, verified against the source. The answer path the app itself uses is `TDDecodeAnswer(json, resultClass, &error)` (`src/Wire/TD/TDAnswer.h` and `.m`); `TDDeliverAnswer` calls it on a decode queue. The contract driver calls it synchronously:

  ```
  Class request = NSClassFromString(@"TDGetChat");      // "TD" + capitalised function name, generated in build/generated/tdlib
  TDError *error = nil;
  id answer = TDDecodeAnswer(answerJSON, [request resultClass], &error);
  ```

  `resultClass` is a generated class method on each `TDFunction` subclass: `TDGetChat` returns `[TDChat class]` (`build/generated/tdlib/TDGenerated017.m`). For an `error` answer, `TDDecodeAnswer` decodes a `TDError` into `error` and returns nil. A failed decode is also reported through `TGDecodeFault`, which is expected in negative cases.
- Registry caveat: `TDClassForTypeName` (`build/generated/tdlib/TDRegistry.m`, declared in `src/Wire/TD/TDRegistry.h`) covers type names only; its table has no function names. So the request class comes from `NSClassFromString`, the pattern of `TGDemoDecodes` in `tests/demo/tg_demo_scenario_tests.m`, which is deleted with that file. A per-object check, when needed, is `[TDChat objectWithJSON:json error:&error]` (`build/generated/tdlib/TDStrictDecode.h`).
- The host test target compiles `build/generated/tdlib/*.m` and adds its directory to the include path (`tests/xmake.lua` lines 701 to 707), so the driver needs no new source path.
- `tests/demo/tg_demo_tests.m` (160 lines) stays. It tests the five C functions and the queue. Its 501 case reads the generated table.
- `tests/demo/tg_demo_scenario_tests.m` (651 lines) is deleted. Its expectations come from the manifest, and its decode helpers move into the generated driver.
- The test proves the app decodes the answer. It does not prove the screen shows it correctly; that needs the look checks and a device run, which this design does not cover.

## 8. Build-time checks (each is an error)

1. Every binding service is in `td_api.tl` and in the generated service layer (R4).
2. Every request path is a field of the request type; every response path is a field of the result type; every DTO field referenced exists.
3. Every request role is one the generator knows; every `key:` role names a type that has index keys.
4. Every required field of every reachable result type has a source: each world object of that type carries it (section 3, completeness).
5. Every world object's `@type` is a constructor in `td_api.tl`; int64 values are decimal strings; no unknown fields.
6. Every list service declares its type, sort and scope (N5).
7. Every mocked function is in the request table, and the table has 1,022 entries, one per schema function.
8. Every delegate method has a binding or a no-call mark (R3), and every binding is used by a screen or a test.
9. Every navigation edge's target id exists in the world and answers the first call of its screen (N6).
10. Every MANIFEST count is computed over the world. No literal count is written in a test; this rule moves from `check_counts.lua` into the generator.
11. Coherence, kept from `check_world.lua`: every unread count equals the incoming messages after the read mark; every chat's last message is its newest message; `is_outgoing` equals "sender is the account"; no text repeats within 10 messages; reactions come only from the set the chip draws.
12. Write policy: a write with an object result has its error text in the policy table, and no write answers with an object.
13. No default path: the generator emits no literal field value. The only literals are the TDLib error texts in its one table.

## 9. Line budgets

Hand-written Objective-C at runtime: target 255 (`tdjson.m` 35, session about 80, index about 140). Under 300.

Lua, measured now and planned:

| File | Now | Target | Decision and reason |
|---|---|---|---|
| `tools/demo/faker.lua` | 64 | 64 | Keep: the seeded generator and the word lists; the only faker. |
| `tools/demo/media.lua` | 95 | 95 | Keep: media manifest and JPEG checks. |
| `tools/demo/compose.lua` | 1,224 | about 400 | Rewrite: scene engine and per-type values. The explicit `CHATS` table and the mix machinery go. |
| `tools/demo/generate.lua` | 382 | about 400 | Rewrite: the one generator (schema, binding, every emitter). Absorbs `mocked.lua`, `request_table.lua` and `write_world.lua`. |
| `tools/demo/typed.lua` | 237 | about 180 | Keep, trimmed: the typed-builder emitter. |
| `tools/demo/check.lua` | 212 | about 120 | Rewrite: media checks only. Scenario checks move into `generate`. |
| `tools/demo/check_world.lua` | 246 | about 150 | Rewrite: coherence checks only (section 8, item 11). |
| `tools/demo/check_counts.lua` | 135 | 0 | Delete: folded into `generate` (item 10). |
| `tools/demo/check_requests.lua` | 49 | 0 | Delete: replaced by the `generate` lints (items 1, 7). |
| `tools/demo/check_typed.lua` | 42 | 0 | Delete: the generated builders compile, and the contract cases cover them. |
| `tools/demo/mocked.lua` | 91 | 0 | Delete: the mocked list comes from the binding. |
| `tools/demo/request_table.lua` | 110 | 0 | Delete: folded into `generate`. |
| `tools/demo/write_world.lua` | 17 | 0 | Delete: it writes the JSONL that stage B removes. |
| **Total** | **2,904** | **about 1,400** | Check scripts are in this total. Not a hard 1,200 (owner's rule); kept as small as the KEPT list allows. Further cuts in `compose` or `generate` depend on the binding reader's size, unknown until the format is fixed. |

Checked-in data, not code, and outside the Lua count: word lists 183 lines (17 files); media 27 JPEG files, `manifest.tsv` 27 lines and `SOURCES.md` 219 lines; scenario JSONL 620 lines (20 files), removed in stage B once the generated world passes the same checks.

Measured now (the earlier table was stale: store 744 to 871, handlers 396 to 580, composer 640 to 1,224, tests 515 to 823, scenario 544 to 620; the check scripts, 684 lines, were added since): hand-written mock Objective-C 1,668; Lua tools 2,904; tests 823; app and config 39; scenario 620; word lists 183; media text 246; README 478; this document.

## 9b. Inventory of every existing demo file

| File | Lines | Decision | Reason |
|---|---|---|---|
| `demo/README.md` | 478 | Keep, update | The demo's documentation. |
| `demo/phase5-design.md` | 223 | Keep | This design. |
| `demo/app/TGDemoSupport.h`, `.m` | 4, 19 | Keep | App side, refuses outward actions. Not part of the mock. Stays app-side; target in section 6 (decided, section 13, point 7). |
| `demo/config/api_id.h`, `tg_config.h` | 9, 7 | Keep | Demo build configuration; not generated. |
| `demo/mock/tdjson.m` | 35 | Keep | The five exported C functions. |
| `demo/mock/tg_demo_session.h`, `.m` | 27, 87 | Keep, trim to about 80 | The answer queue. |
| `demo/mock/tg_demo_store.h`, `.m` | 68, 871 | Delete (stage B) | Hand-written state. Its read paths move to `tg_demo_index`; the rest is dropped. |
| `demo/mock/tg_demo_handlers.m` | 580 | Delete (stage A, per function) | 87 hand-written handlers, replaced by generated `TGDemoHandlers.m`. |
| `demo/mock/tg_demo_index.h`, `.m` | new, about 140 | New | The generic loader and indexer (section 2.3). |
| `demo/media/*.jpg` (27 files) | binary | Keep as data | The images the generator picks by role. |
| `demo/media/manifest.tsv` | 27 | Keep as data | Read by `media.lua` and `check.lua`. |
| `demo/media/SOURCES.md` | 219 | Keep | Licence and source record for the images. |
| `demo/scenario/*.jsonl` (20 files) | 620 | Delete (stage B) | Composer output. The world is generated at build; the file stays until the generated world passes the same checks. |
| `tools/demo/*.lua` (13 files) | 2,904 | See section 9 | Keep 3, rewrite 4, delete 6. |
| `tools/demo/words/*.txt` (17 files) | 183 | Keep as data | Word lists for the faker. |
| `tests/demo/tg_demo_tests.m`, `.h` | 160, 12 | Keep | C-function and queue tests; the 501 case reads the generated table. |
| `tests/demo/tg_demo_scenario_tests.m` | 651 | Delete | Scenario and state assertions, replaced by the contract cases and manifest-derived checks. |

Edits outside `demo/`, not counted: `xmake.lua` (the demo target's file list at lines 559 to 568 and 620 to 621, and the checks at 809 to 813); `tests/xmake.lua` (lines 492 to 497 and 761 to 767); `tests/host_tests_main.m` (lines 3694 to 3697, the scenario case table). They change to the generated outputs.

## 10. Stages

- Stage 0 (no binding needed; after the owner's go): `TGDemoRequestTable` generated from `td_api.tl` (1,022 entries, 501 for the unmapped); typed builders for the closure; the schema checks on the world; the coherence checks. The hand-written handlers and store keep running until stage A. Nothing is deleted in stage 0.
- Stage A: handlers, index config, world and MANIFEST for the bound screens, from N1 to N8 and R1 to R4. The hand-written handler for each function is deleted when its binding and contract case pass.
- Stage B: every mocked function is bound (or drops to a 501, section 13, point 2). The scenario JSONL, `tg_demo_store` and `tg_demo_handlers` are deleted. The write policy of section 6 applies to every write.

Coverage fact: the prototype bound four screens (Business Location, Similar Bots, Close Friends, Business Start Page), none of them the chat list or the chat history. Most of the chat functions (list, history, send, edit, forward, delete, pins, reactions, polls, read marks) need bindings from the restored layer before stage A can remove their hand-written handlers.

## 11. Armv7 packaging, and what this does not prove

- The generated request table, builders, handlers and world are Objective-C over Foundation. They compile into `tdjson-mock`, which links only Foundation, as now. No `TGClient`, no TDLib code.
- The app's generated TD model (263,132 lines of `.h` and `.m` in `build/generated`, measured earlier) is not linked into the mock. It stays in the host test.
- Not measured: the armv7 size with the generated builders. Stage 0 measures it on the first build.
- The fake proves that the app decodes and renders answers built from our pinned `td_api.tl` (1.8.67). It does not prove that the TDLib binary on the device speaks that schema, and it does not prove the server's behaviour: ordering under load, flood waits, error codes beyond those returned, and updates a real account would receive. Stage B does not change that.

## 12. Faker and tools searched

- Lua fakers: the four LuaRocks and GitHub candidates from the earlier pass (`fast-faker`, `faker`, `faker2`, `lua-namegen`) were searched once in standard mode. Only `fast-faker`'s licence was confirmed; none was verified for seeding or size. Decision unchanged: a minimal seeded faker, `tools/demo/faker.lua`, with checked-in word lists.
- Prism (dynamic mode), json-server, MSW, Hypothesis and Schemathesis were not searched online in this pass. From general knowledge: Prism generates responses from OpenAPI schemas, json-server is a stateful REST fake, MSW intercepts requests in the browser, and Hypothesis and Schemathesis generate and test from schemas. None reads TDLib's TL schema, none runs on iOS 6 armv7, and all need a Node or Python runtime at build time. They are references for the design, not dependencies.

## 13. Decisions and open points

Decided by the coordinator (recorded here):

1. Write answers: `ok` with no change for `ok` results; error 403 for object results (section 6).
2. Unbound mocked functions: a generated explicit 501, `demo: <type> is not mocked`. Never a static answer.
3. Lua budget: not a hard 1,200. Keep it as small as the KEPT list allows. Check scripts count, and they are in the section 9 total.
6. Decoder entry point: verified and recorded in section 7 (`TDDecodeAnswer` with the function's `resultClass`).
7. `TGDemoRefuseOutwardAction` stays app-side for now. Target: its guards are derived from the bindings once N3 `effect=write` lands (section 6).
8. `xmake-requires.lock` is never committed (it holds machine paths). It stays modified and uncommitted.
9. `xmake.lua` line 8 `os.raise` is fixed on `main` (`cbcbf302`). Not part of this change.

Still open:

4. Content data (183 word-list lines, scene parameters, 27 images): counted as data, not code? The coordinator's rule is "zero hand code except the generator", so this doc counts them as data. Confirm.
5. The request and response log (earlier section 2.6): part of stage 0 or stage A?

Stage A waits for the restored binding spec (bindback worker, `6dc31fd8`, records N1 to N8) and the coordinator's "go". No xmake run and no code change until then.
