# Maintaining Telegram Classic

## What is committed, what is generated

| Path | Committed | Made by |
|---|---|---|
| `tdlib/td_api.tl`, `tdlib/PIN` | yes | `tools/tdlib/update.lua` |
| `src/Wire/TD`, `src/Wire/Flatten` | yes, hand-written | you |
| `build/generated/tdlib` (models, senders, registry) | no | `tools/tdlib`, at build time |
| `tools/coverage/allowlist.txt` | yes | you, or `--adopt` once |
| `build/coverage/COVERAGE.md` | no | `tools/coverage`, on every check |
| `tools/chat_events/spec.lua` | yes | you |
| `build/generated/chat_events` (`TGCMEventText`, coverage rows) | no | `tools/chat_events`, at build time |

## Chat event text

`TGCMEventText` is generated from `tools/chat_events/spec.lua`. Every `chatEventAction` class of the schema
is either covered there (a string key with the actor, target or field arguments it needs, a `choose` pair
on a field, or a named hand-written helper in `src/Wire/Flatten/TGFlattenChatManagement.m`) or listed under
`unsupported` with a reason. `xmake lua tools/chat_events/generate.lua --check` fails for a new action that is
in neither list, for a key whose arguments do not match `en.lproj`, and for a field the schema lacks.
Unsupported and unknown actions render the declared `ChatEvents.UnknownAction` text. A target that TDLib does
not resolve to a name renders the declared `ChatEvents.UnknownMemberName` text in its place; nothing is
substituted silently.

## From schema to coverage

1. `tdlib/td_api.tl` is TDLib's own schema. `tools/tdlib/schema.lua` parses it and `model.lua` names
   every class: `TDGetChat` for a function, `TDMessagePhoto` for a constructor, `TDMessageContentKindMessagePhoto`
   for its enum member, `tdGetChatWithChatId` for its generated sender.
2. `src` uses those names. `tools/coverage/coverage.lua` reads the same schema and the same naming
   functions, scans `src` for the names, and classifies every item.

## What counts as used

- Function: `src` names its request class `TD<Name>` or its sender `td<Name>With...` / `td<Name>Strict...`.
- Update: `src/TDLibClient/TGUpdateRoute.m` routes its kind to a group, or another file names the kind.
  Kinds routed to `TGUpdateGroupIgnored` are declared, not used.
- Message content, text entity, page block, chat action: `src` names the class or the kind constant.
- Bot-only functions and updates are left out; a user account cannot call them.
- Areas (`AREAS` in `coverage.lua`) are keyword lists on the name's words; no match means `other`.

## Checks

`xmakew check -P .` runs `feature-coverage`. It fails for every item that is neither used nor listed
in `tools/coverage/allowlist.txt` with a reason. Each run rewrites `build/coverage/COVERAGE.md`
with per-area totals and percentages, and the list of entries no longer needed.

```
xmake lua tools/coverage/coverage.lua          # print totals and write the report
xmake lua tools/coverage/coverage.lua --check  # the gate: fails on missing items
xmake lua tools/coverage/coverage.lua --adopt  # append reasons for current gaps, then review them
```

`--adopt` writes `name | not implemented: <area>` for each gap (sponsored items get the
no-advertising reason). It never edits existing lines, so run it only to accept gaps you have
reviewed.

## Adding a feature

1. Open `build/coverage/COVERAGE.md` or read the check output; find the item.
2. Implement it through the generated classes and senders. Use `TD` request objects and typed
   answers (`tdlib/README.md`). Name the class or sender in `src`, which marks it used.
3. For an update, add a `case` in `TGUpdateRoute.m` with a group, not `TGUpdateGroupIgnored`.
4. Delete its line from `allowlist.txt` if it was listed. Stale lines are reported, not failed.
5. Run `xmakew check -P .`.

## Declaring a gap on purpose

Add `name | reason` to `allowlist.txt`. The reason says why the gap is intended, for example
`deliberately never implemented: no advertising, see AGENTS.md`. "Not implemented yet" is
a gap, not a decision; leave it missing until someone decides.

## Updating TDLib

1. `xmake lua tools/tdlib/update.lua <40-digit commit>` rewrites `tdlib/td_api.tl` and `tdlib/PIN`.
2. Point the `tdlib` package in `xmake.lua` at the same commit and rebuild; generation refuses
   to run while the three disagree.
3. `git diff tdlib/td_api.tl` is the list of what Telegram changed.
4. `xmakew check -P .` fails on each new function, update or type. Implement it, or allowlist it
   with a reason. `tools/tdlib/variants.lua` lists new variants no flatten file names.
5. Commit the schema, the package pin and the allowlist change together.

## Limits

- Usage is a name match, not a call graph: a name that appears in `src` counts as used.
- Areas are a keyword guess; move a name by changing `AREAS`, not by editing the report.
