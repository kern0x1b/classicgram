# Demo mock, phase 5: generated from the schema and the screen specs

Status: design only. Nothing here is built, and there is no go. This design rested on the binding layer prototype (worker 9d4fbc63), which was removed (`uigen/docs/design.md` section 16). The binding entries, the R1 to R4 interfaces and stage A below describe that removed layer and need redesign before any go.
Committed in `demo/` as a design document. Not record-and-replay: no real traffic is read at any stage, and no owner data enters the scenario.

## Summary (10 lines, for the owner)

1. Yes for the request table, the explicit 501 table, the answer shapes and the TDLib JSON conventions: all generated from `tdlib/td_api.tl` (1,022 functions).
2. No for state behaviour (send, edit, delete, forward, reactions, poll votes, pins, read marks, drafts): hand-written, as now.
3. Build time: the schema yields a request table with an explicit 501 for every non-mocked function, plus lints (every mocked function exists; every spec entry is used).
4. Answers come from generated typed builders, filled from the scenario, which a seeded faker writes (seed 20261101).
5. Faker: none of the four Lua candidates is verified for licence, size and seeding together. Write a minimal seeded faker with checked-in word lists.
6. The world and the manifest come from the screen specs plus the binding spec, not from field names. Stage A covers the screens with bindings; stage B covers all.
7. Lines: the demo today is about 3,430 checked-in lines (1,335 Objective-C mock, 1,014 Lua tools, 515 tests, 544 JSONL). Phase 5 adds about 1,500 hand-written lines. Checked-in lines go up; what improves is regeneration on schema change, not size.
8. The proof is app-versus-our-pinned-schema, not schema-versus-the-real-binary, and not the server's behaviour.
9. Needed from the binding layer: a binding entry per delegate method (service, field maps, field roles), navigation edges between screens, and lints against the schema. Worker 9d4fbc63 owns the format.
10. Next: the owner's go for stage A, after commit 4 lands. No build before it.

## 1. Question and answer

Can the demo library be generated from the original library? Partly, and the part that generates is the part that is
easy to get wrong by hand:

- Generated from `tdlib/td_api.tl`: the request table, the 501 table, the answer shapes (typed builders), the JSON
  conventions (omitted absent objects, int64 as strings, `@extra` echoed), and the validation of every scenario line.
- Generated from the screen specs and the binding spec: which requests each screen makes, which fields it consumes and
  in what role, and therefore which fake data is needed and the MANIFEST.
- Hand-written: state behaviour, and the choice of what a screen should show (the scenario's content, which the seeded
  generators produce).

It is not record-and-replay. Nothing reads a real account, a real server or real traffic. A recording would copy the
owner's chats into the scenario, which is the failure this design avoids.

## 2. The pieces

### 2.1 Request table and 501s (from `td_api.tl` alone)

- A generator reads `tdlib/td_api.tl` and emits one entry per `---functions---` constructor: 1,022 entries.
- Each entry is either mocked (a handler is named in the hand-written table) or an explicit generated 501 with the
  message `demo: <type> is not mocked`.
- Lints, run at build time, fail the build when:
  - a mocked function does not exist in the schema;
  - a spec entry (a mock or a binding) is not used by any screen or test;
  - a function's generated 501 entry is missing (every function must have one entry).
- A new function in a schema bump appears as a generated 501 until someone marks it mocked or a binding names it.

### 2.2 Typed answers (from `td_api.tl` and the scenario)

- The generator emits one builder per result type reachable from a mocked function. Each builder takes the typed
  fields and returns the TDLib JSON dictionary. Absent object fields are left out; int64 fields are written as strings.
- Builders take their values from the scenario. A builder does not invent values: a missing required value is a build
  error, not a default.
- The mock stays Foundation-only. The app's generated TD model (263,132 lines of `.h` and `.m` in `build/generated`,
  measured) is not linked into the mock. The host test decodes the mock's answers through those classes, as now.

### 2.3 Scenario validation at build time

- `tools/demo/generate.lua` already checks each scenario line against the schema: constructor names, unknown fields,
  field types, int64 as strings. Phase 5 keeps that and adds: each scenario object must be a type a builder can return,
  and each required field must come from the scenario, the faker, or a binding role.

### 2.4 Faker

Search, first, as the owner asked:

