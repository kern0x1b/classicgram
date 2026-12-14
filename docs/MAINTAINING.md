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
| `tools/notifications/spec.lua` | yes | you |
| `build/generated/notifications` (`TGNotificationCatalog`) | no | `tools/notifications`, at build time |
| `scripts/baselines/notification-catalog.txt` | yes | `"$REVENANT_PATH/xmakew" l -P . tools/lint/lint.lua notification-catalog --counts`, then review |
| `tools/preferences/spec.lua` | yes | you |
| `build/generated/preferences` (`TGPreferences`) | no | `tools/preferences/generate.lua`, at build time |
| `screens/<area>/<name>.tsx`, `uigen.json`, `uigen.app.json` | yes | you; `tools/screens/register.lua` adds the manifest entry |
| `build/generated/uigen_screens/app` and `build/generated/uigen_screens/host` (`TG<Name>Content`, `TG<Name>Bridge`, `TG<Name>Controller`) | no | `library/uigen/generator/generate.lua`, at build time: `app` from `uigen.app.json`, `host` from every screen |

## Notifications

`tools/notifications/spec.lua` lists every `NSNotification` name the app posts or observes, and the typed fields of its
`userInfo` payload. `tools/notifications/generate.lua` turns it into `TGNotificationCatalog.{h,m}` at build time: a class
per name with `postObject:` (one keyword per field), `observe:`, `observeOnMainQueue:` and `observeObject:queue:block:`,
and a `…Payload` class with a readonly property per field. A missing or mistyped field is never substituted: the
observer does not call its block, and the fault goes to `TGNotificationCatalogSetFaultHandler` with the kind
`TGNotificationCatalogFaultPayload` (an `NSLog` line when no handler is set). A nil object passed for a required field
fails at the post, inside `NSMutableDictionary`. A TDLib update that fails its strict decode is not dispatched: the update
route records it in `TGDecodeFault` with the source `TGDecodeSourceUpdate` (the post itself is not sent). `TGDecodeFault` is the one sink for
decode faults of every source; see `tdlib/README.md`, "Decode faults".

- A name the app does not model yet is declared `unsupported = "<reason>"`; a system name the app observes is declared
  `system = true` with its own `class`.
- `"$REVENANT_PATH/xmakew" l -P . tools/lint/lint.lua notification-catalog` fails for a name that is not in the spec. Raw calls and `userInfo`
  subscripts outside the generated code are counted per file against `scripts/baselines/notification-catalog.txt`, which
  can only shrink: migrate the call, then lower the count with `--counts`.

## Screens

Every screen is one uigen TSX spec and one hand-written controller. The split holds for every screen, with no exceptions.

- The spec, `screens/<area>/<name>.tsx`, is the structure: sections, rows, titles, footers, status footers, bar items,
  and the getter or action each binding names. The subset it may use is described in `library/uigen/docs/parity.md`.
  The app's screen list is `uigen.app.json`; `uigen.json` holds the prefix (`TG`) and the output directory.
- uigen generates the rest at build time into `build/generated/uigen_screens/app` and `.../host`: `TG<Name>Content`, the protocol
  `TG<Name>Bridge` that the controller implements, and the generated `TG<Name>Controller` that owns the table. Nothing
  generated is committed. `library/uigen/docs/design.md` describes the generator.
- The controller, `src/Screens/<area>/TG<Name>ViewController.{h,m}`, is hand-written and holds all the logic:
  loading, saving, state, validation and what happens on an error. It conforms to `TG<Name>Bridge`. A data source
  that the controller owns is part of the controller.

Rules for the logic:

- A failed read sets an explicit failed state (`status.failed` in the spec, a `loadFailed` getter in the
  controller). It never becomes an empty list or a default value.
- Save stays disabled until the read has succeeded: `enabled = "canSave"` in the spec, with
  `TGFormCanSave` (`src/Utilities/TGFormSaveState.h`) deciding.

How to add a screen:

