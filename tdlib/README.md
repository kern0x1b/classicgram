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
"$REVENANT_PATH/xmakew" l -P . tools/tdlib/update.lua <40-digit commit>
git diff tdlib/td_api.tl
```

`tdlib/td_api.tl` is replaced only by `tools/tdlib/update.lua`, never edited by hand. The diff is the list of what
Telegram changed. Then point the `tdlib` package in `xmake.lua` at the same commit and build. A switch over a `kind`
has no `default` (AGENTS.md), so a new variant is a compile error in the two switches that carry `-Werror` (see
Checks), and a `-Wswitch` warning at every other switch over a `kind`. `tools/tdlib/variants.lua` and its host test
(see Checks) say which new variants no flatten source names.

## Strict decoding

Every decodable class has two entry points. `objectWithJSON:` is lenient: a wrong-typed field reads as 0, NO, `@""`
or nil. Only the runtime's field readers and the `TGClient` files still call it.
`objectWithJSON:error:` is strict and
returns nil with an error for the first problem it finds, so a caller never receives a value that was defaulted
silently. `decodeJSON:source:` wraps the strict entry point and reports a failure as a `TGDecodeFault`; call sites use
it. A record of booleans also has `objectWithFlags:`, which takes a dictionary holding every flag and decodes it
strictly: a missing or non-boolean flag is a fault and the result is nil.

The rule the strict entry point applies, in the order it checks:

- The object must be a JSON object whose `@type` is the class's constructor name, or an abstract type's known variant.
  An abstract type whose `@type` is missing or unknown fails with `<Type> unsupported variant <name>`.
- Every field the schema declares must be present, except an object-typed field: TDLib omits an absent optional object,
  so a missing key there reads as nil. Any other missing field means the JSON does not match the pinned schema: the
  decode fails with `<Type> is missing field <name>`. Nothing is defaulted: a missing `int64` is not zero, and a
  missing string or vector is not empty.
- A field that is present must have the JSON type of its schema type: `int32`, `int53` and `double` are numbers;
  `int64` is a decimal string, because TDLib writes 64-bit ids as strings, and a number is rejected; `Bool` is a
  boolean; `string` and `bytes` are strings; a vector is an array of its element type, checked element by element;
  an object-typed field is an object.
- An object-typed field that is JSON `null` is an absent object, because TDLib writes `null` for an absent optional
  object: it is valid, and the field reads as nil, as it does when the key is missing. A `null` anywhere else is a
  wrong type.
- A nested object is checked by its own strict decoder, and its error is wrapped with the parent field's path, so
  the message reads from the outside in: `TDFormattedText.entities[0]: TDTextEntity.type expected object, got string`.

An error is a `TDError` with code 500 and a message that names the type, the field path, the expected JSON type and
the actual JSON type. The strict check covers JSON types only; it does not check that an `int32` fits in 32 bits.

## Typed answers

`[client sendFunction:request typedCompletion:^(id result, TDError *error) { ... }]` sends the same raw request as
`sendFunction:completion:`, and calls back with the answer decoded as `[[request class] resultClass]`. Use it for
new code; a completion that needs the raw dictionary keeps using `sendFunction:completion:`.

Each function has one sender, a typed one: `[client tdGetMessageWithChatId:messageId:completion:]`. It decodes its answer
with `objectWithJSON:error:` (see below), so a malformed answer reaches the completion as its `TDError`. There is no second
sender for the same function.

- Call it on the main thread, as with `sendFunction:completion:`.
- The answer is decoded with `objectWithJSON:error:` on the serial queue `TDAnswerDecode`, never on the main thread.
- The completion runs on the main queue. Typed completions arrive in the order the answers arrived.
- A typed completion runs one main-queue turn after the answer arrives, so a request sent from inside one is not
  yet in flight on the same turn.
- An error answer arrives as a `TDError` with a nil result and the code and message TDLib sent. An empty message is
  passed on unchanged; a caller that shows it picks its own text.
- An answer that fails the strict decode arrives as a `TDError` with code 500, a nil result and the decoder's message:
  a wrong field type (`TDFormattedText.text expected string, got number`), an answer of another `@type`
  (`TDFormattedText expected @type formattedText, got messageExpiredPhoto`), an unknown variant of an abstract result class
  (`TDMessageContent unsupported variant <type>`) or a non-object (`TDFormattedText expected object, got array`). It is also
  recorded as a decode fault with source `TGDecodeSourceAnswer`. It never arrives as a partial or defaulted result.
- Timeouts and account switches arrive as the same synthesized errors that untyped completions get.

## Decode faults

`TGDecodeFault` (`src/Wire/TD/TGDecodeFault.h`) is the one place a decode failure is reported. A record holds the class
name, the source (`TGDecodeSourceUpdate`, `TGDecodeSourceAnswer`, `TGDecodeSourcePersisted` or `TGDecodeSourceLocal`), the
strict decoder's reason with its field path and both JSON types, and the time. The last 64 records are kept in memory;
one handler can be installed with `setHandler:`, and while none is set each record is also logged with `NSLog`.

`[TDObject decodeJSON:json source:source]` (`TDObject+Decode.h`) decodes with `objectWithJSON:error:`. An absent value
(nil, or JSON null) returns nil and is not a fault: the caller decides what absence means, and says so in the code. A
present value that fails the strict decode returns nil and records a fault. Nothing returns a defaulted object.

On a harness build, `telegramdev://faults` writes the ring to `faults.txt` in the app's Caches directory: a count line,
then one line per record with its Unix time in seconds, source, class and reason. It is passcode-locked like every other harness command.

## Checks

```
"$REVENANT_PATH/xmakew" l -P . tools/tdlib/selftest.lua
"$REVENANT_PATH/xmakew" l -P . tools/coverage/coverage.lua
```

The first tests the parser, naming rules and emitters. The second is the feature coverage report: it lists the
functions, updates and other schema items that `src` never names, and `--check` is the gate.

The generated `TGUpdateRoutes.m` turns `-Wswitch` into an error by pragma. `switch_sources` in `tests/xmake.lua` compiles
the translation entity switch in `TGFlattenTranslationAnswer.m` with `-Werror=switch`. Both must name every variant.
Other switches over a `kind` name every variant they handle and have no `default`, so a new variant shows as a
`-Wswitch` warning at each of them.

```
"$REVENANT_PATH/xmakew" l -P . tools/tdlib/variants.lua
"$REVENANT_PATH/xmakew" l -P . tools/tdlib/variants.lua known
```

The first writes `build/generated/coverage`: `TGVariantCoverage.inc` with the counts and the variants added since
the pin that no flatten file names, and `unmentioned.txt` with every variant no file under `src/Wire/Flatten`
names. The host test `flatten_variant_coverage_added_variants_are_named` fails for each of the added ones. Name the variant in `src/Wire/Flatten`,
or run the second command once it is handled elsewhere; that rewrites `tdlib/KNOWN` with the pin on line 1 and
every variant at that pin.