| Candidate | Licence | Size | Seeding | Verdict |
|---|---|---|---|---|
| `fast-faker` (LuaRocks, redneath) | MIT (rockspec) | not measured; bundles en_US, pt_BR, fr_FR locale data | not verified | Confirmed licence, but a dependency and locale data we do not need. Unverified seeding. |
| `faker` (LuaRocks, hectorvido) | not verified | not measured | not verified | The original lua-faker. Unverified. |
| `faker2` (LuaRocks, BakhtinArtem) | not verified | not measured; about 5 downloads | advertises seed support | New, with no licence shown. Unverified. |
| `lua-namegen` (LukeMS, GitHub) | not verified | not measured | not verified | Syllable rules for names; no lorem text. |

Sources: the LuaRocks package pages for fast-faker, faker and faker2 (search results, not opened), and the LuaNameGen
repository (search result, not opened). The search was run once, in standard mode. Licences other than fast-faker's
were not verified.

Decision: write a minimal seeded faker, `tools/demo/faker.lua`, with checked-in word lists. The composer already has
`rand`, `pick` and the word lists for the current scenario. A library would add a dependency to get about 50
functions' worth of text, and none of the candidates is verified on the three things we need: licence, size, seeding.

Estimated size: faker 200 lines of Lua; word lists about 300 lines of text (first names, last names, nouns, verbs,
places, short phrases); generator and params as in 2.5.

### 2.5 Coherence

Each chat is a short scene, not a random bag of messages:

- A scene has participants (the account and one to four others), a topic (plans, news, photos, shopping, group
  logistics, small talk) and a length (20 to 50 messages).
- Each message picks a sender from the participants with weights. A reply names an earlier message in the same chat
  (within the last 10 messages), so reply chains resolve. Forwards copy a message from another chat of the same scene.
- Media come from the topic: a trip scene has photos of the trip and an itinerary file; a shopping scene has a link
  with a preview.
- Dates increase within a chat. Unread counts follow from the read marks: the unread count is the number of incoming
  messages after the last read message, so the chat list and the history agree.
- Reactions are added by participants other than the sender. Edits and pins are assigned to specific messages.
- Each chat has its own seed, derived from the world seed and the chat's index, so changing one scene does not change
  the others.
- Mix (target, checked by a test): about 60 percent small talk, 15 percent logistics, 10 percent media, 10 percent links
  with previews, 5 percent polls and pins.

### 2.6 Request and response log

- A bounded log in Caches (`demolog.jsonl`), at most 512 KB, rotated once. One line per request: `@type`, `@extra`,
  the answer's `@type` and code, and the time taken. Updates are logged with their `@type` only.
- A demo-only `telegramdev://demolog` dumps the log's last lines. It is compiled under `TG_DEMO` only, so the real
  harness target does not gain it. The scheme is shared with the real app (demo README, section 6, item 9).
- Tests read the log to check request order, not only the final state.

### 2.7 MANIFEST

- Generated at build time into `build/generated/demo/MANIFEST.h` and `.m`, typed: per screen, the requests it makes,
  the fields it consumes with their roles, and the counts and ids the scenario promises (chat count, pinned ids,
  unread total, archive count).
- Tests derive their expectations from the manifest. A hard-coded count in a test is a lint failure.
- Never committed. A schema change regenerates the world, the manifest and the tests together.

### 2.8 Honesty

The fake proves that the app decodes and renders responses built from our pinned `td_api.tl` (1.8.67). It does not prove
that the TDLib binary on the device speaks that schema, and it does not prove the server's behaviour: ordering under
load, flood waits, error codes beyond those we return, and updates the real account would receive. Stage B does not change
that.

## 3. The architecture correction: from the screen specs

The world and the manifest must come from what the screens do, not from guessing by field name.

Chain:

1. UI specs (generate UI, UI DTOs, delegates): the screens, their DTO fields and types, their delegate methods.
2. `td_api.tl`: the types and the services.
3. A BINDING spec (designed by worker 9d4fbc63): each delegate method linked to the generated library service it calls,
   with explicit field maps, hooks before and after, and the role of each consumed field.
4. The demo generator reads 1 to 3. It knows which library calls each screen makes and which fields each one consumes,
   so it generates the world for exactly those fields, takes referential integrity from the binding and the navigation
   arguments, and derives the MANIFEST from the screen specs.

### 3.1 Interfaces needed from the binding layer

- R1, per binding entry: `screen`, `delegate_method`, `service` (a `td_api.tl` function name), `request_map` (DTO field
  to request field path), `response_map` (response path to DTO field), `role` for each consumed field (id reference,
  display text, count, timestamp, flag, media reference, enum), and `hooks` (before and after method names).