1. Write the spec `screens/<area>/<name>.tsx`, starting from a spec of the same shape in `screens/<area>/`.
2. Register it: `"$REVENANT_PATH/xmakew" l -P . tools/screens/register.lua <area> <name>` adds it to `uigen.app.json`.
   To check the one spec alone: `"$REVENANT_PATH/xmakew" l -P . tools/screens/check_screen.lua <scratch dir> screens/<area>/<name>.tsx`.
3. Build the harness once, `"$REVENANT_PATH/xmakew" build -P . -y Telegram-harness`, and read
   `build/generated/uigen_screens/app/TG<Name>Bridge.h` for the protocol.
4. Write `TG<Name>ViewController.h/.m` with a method for each protocol entry. Keep pure rules in a
   Foundation-only helper and host-test it under `tests/`.
5. Run the gates: `"$REVENANT_PATH/xmakew" build -P . -y host-tests`, `"$REVENANT_PATH/xmakew" run -P . -y host-tests`,
   `"$REVENANT_PATH/xmakew" build -P . -y Telegram-harness`, `"$REVENANT_PATH/xmakew" check -P .`. The check gate runs
   the `uigen-*` checks, `screens-self-test` and `table-controller-properties`.

## Hand-made screens

`tools/screens/screen_spec_gate.lua` refuses a view controller that is not a subclass of a generated controller, a
direct subclass of a UIKit view controller or one that owns a `UITableView` (creates it, or conforms to its data source or delegate; a weak reference is not ownership), unless it is listed here with the reason it
stays hand-made. A list, a form or a settings page is a spec; what is listed here is not one.

- `RootViewController`: the tab bar that holds the tabs and, on the iPad, the split between the chat list and the
  chat. It shows no content of its own.
- `TGAssetPicker`: picks several photos and videos from the library at once. `UIImagePickerController` of iOS 6 picks
  one item, so the grid of library thumbnails stays custom.
- `TGGifPickerViewController`, `TGBusinessStartPageStickerPickerViewController`: a grid of animated thumbnails from
  TDLib files. A spec builds table rows only, and a collection view is outside the app's rules (AGENTS.md). The start
  page picker hosts `TGStickerPanelView`, the panel the chat input uses.
- `TGBusinessLocationPickerViewController`: a full-screen map with a pin fixed at its centre, moved by dragging the
  map, as Maps drops a pin.
- `TGCallViewController`: the call screen, a fixed layout of the peer, the call state line and the call buttons. It
  has no rows.
- `TGVideoCaptureViewController`, `TGQRViewController`: the camera preview, for a round video and for a QR code.
- `TGMediaFullscreenController`: the full-screen photo and video pager with its own zoom and paging.
- `TGMediaSendPreviewViewController`: the media about to be sent, full screen (a picture or a video frame) with its caption field over it.
- `TGStoriesViewController`, `TGStoryAreaEditorViewController`: the full-screen story player and the editor that
  places areas on a story picture.
- `TGQuotePickerViewController`: selects a range of a message's text in a `UITextView` to quote.
- `TGPasscodeLockViewController`: the passcode lock over the whole app: a custom numeric keypad with a row of dots and a lockout timer.
- `TGWebViewController`, `TGWebAppViewController`, `TGPaymentWebViewController`: a `UIWebView` with its toolbar.

- `TGQuickReplyPreviewViewController`: a preview of the chat's own message bubbles, which are drawn by the chat
  layout (every message in a bubble, see AGENTS.md). A spec cannot draw a bubble, so it stays custom.
- `TGChatViewController`: the chat transcript, a table of messages drawn in bubbles, with its own scrolling and
  message loading. Bubbles are the chat layout's, not a spec's, so it stays custom.
- `TGMusicPlayerViewController`: the audio player. No iOS 6 system component plays TDLib audio (`MPMusicPlayerController`
  reads only the device library, `MPMoviePlayerViewController` takes video). The screen cannot be one spec because of
  the flip transition between the cover and the playlist and the two-column layout on iPad.

## Chat event text

