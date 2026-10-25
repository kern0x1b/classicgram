# TDLib schema and generated models

`td_api.tl` is TDLib's own schema, vendored unmodified from the commit named in `PIN` (line 1), with the
file's sha256 on line 2. The `tdlib` package in `xmake.lua` builds the same commit; generation refuses to run
when the three disagree.

From the schema `tools/tdlib` generates one Objective-C class per TL constructor (`TDMessagePhoto`), one request
class per function (`TDGetChat`), and for every abstract type a `kind` enum (`TDMessageContentKind`) so a
`switch` without `default` warns when TDLib adds a variant. Decoding reads only the types an answer or an update
can contain; encoding only the types a request can carry. Output goes to `build/generated/tdlib` and is never
committed. The hand-written runtime is in `src/Wire/TD`.

## Updating TDLib

```
xmake lua tools/tdlib/update.lua <40-digit commit>
git diff tdlib/td_api.tl
```

The diff is the list of what Telegram changed. Then point the `tdlib` package in `xmake.lua` at the same commit
and build; every `switch` over a `kind` that no longer covers all variants warns.

## Checks

```
xmake lua tools/tdlib/selftest.lua
xmake lua tools/tdlib/coverage.lua tdlib/td_api.tl .
```

The first tests the parser, naming rules and emitters. The second lists the updates, functions and variants
that `src` never names.