- R2, navigation edges: which screen passes which id into which child screen (a chat row to the chat screen's `chatId`).
  Without these, referential integrity is guessed.
- R3, explicit "no library call" marks for pure UI delegate methods, so that a missing call is not confused with a
  missing binding.
- R4, schema lints for the binding: the service exists; every request path exists in the request type; every response
  path exists in the return type; every referenced DTO field exists.

### 3.2 What can be done today, from UI specs alone

- The 501 table and its lints (2.1): they need only `td_api.tl`.
- The typed builders for any result type (2.2): they need only `td_api.tl`.
- Scenario validation (2.3): already in place.
- The field list per DTO and its types: available from the UI DTOs.
- Not possible today: deciding which requests a screen makes, which fields it consumes, or which ids link screens. Any
  generator that did that from field names would be the guessing the owner ruled out.

## 4. Stages

- Stage 0 (no binding needed): the request table, the explicit 501s, the lints, the typed builders for mocked types,
  scenario validation. The mock keeps its hand-written state code.
- Stage A: the world and the manifest for the screens that have bindings (the migrated set), generated from R1 to R4.
  Every other screen gets its 501 or its existing scenario data. Needs the binding prototype.
- Stage B: all screens bound. The world is derived in full; the state behaviour is hand-written per group (send, edit,
  delete, forward, reactions, poll votes, pins, read marks, drafts).

## 5. Line counts (honest)

Measured today (`wc -l`):

| Part | Lines | Checked in |
|---|---|---|
| Mock: store 744, handlers 396, session 79, C ABI 35, headers 81 | 1,335 | yes |
| App side `demo/app` | 23 | yes |
| Generator `tools/demo/generate.lua` | 194 | yes |
| Media `tools/demo/media.lua` | 180 | yes |
| Composer `tools/demo/compose.lua` | 640 | yes |
| Tests `tests/demo` | 515 | yes |
| Scenario `demo/scenario/*.jsonl` | 544 (431 messages) | yes |
| App's generated TD model in `build/generated` | 263,132 (`.h` and `.m`, 75 `.m` files) | no |

Estimated for phase 5 (not built, so estimates):

| Part | Lines | Checked in |
|---|---|---|
| Request-table generator and lints | about 250 | yes |
| Generated 501 table (1,022 entries) | about 1,100 | no |
| Typed-builder generator | about 400 | yes |
| Faker `tools/demo/faker.lua` | about 200 | yes |
| Word lists | about 300 | yes |
| World generator, scenes and params | about 600 | yes |
| MANIFEST generator | about 150 | yes |
| Request/response log and `demolog` | about 150 | yes |
| State code (the current store and handlers, reorganised) | about 1,100 | yes |

The checked-in total goes from about 3,430 to about 4,300 lines, and the scenario JSONL (544 lines) is no longer checked
in. The owner's baseline was about 1,000 checked-in JSONL lines; the composer is already longer than the scenario it
writes. The gain is that a schema change regenerates the request table, the world, the manifest and the tests, and
the generated parts are never committed.

## 6. Armv7 packaging

- The generated 501 table, the typed builders and the world are plain Objective-C over Foundation. They compile into
  `tdjson-mock`, which links only Foundation, as now. No TGClient, no TDLib code.
- The app's generated TD model (263,132 lines) is not needed in the mock. It stays in the host test.
- Not measured: the armv7 build size with the generated builders. Stage 0 measures it on the first build.

## 7. Tools searched and why not used

- Prism (dynamic mode), json-server, MSW, Hypothesis and Schemathesis: not searched online in this pass. From general
  knowledge: Prism generates responses from OpenAPI schemas; json-server is a stateful REST fake over a JSON file;
  MSW intercepts requests in the browser; Hypothesis and Schemathesis generate data and test APIs from schemas. None
  reads TDLib's TL schema, none runs on iOS 6 armv7, and all of them need a Node or Python runtime at build time. They
  are references for the design, not dependencies.
- Lua fakers: the four candidates in 2.4.

## 8. Open points for the owner's go

1. Whether stage A waits for the binding prototype (9d4fbc63) or starts with stage 0 alone.
2. Whether `tools/demo/faker.lua` replaces the current composer's helpers, or sits beside them until stage A.
3. Whether the request/response log is part of stage 0 or stage A.