`TGCMEventText` is generated from `tools/chat_events/spec.lua`. Every `chatEventAction` class of the schema
is either covered there (a string key with the actor, target or field arguments it needs, a `choose` pair
on a field, or a named hand-written helper in `src/Wire/Flatten/TGFlattenChatManagement.m`) or listed under
`unsupported` with a reason. `"$REVENANT_PATH/xmakew" l -P . tools/chat_events/generate.lua --check` fails for a new action that is
in neither list, for a key whose arguments do not match `en.lproj`, and for a field the schema lacks.
Unsupported and unknown actions render the declared `ChatEvents.UnknownAction` text. A target that TDLib does
not resolve to a name renders the declared `ChatEvents.UnknownMemberName` text in its place; nothing is
substituted silently.

## From schema to coverage

1. `tdlib/td_api.tl` is TDLib's own schema. `tools/lib/tdlib_schema.lua` parses it and `tdlib_model.lua` names
   every class: `TDGetChat` for a function, `TDMessagePhoto` for a constructor, `TDMessageContentKindMessagePhoto`
   for its enum member, `tdGetChatWithChatId` for its generated sender.
2. `src` uses those names. `tools/coverage/coverage.lua` reads the same schema and the same naming
   functions, scans `src` for the names, and classifies every item.

## What counts as used

- Function: `src` names its request class `TD<Name>` or its sender `td<Name>With...`, or a `services/*.lua` spec names the sender it forwards.
- Update: `tools/tdlib/route_spec.lua` routes its kind to a group, or another file names the kind.
  Kinds in the `Ignored` group are declared, not used.
- Message content, text entity, page block, chat action: `src` names the class or the kind constant.
- Bot-only functions and updates are left out; a user account cannot call them.
- Areas (`AREAS` in `coverage.lua`) are keyword lists on the name's words; no match means `other`.

## Preferences

Stored settings are declared once in `tools/preferences/spec.lua` and read and written through the
generated class `TGPreferences`, which the build makes in `build/generated/preferences`.

- A flat key (one scalar, a constant default, no validation) goes in `keys`: a `name`, the stored
  `key`, a `type` (`bool`, `int`, `double`, `int64` or `string`), and a `default` (only strings may
  omit it). `scope = "account"` scopes the key to the signed-in account.
- `durable = true` makes the generated setter synchronize at once. Use it when losing one write
  changes a security or launch decision, such as the passcode lockout counter or the signed-in
  flag. Every other key is written without a sync; `[TGPreferences flush]` runs on resign-active
  and on terminate.
- A key whose value must come from a closed list gets `valid = {...}` next to its `default`; the
  default is the never-set value and must be one of the listed values. Its getter is
  `<name>WithError:`: the stored value, the default when the key was never set, or nil with an
  error in `TGPreferencesErrorDomain` (code `TGPreferencesErrorInvalidStoredValue`, with the key and
  the stored value in `userInfo`) when the stored value is not listed. Nothing is coerced to the
  default. The caller passes that error to `reset<Name>AfterFault:`, which removes the value if it
  is still not listed, records it in `[TGPreferences faultRecords]` and returns YES once; the caller
  tells the user once when it returns YES. The setter raises for a value outside the list.
- A complex key (a dictionary, an array, or a family of runtime keys) stays hand-written. List it
  in `exceptions` with the files that read it and a reason. The reason is required.

```
xmakew lua -P . tools/preferences/generate.lua --check   # validates the spec
xmakew lua -P . tools/lint/lint.lua preferences          # the check; also run by `xmakew check -P .`
```

The lint fails on: an `NSUserDefaults` call in a file that no exception lists; a literal defaults
key that is neither in the spec nor an exception; a spec key written as a literal outside generated
code; two constants for one defaults key; and an exception that no listed file reads any more.

To add a key, edit the spec, run the check, then call `[TGPreferences <name>]` and
`[TGPreferences set<Name>:]`. Do not add a new `NSUserDefaults` read to a file outside the
exceptions.

## Checks

`xmakew check -P .` runs `feature-coverage`. It fails for every item that is neither used nor listed
in `tools/coverage/allowlist.txt` with a reason. Each run rewrites `build/coverage/COVERAGE.md`
with per-area totals and percentages, and the list of entries no longer needed.

