# TDLib schema and generated models

`td_api.tl` is TDLib's own schema, vendored unmodified from the commit named in `PIN` (line 1), with the
file's sha256 on line 2. The `tdlib` package in `xmake.lua` builds the same commit; generation refuses to run
when the three disagree.

From the schema `tools/tdlib` generates one Objective-C class per TL constructor (`TDMessagePhoto`), one request
class per function (`TDGetChat`), and for every abstract type a `kind` enum (`TDMessageContentKind`) so a
`switch` can name the variants it handles. Decoding reads only the types an answer or an update
can contain; encoding only the types a request can carry. Output goes to `build/generated/tdlib` and is never
committed. The hand-written runtime is in `src/Wire/TD`.

## Updating TDLib

```
xmake lua tools/tdlib/update.lua <40-digit commit>
git diff tdlib/td_api.tl
```

The diff is the list of what Telegram changed. Then point the `tdlib` package in `xmake.lua` at the same commit
and build. A new variant falls through the `default` of a `switch` without a warning, so `tools/tdlib/variants.lua`
and its host test (see Checks) say which new variants no flatten source names.

## Typed answers

`[client sendFunction:request typedCompletion:^(id result, TDError *error) { ... }]` sends the same raw request as
`sendFunction:completion:`, and calls back with the answer decoded as `[[request class] resultClass]`. Use it for
new code; a completion that needs the raw dictionary keeps using `sendFunction:completion:`.

- Call it on the main thread, as with `sendFunction:completion:`.
- The answer is decoded with `objectWithJSON:` on the serial queue `TDAnswerDecode`, never on the main thread.
- The completion runs on the main queue. Typed completions arrive in the order the answers arrived.
- A typed completion runs one main-queue turn after the answer arrives, so a request sent from inside one is not
  yet in flight on the same turn.
- An error answer arrives as a `TDError` with a nil result and the code and message TDLib sent. An empty message is
  passed on unchanged; a caller that shows it picks its own text.
- An answer whose `@type` is not the result class, or an unknown variant of an abstract result class, arrives as a
  `TDError` with code 500 and the message `unexpected answer <type>`. Without a type it is `unexpected answer`.
  It never arrives as a partial result.
- Timeouts and account switches arrive as the same synthesized errors that untyped completions get.

## Checks

```
xmake lua tools/tdlib/selftest.lua
xmake lua tools/tdlib/coverage.lua tdlib/td_api.tl .
```

The first tests the parser, naming rules and emitters. The second lists the updates, functions and variants
that `src` never names.

`switch_sources` in `tests/xmake.lua` compiles the two switches that must name every variant with `-Werror=switch`:
`TGUpdateRoute.m` and the translation entity switch in `TGFlattenTranslationAnswer.m`. Other switches over a `kind`
name what they handle and end in `default`.

```
xmake lua tools/tdlib/variants.lua
xmake lua tools/tdlib/variants.lua known
```

The first writes `build/generated/coverage`: `TGVariantCoverage.inc` with the counts and the variants added since
the pin that no flatten file names, and `unmentioned.txt` with every variant no file under `src/Wire/Flatten`
names. The host test `flatten_variant_coverage_added_variants_are_named` fails for each of the added ones. Name the variant in `src/Wire/Flatten`,
or run the second command once it is handled elsewhere; that rewrites `tdlib/KNOWN` with the pin on line 1 and
every variant at that pin.