```
"$REVENANT_PATH/xmakew" l -P . tools/coverage/coverage.lua          # print totals and write the report
"$REVENANT_PATH/xmakew" l -P . tools/coverage/coverage.lua --check  # the gate: fails on missing items
"$REVENANT_PATH/xmakew" l -P . tools/coverage/coverage.lua --adopt  # append reasons for current gaps, then review them
```

`--adopt` writes `name | not implemented: <area>` for each gap (sponsored items get the
no-advertising reason). It never edits existing lines, so run it only to accept gaps you have
reviewed.

## Adding a feature

1. Open `build/coverage/COVERAGE.md` or read the check output; find the item.
2. Implement it through the generated classes and senders. Use `TD` request objects and typed
   answers (`tdlib/README.md`). Name the class or sender in `src`, which marks it used.
3. For an update, add its kind to a group in `tools/tdlib/route_spec.lua`, not to `Ignored`.
4. Delete its line from `allowlist.txt` if it was listed. Stale lines are reported, not failed.
5. Run `xmakew check -P .`.

## Declaring a gap on purpose

Add `name | reason` to `allowlist.txt`. The reason says why the gap is intended, for example
`deliberately never implemented: no advertising, see AGENTS.md`. "Not implemented yet" is
a gap, not a decision; leave it missing until someone decides.

## Updating TDLib

1. `"$REVENANT_PATH/xmakew" l -P . tools/tdlib/update.lua <40-digit commit>` rewrites `tdlib/td_api.tl` and `tdlib/PIN`.
2. Point the `tdlib` package in `xmake.lua` at the same commit and rebuild; generation refuses
   to run while the three disagree.
3. `git diff tdlib/td_api.tl` is the list of what Telegram changed.
4. `xmakew check -P .` fails on each new function, update or type. Implement it, or allowlist it
   with a reason. `tools/tdlib/variants.lua` lists new variants no flatten file names.
5. Commit the schema, the package pin and the allowlist change together.

## Analysis tools

Two scanners are run by hand. No check gates on them.

- `"$REVENANT_PATH/xmakew" l -P . tools/dupes/dupes.lua [src] [param|exact]` prints the duplicated-code report over `src`: the instances of
  windows of 40, 60 and 100 lines, then the largest classes of 60 lines. `selftest` checks the scanner.
- `"$REVENANT_PATH/xmakew" l -P . tools/unused/unused.lua resources` lists the localization keys and the images that nothing names;
  `symbols` prints the symbol sites it scans. `selftest` checks its rules.

## Source layout

Nothing generated is committed to `src`. Build-time output is in `build/generated`, from the specs in the table
above and `tdlib/td_api.tl`. The folders in `src` and what they may import (`tools/lint/layer_imports.lua`, rank in
brackets; a file may import only the same or a lower rank):

| Folder | Holds | Rank |
|---|---|---|
| `src/Model`, `src/Wire/Types` | immutable `TG*` models | 0 |
| `src/Stores`, `src/Layout`, `src/Theme`, `src/Utilities` | state caches, geometry helpers, theme, helpers | 1 |
| `src/Wire` (`TD`, `Flatten`, `Message`, `Background`) | TDLib runtime, TD to view-model text, message presentation | 2 |
| `src/Views` | UIKit views and the table kit | 2 |
| `src/Media`, `src/Storage`, `src/Calls`, `src/Services`, `src/Companions` | media, storage, call state, TDLib service facades | 2 |
| `src/TDLibClient` | `TGClient`, category senders, TD to app derivations | not ranked |
| `src/CallsEngine` | WebRTC session (`.mm`) | not ranked |
| `src/Screens/<area>` | one folder per `screens/<area>`: controllers, cells, items | 5 |
| `src/App` | entry point, coordinators, debug harness | 5 |
| `src/Resources` | config, images, localisation | none |

Where new code goes: a UIKit view in `Views`; a screen controller in its `Screens/<area>`; a TD mapping in
`TDLibClient` or `Wire`; a pure value in `Wire/Types` or `Model`; a geometry rule in `Screens/Chat/Layout`.

## Limits

- Usage is a name match, not a call graph: a name that appears in `src` counts as used.
- Areas are a keyword guess; move a name by changing `AREAS`, not by editing the report.
