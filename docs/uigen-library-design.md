# uigen: design

uigen generates native iOS 6 UIKit screens at build time from data. Nothing runs as a script inside the app and no
JavaScript engine ships in it. An app supplies its configuration, screen specs, style files, plugins and bridges; uigen
writes the rest. The library knows no app: its names are the neutral prefix `UG` and whatever prefix the config gives.

## 1. Boundary

- The library generates what every app shares: the spec reader and checker, the style resolver, the screen emitters,
  the table runtime (`UG*`), the lint mechanism and the UIKit shim for host tests.
- An app supplies, outside the library: the config file (`prefix`, `output`, `fidelityModule`, options), the screen
  specs (`screens/<group>/<name>.tsx`), the style files, the plugin registry, the bridge classes and the strings.
- A bridge is hand-written code that calls the app's own model layer, maps it to the screen's content and performs the
  screen's actions. It holds no UIKit and no navigation, and it does not know which screen called it.
- The library reads the app through its public inputs only (section 6). It never opens a file by an app path, and it
  has no app name in its source, tests, docs or examples. A check (`tools/lint/library_neutral.lua`) enforces this.

## 2. Layout

```
library/uigen/
  spec/         reader (a literal subset of TSX and TS), checker, styles, plugin registry, PNG, .d.ts emitter
  generator/    generate (the entry point), manifest, screen (Objective-C emitter), screen_swift (Swift emitter),
                template_render, copy (runtime copy with the prefix rewrite)
  template/     template engine (a Mustache subset)
  templates/    template sets per target: objc/ and swift/ under screen/
  runtime/      UG* table kit, copied with the app prefix at build
  schema/       options.json (config options), catalog.json (components), contract.json, manifest.json
  editor/       emitted editor files (uigen.d.ts, JSON schemas) and their validator
  scaffold/     new-app and new-screen commands and their templates
  host/UIKit/   a UIKit shim for host tests
  lint/         neutral_names: the mechanism of the library-neutral check
  tests/        self-tests and their fixtures; examples/toy/ is a second, complete app
  docs/         parity.md (what the grammar expresses)
```

## 3. Inputs

### 3.1 Spec files

A screen is one `.tsx` file: a static subset of TSX with one `export const contract` object and one `export default`
element tree. The subset is what the checker accepts: literal attributes, bindings rooted at `dto`, `item`,
`delegate`, `actions`, `styles` and `tokens`, and no code (no calls, arrows, spreads or operators). Anything else fails
with a file, line, column and the construct's name. TypeScript reads the same files through the emitted `.d.ts`.

The element names are catalog kinds: `Screen`, `Section`, `FlatList`, `Cell`, `TextInput`, `Segmented`, `SearchBar`,
`Chips`, `Bar`, `PhotoViewer` and `Component`. An element the app registers (`ProfileHeader`, for one) is
a plugin, described in section 3.6. `library/uigen/docs/parity.md` lists the features each element takes.

A `TextInput` with `multiline={true}` is a multi-line text area: its row grows with the text between a minimum and a
maximum height and scrolls past the maximum, the table is updated without a reload so the field keeps focus. The same
attributes as a single-line field apply (`maxLength`, `sanitize`, `placeholder`, `debounce`). `multiline` takes only
`true`; a `false` or a non-literal value is refused.

A link `Cell` (`accessory="link"`) is a plate-less row: its title is accent by default and `tone` sets another tone. With
`align="center"` the title is centred, which is the button row of a grouped table (a row that only performs an action,
without a plate). `align` takes only `center` and is accepted by a link Cell only.

A screen with a `load` shows its failure state when the load fails and no row is left: the environment's failure view
(`failureViewWithText:retry:`, text from the error) with a retry that runs the load again. A load has no failure toast;
a success clears an earlier failure. A `Section` with `onLoadMore` and `retryWhen={dto.<bool>}` shows a centred accent
Retry row at its end while the flag is set; tapping it repeats `onLoadMore`, the page that failed.

### 3.2 Contract

- Screens: `.tsx`, a static subset of JSX. One file per screen, holding the contract object and one element tree.
- Styles: `.ts`, `export const tokens = {...}` and `export const styles = StyleSheet.create({...})`, the RN style objects with the extensions in section 5.
- App configuration and the catalog: JSON. JSON is a subset of the same literal grammar, so the same reader reads it.
- Not chosen: YAML (xmake ships no YAML module; `import("core.base.yaml")` fails with "not found", so we would write and maintain a parser), TOML-like (no standard tree form for nested screens), plain JSON trees (no editor support, every key quoted).
- xmake's own `core.base.json` is not used for screens: it accepts duplicate keys silently and returns `nil` on a trailing comma with no position (probed).

### 3.2 The subset (anything else is a declared parse error)

- Module: `import type {...} from "..."`, `import {...} from "..."` with names only, one `export const contract: ScreenContract = <literal>;`, one `export default <element>;`. Nothing else at top level.
- Bindings: `dto` (the screen's content), `item` (only inside a list template), `delegate` (bridge methods), `actions` (generator-owned actions declared by the contract), `styles` and `tokens` (style files). The generated `.d.ts` declares them, so the author writes no `declare` lines.
- Elements: `<Name attr=... attr={...}>children</Name>` and self-closing; names must be a catalog kind. Boolean shorthand (`destructive`) means `true`, as in JSX. Fragments and namespaces are refused.
- Attribute values: a string literal, a number, `true`, `false`, `null`, a literal object or array, or `{path}` where path is an identifier and dots rooted at a binding. Inside a literal object or array, a value may be a binding path (`{hasPoint: dto.hasPoint}`); nothing else non-literal may appear there.
- Literals: string (double or single quotes), number, boolean, null, arrays, objects with identifier or string keys. No template strings, spreads, computed keys, calls, `new`, arithmetic, comparison, `&&`, `||`, `? :`, arrows, functions, hooks, `this`, `await` or assignments.
- Children: elements, or `{path}` text in a `<Text>` element. Lists are not `map`: a list is `<FlatList data={dto.x} keyExtractor="id">` with exactly one element child as the template.
- Events: a value is one of `{delegate.name}` (a bridge method, called with the payload the catalog declares), `{actions.name}` (a contract action), or a declarative object with a fixed key set: `{select: true}`, `{choose: "name"}` (a contract choice), `{navigate: {to: "Screen", params: {...}, onResult: delegate.name}}`, `{alert: {...}}`. A bare string is never an event.
- Contract strings declare bridge methods and contract entries; the tree refers to them only through `delegate.`, `actions.`, or the names listed above, and the generator checks every reference against the contract.
- Conditionals: `when={dto.flag}` on any element (not RN; declared extension). No `&&`.
- Extension components: `Screen`, `Section`, `Cell`, `Checkmark`, `Map` are catalog entries that are not RN names. The closest RN names are `ScrollView` and `SectionList`; the table kit needs the extensions to keep the existing row kinds (section 7).

Every construct outside this list fails with file, line and column, and the message names the construct ("arrow function is not in the spec subset; use a list template or a delegate method").

### 3.3 Evaluation: parser size and error quality

| Option | Parser (lines, estimate) | Checker (lines, estimate) | Errors | Editors and TypeScript |
|---|---:|---:|---|---|
| TSX subset (chosen) | ~450 (tokenizer, recursive descent, literal values) | ~350 (catalog, bindings, delegate members, style refs) | position on every error; construct named | syntax highlighting, prettier, `tsc` with the generated `.d.ts` |
| Strict JSON reader | ~200 | ~350 | position; must add a duplicate-key check | JSON schema only |
| YAML subset | ~400 (indentation, flow forms) | ~350 | indentation errors are easy to make and hard to read | YAML schema only |
| TOML-like | ~300 | ~350 | poor for nested trees | weak |

The TSX subset costs about 550 more lines than the JSON reader, once (estimate). It buys editor support. Line counts of the examples in appendix A are reported in appendix A itself, not claimed here.

### 3.4 Two checkers, one source

The generator's checker (Lua, required, no Node) and TypeScript (optional, editors and CI when Node exists) read the same `catalog.json` and the same contract. The generator emits the `.d.ts` from the same data, so the two cannot drift. `jsx-runtime` maps catalog kinds to `IntrinsicElements`, so `tsconfig` needs `"jsx": "react-jsx"` and `"jsxImportSource": "uigen"`. Limit: a file that TypeScript accepts but the subset refuses is caught by the generator, not by the editor, until an ESLint rule for the subset is added.

### 3.5 Legacy parity grammar (P1 to P9, `7be2b08d`)

These forms carry the features of the legacy Lua specs (see `library/uigen/docs/parity.md`). Each one is checked in the checker and refused by the emitter when its contract field or element is wrong.

- Rows: a `Cell` with `onPress` and no accessory is a plain action row; one with `value` and no accessory is a plain value row. Both take `busy` and `enabled` (a bool binding), `titleStyle`, `detailStyle` and `detailLines` (whole numbers 1 to the emitter's limit). A checkmark `Cell` takes any title style (`regular24` included). A subtitle or title-only `Cell` takes `titleLines` (1 to 3), the number of lines its title wraps to. An avatar or checkmark `Cell` takes `value` as its checked state. A `Cell` takes `onAccessoryPress={{accessory: true}}` in a FlatList: the list bridge hands the model and the row's index path to the handler's `accessoryModel:atIndexPath:` (`accessory<Name>Model:atIndexPath:` with several lists). `<Component data={{type, factory, args}} height onPress>` is a row drawn by a hand-written slot cell: its data is `[Type factory...]` built from item or dto bindings, true, false and numbers, and the controller imports `Type.h`. A `Cell` in a FlatList takes `onLongPress={{longPress: true}}` (handler `longPressModel:`; `long press` on a `Component` too), `tone` and `detailTone` (`normal`, `primary`, `muted`, `accent`, `info`, `destructive`, `disabled`: the title and detail colours), `trailing` (a text drawn at the right edge, apart from `detail`), and a swipe removal of its own row: `removeTitle`, `onRemove={{remove: true}}` (handler `removeModel:`) and optionally `removable={binding}` that decides per row whether it can be removed. Title styles also include `bold14` and `regular28`. These do not apply to switch, link or destructive Cells. `<SectionList data={dto.rows} keyExtractor="id" sectionExtractor="initial">` stands where a `Section` stands and takes the same row templates as a FlatList: consecutive items with the same text in the `sectionExtractor` item field make one section titled by it (no title when it is empty), so the handler orders and filters the models. A Screen takes `indexTitles={dto.field}` for a `texts` content field (an array of strings from a derived getter) as the section index. A Screen takes `onRefresh={delegate.name}` for pull to refresh (the bridge method runs, then the screen redraws). A `Segmented` with `placement="bar"` takes `background` (`plate`, `list` or `scope`), `inset` and optionally `shownAbove`; `divided` is for `scopePlates`. A Screen takes `tableHeader` and a Section `headerSlot`, each `{type, factory, args, height}`: slot data built by a class factory from dto bindings, true, false and numbers, drawn by its slot cell. A `SearchBar` takes `onSubmit={delegate.name}` for the return key. A Screen takes `bottomButton={{title, onPress, enabled?, visible?, destructive?, positive?}}`, the bar under the table (`title` a localized text or a dto text, the flags bool bindings). A Section takes `onReorder={delegate.name}`: the bridge method `name:(NSInteger)from to:(NSInteger)to` is called when a row is moved. A Screen takes `editable`, `editableLeft` and `closesWithDone`, each `{true}`, the edit mode flags of the table`<SectionList data={dto.rows} keyExtractor="id" sectionExtractor="initial">` stands where a `Section` stands and takes the same row templates as a FlatList: consecutive items with the same text in the `sectionExtractor` item field make one section titled by it (no title when it is empty), so the handler orders and filters the models. A Screen takes `indexTitles={dto.field}` for a `texts` content field (an array of strings from a derived getter) as the section index. A Screen takes `onRefresh={delegate.name}` for pull to refresh (the bridge method runs, then the screen redraws). A `Segmented` with `placement="bar"` takes `background` (`plate`, `list` or `scope`), `inset` and optionally `shownAbove`; `divided` is for `scopePlates`. A Screen takes `tableHeader` and a Section `headerSlot`, each `{type, factory, args, height}`: slot data built by a class factory from dto bindings, true, false and numbers, drawn by its slot cell. A `SearchBar` takes `onSubmit={delegate.name}` for the return key. A Screen takes `bottomButton={{title, onPress, enabled?, visible?, destructive?, positive?}}`, the bar under the table (`title` a localized text or a dto text, the flags bool bindings). A Section takes `onReorder={delegate.name}`: the bridge method `name:(NSInteger)from to:(NSInteger)to` is called when a row is moved. A Screen takes `editable`, `editableLeft` and `closesWithDone`, each `{true}`, the edit mode flags of the table. A SectionList takes `headerSlot={{type, factory, args, height}}`: its args may be item bindings (read from the first item of each section) and the slot is set only when the section text is not empty. A SectionList takes `hasMore={binding}` and `onLoadMore={delegate.name}` together: they are set on its last section, so scrolling near the bottom pages in the next batch. A Screen takes `plainWhen={dto.field}` (a derived bool field with no args): the table is plain when the bridge getter answers true when the controller is created, and `tableStyle` otherwise. A bar item takes `bold` as a literal or a bool binding. A disclosure `Cell` takes `busy={binding}`: a spinner stands in for the arrow and the detail while it is true. A Section's `untitledHeader` and `untitledFooter`, a slot's `height` (`tableHeader`, `headerSlot`) and a `Component`'s `height` take a number binding (an int field or derived getter) as well as a literal. A bar `Segmented` takes `edge="bottom"` to stand under the table as a 44-point bar instead of above it (no hairline; the table ends above it). A Screen takes `emptyState={{title, text?, image?, buttonTitle?, onButtonPress?}}`: the centred empty view shown when the table has no rows (`title` and `text` localized or dto texts, `image` a dto object field holding a `UIImage`). `accessory="avatar"` takes `disclosed` (a disclosure on the avatar). A `subtitle` makes a subtitle row (a plain or disclosure Cell, with `onPress`, `titleStyle`, `detailStyle`, `detailLines`), or it is the avatar's second line.
- Bar items: `rightItem` and `leftItem` take `title` (a text or a `dto` binding), `onPress`, `enabled`, `busy`, `visible` (a bool binding, shown as `hidden`) and `bold` (a literal bool; a binding is refused, because it would silently become NO). Other keys are refused. `rightItems` and `leftItems` take a list of two or more of those literals, emitted in order as one array; a list of one is refused (`rightItem` or `leftItem` takes it), and a single prop together with its list is refused.
- Text fields (P11): `TextInput` takes `secure`, `numeric`, `email`, `disabled` (bool bindings or literals), `exact` and `focus` (only `true`), and `onSubmit` (an event with no payload, the return action) and `onBlur` (an event with no payload, fired when the field ends editing, whichever way the user leaves it). `numeric` and `secure` are the row constructor's flags, `email` and `disabled` chain `emailKeyboardWhen:` and `disabledWhen:`, `exact` chains `withoutCorrection`, `focus` chains `focusingOnShow`, `onSubmit` chains `submittingWith:`, `onBlur` chains `blurredWith:` and runs from `textFieldDidEndEditing:`. The runtime already had each one except `onBlur`, which this change adds. `capitalization` (`none`, `words`, `sentences` or `all`) chains `capitalizedAs:` with the row's `UGTableTextCapitalization` (the controller maps it to the keyboard, as the row header stays UIKit-free); a field with no `capitalization` keeps the keyboard's default, so existing screens are unchanged. The runtime also has `shakeTextFields`, which swings every text field on the screen to show that input was refused; a screen's delegate calls it on the controller.
- Status: `status` takes `loading`, `failed`, `empty` (localized or a text binding) and the flags `loadingWhen` and `failedWhen` (bool bindings). Without a flag, the loading state is `!loaded && !loadFailed` and the failed state is `loadFailed`; a section that leaves either flag out needs a `load` in the contract, and a section that gives both flags does not.
- `SearchBar` (a child of `Screen`, at most one): `placeholder` (text) and `onChangeText` (required, a delegate that takes a string).
- `Segmented` (a child of `Screen`, at most one): `items` (a `dto` binding of an `object` field, or of a `texts` field, which a list screen derives with a getter returning an array of strings), `selected` (a `dto` binding of an `int` field), `onChange` (a delegate that takes a number), `placement` (`top` or `header`), `style` (`buttonGroup`, `scopePlates` or `pillTabs`), and `touch` (`up` or `down`). A binding of the wrong type is refused by the emitter, so an `items` of text or a `selected` of text never reaches the generated code.
- Bar slot (filter strips): `<Bar height={...}>` is a child of `Screen` (it fills `tableHeaderSlotData`) or of `Section` (it fills `headerSlotData`); a slot written as a prop and a Bar child are mutually exclusive, and one slot holder takes one Bar. Its only children are `Chips` and `Button`. `Chips items` is either a `texts` field with `selected` (an `int` field) and `onChange` (a delegate taking the index), or a list field whose contract item declares `title` (text) and `image` (object, holding a `UIImage`); the image form reads the list bridge's standard `item.selected` selection flag, so it has no `selected` prop. Both forms compile to the same `UGChip` array and the same horizontal `UGChipsStrip`. `Button title` is text, `selected` is an optional bool binding, `onPress` is a no-argument delegate, and `sheet` is `{title, options, onSelect}`. A `sheet.options` field must be a `texts` content field declared in the contract's `sheets` map, e.g. `sheets: {senderOptions: {bridge: "senderOptions", args: []}}`; that bridge is `-(void)senderOptionsWithCompletion:(void (^)(NSArray *titles))completion` (with content args, the completion is the last part). The getter runs at tap time, the titles go through the environment's choice presentation (the same one a choice Cell uses), and `onSelect` is a delegate taking the tapped index.

The Bar is the smaller grammar. The generic slot prop `{type, factory, args, height}` needs an app-written data class and slot cell for every strip, which is exactly the hand-written filter cell this replaces. Bar reuses the same `UGTableSlotData`/`UGTableSlotCell` protocol and the same two header properties, but the generator writes the data and the cell; the app writes props and delegates only. The image form reuses the list's existing `item.selected` flag (the one a checkmark row uses) rather than adding a second selected field to the item contract.

- Avatar picker (a child of `Screen`, at most one, and exclusive with `tableHeader` and `Bar`): `<AvatarPicker image={dto.photo} onPick={delegate.photoPicked} sources={{camera: {key: "Common.TakePhoto"}, library: {key: "Media.ChooseFromGallery"}}} ...>` fills `tableHeaderSlotData` and its height. `image` is an `object` content field holding a `UIImage` (nil shows the placeholder art and its captions), `onPick` is a delegate taking that image, and `sources` names the localized title for each source the screen offers; the runtime drops sources the device does not have. `placeholder` is `profile` (stretched `ProfilePhotoPlaceholder.png` with its highlighted variant) or `generic` (`ProfilePhotoPlaceholderGeneric.png`), `addCaption` and `photoCaption` are the two lines on the placeholder, `height` is a number or a binding (112 by default), and a `when` binding hides the whole header. Its only children are `TextInput` elements (`id`, `value`, `placeholder`, `onChangeText`, `returns`, `maxLength`): the generator builds one field descriptor per child and the runtime draws them in a grouped pair to the right of the avatar, at the old header's x and y.
- Profile header: `<ProfileHeader variant="user" title={dto.name} ... />` is a direct child of `Screen` and fills `tableHeaderSlotData`/`tableHeaderSlotHeight`, mutually exclusive with `tableHeader` and with a `Bar`. It is named as an element rather than a generic `Component` slot for the same reason as Bar: the old profile header is a hand-written data class plus a hand-written view, and the generator now writes both. `variant` is `user` or `group`, or a binding to a `bool` field whose true value selects `group`; it drives the height (86 or 89 points), the name gap (15 or 13), and the status line's offset, exactly as the old header chose them. `userId` or `chatId` (exactly one, a binding to an `int64` field) feeds the same avatar machinery an avatar `Cell` uses: the environment's `newAvatarSource` resolves the photo and repaints when it loads. A header for a chat can take both `userId` and `chatId` together with a `chat` bool binding that picks which one the avatar source reads; without `chat`, taking both identities is an error. `title` is the name. The badge beside it has four forms: `badge` (a text binding for the glyph — verified tick, scam/fake word, emoji fallback) with `badgeTone` (`normal`, `accent` = theme action colour, `danger` = red); `badgeImage` (an `object` field holding a `UIImage`, nil until the bridge downloads it); `badgeAnimation` (an `object` field holding a `UIView` the bridge has already loaded and started — the app's `TGLottieView`); and `detail` (a text line under the status carrying the "verified by" text). The runtime resolves them in the order animation, image, glyph, and a `detail` line adds 16 points to the header height. `badgeTone` is a literal `normal`, `accent` or `danger`, or a binding to a `text` field carrying one of those three words, so the bridge can resolve the badge precedence and the runtime only colours the glyph. `status` is the line under the name; `statusDate` optionally names an `int64` field carrying a "last seen" timestamp, and when it is set the runtime asks the environment to format it into the status label. The name, badge and status labels are supplied by the environment, so the app's emoji and date label classes are used with their own configuration. `height` optionally overrides the variant's height with a number or a binding. `ring` is a bool, on by default, that draws the stretched `ProfileAvatarOverlay.png` in the avatar's frame; the runtime hides it while the avatar source reports that the shown image is a placeholder or minithumbnail. The runtime crossfades the avatar when the image arrives. A `Screen` carrying a header takes an optional `footerHeight` (a number or a number binding); the old profile's 7-point footer is `footerHeight={7}`. `onAvatarPress`, `onPhotoOpen` and `onStatusPress` are no-argument delegates: tapping the avatar calls the first, a small photo button laid over the avatar calls the second, and a transparent button over the status line calls the third. A `PhotoViewer` is opened either by the photo button or by the avatar tap when no photo button is declared; leaving an event out leaves its region inert.
- Photo viewer: `<PhotoViewer photos={dto.photos} index={dto.photoIndex} onPageChange={delegate.photoPaged} onLongPress={delegate.photoLongPressed} onPhotoRequest={delegate.photoRequested} />` is a direct child of `Screen` (at most one), opened by the `ProfileHeader`'s `onPhotoOpen` button. `photos` is a list field whose item declares `image` (an `object` holding a `UIImage`, nil until downloaded) and `needsDownload` (a bool); `index` optionally names an `int` field for the first page; `onPageChange` and `onPhotoRequest` take the page index; `onLongPress` takes the page index and the press point in the overlay, so the bridge can anchor its action sheet exactly where the old one was anchored on iPad. The generator writes the overlay, the paging, the page control and the zoom in/out; the bridge supplies the photos and answers the three events. Section 13.5 gives the reasoning and the gaps.
- Rich footer: `<Section richFooter={dto.body} onFooterLink={delegate.openLink}>` (instead of `footer`): `body` is an `object` content field holding the attributed text, and the delegate takes the tapped link dictionary (`- (void)openLink:(NSDictionary *)value`).
- Component rows: `onDisplay={{display: true}}` and `onEndDisplay={{endDisplay: true}}` run when the row comes on and goes off the screen (photo and badge loading); the list bridge calls `displayModel:` and `endDisplayModel:` on the handler (`display<List>Model:` with several lists).
- Sections: `untitledHeader` and `untitledFooter` (heights, numbers); `hasMore` (bool) with `onLoadMore` (an event with no payload); `removeTitle` (text) with `onRemove` (a delegate that takes the row index). Each pair goes together.

Still open (refused by the checker or the emitter): header slots and the component row (P10), `prefix`, `sanitize` and `debounce` on a text field (no prop yet), and the converter steps in section 3.6 below that are not mapped yet. Request actions are done (P13): `request` with its `call` and policies, `alert`, `confirm` and `prompt`, in the checker, the emitter and the converter. Localized text arguments are done (P14): `args` on a localized text, text arguments only; date and count arguments are refused by name.

### 3.6 Converter from legacy specs

The converter (removed with the last legacy Lua spec) mapped the validated model of a legacy spec (`describe.screen`) and its raw description to a TSX spec and its contract. It collects every refusal before it emits anything: a field, row kind or section it does not map is named with its section or row, and the converter returns the refusals instead of TSX. The converter maps the static shell (title, table style, fidelity preset, the right and left bar items (one each, or lists of several), a search bar, sections with header, footer, visibility, status, load more, swipe removal and untitled heights) and the static rows (action, value, disclosure, switch and destructive), including a `request` with its policies, `alert`, `confirm` and `prompt`, and the text rows (a `TextInput` with the P11 flags). Getters become content fields: text getters are `text`, BOOL getters are `bool`, and the load bridge is `loadWithCompletion`.

The converter's self-test (removed with it) converted every legacy Lua spec and ran the equivalence check on each converted spec. The check normalizes the legacy model and the model that uigen builds from the converted TSX into one canonical form (titles and localization keys, getters, actions with their trailing colon removed, visibility, status, bar items and the dynamic section's getter), and compares the two. It covers the shell and the static rows; it does not compare the fidelity table (only the preset name), and it does not compare the rows of a dynamic section, which are built at run time by the hand-written bridge; the authored template is checked by the converter instead.

A dynamic section converted when an authored entry (removed with the converter) named its item shape: the item fields and their types, the key field (a text field), and one Cell template (a Cell tag as text). The converter emits a `FlatList` over the getter, keyed by the key field, with the template inside it; the template must be a Cell whose bindings are `item.<field>`. The authored entry is hand-written and the converter does not derive it from the legacy spec. The hand-written bridge still supplies the items.

Wave 2 migrated three specs through the converter with authored templates: `business/chat_links`, `business/bot_search` and `storage/storage_downloads`. `settings/text_size` followed with the same path: the equivalence check passed with its Lua present, then its Lua was removed. Their Lua is gone and their TSX is registered in `uigen.app.json`. P13 moved `stories/story_settings` and `profile/direct_messages_settings` through the converter alone; their `request` actions (with policies, `alert`, `confirm` and `prompt`) are mapped. The equivalence check passed with their Lua present, then their Lua was removed. P14 moved `settings/bot_verification` the same way: its title carries a text argument, which the converter maps as `{key, args}`. P11 moved `settings/security_step` through the converter, its text field mapped with the P11 flags; the equivalence check passed with its Lua present, then its Lua was removed. Of the 128 specs of the inventory, 120 are Lua specs still in `screens/` now. Of those, 1 converts (`settings/account_settings`) and 119 are refused. The refusal of each spec, with its reasons, is listed in `library/uigen/docs/parity.md`, section "Converter coverage after wave 2".

The refusals are counted by kind over the 119 refused specs (a spec can have several):

- `dynamic`: 101 specs. The rows come from a data source getter at run time. A spec converts once `authored.lua` has its entry for each dynamic section; the refusal names the getter until then. The lists of one screen share one item type: the authored item is the union of the fields its lists read, so a spec with two dynamic sections needs no contract change (storage_downloads has two).
- `section_list`: 12 specs. The sections come from a data source getter.
- Text arguments take `{format: "text" | "count" | "date" | "relative", source: dto.<field>}`; `date` and `relative` read an int or int64 and need `missing: {key: "..."}` for an unreadable value.
- Cells: a switch Cell takes `detail`, `enabled` and `onPress`; a link Cell takes `detail`, `enabled` and `tone`; `titleLines` is 0..3 on any Cell; `image={item.<field>}` (a UIImage) makes an image Cell, with `accessory="checkmark"` and `value` for a checked one; `id="name"` fixes a row's identifier (otherwise `section<N>_row<M>`) so a popover or sheet can anchor to it.
- A request takes `resultTitle={key: ...}`: the delegate then completes with `(BOOL success, NSString *message)` and the message is shown in an OK alert with that title before the success or failure policies run (the clear cache result).
- Choice Cell: `<Cell accessory="choice" title current={dto.<int>} options={[{title: {key: "..."}, value: 0}, ...]} onChoose={delegate.<name>} />` opens the themed choice sheet and calls `- (void)<name>:(NSInteger)value` (`detail` replaces the shown option text, e.g. a loading mark, `enabled` greys the row and stops the sheet, `sheetTitle` is the sheet's own title when it differs from the row title); a list-row Cell takes `onDismiss={{dismiss: true}}` (handler `dismissModel:`, the model of the dismissed row); `enabled` also works on a disclosure Cell and may be `item.<bool>` in a list row; a switch Cell takes `titleStyle`, `detailStyle` and `detailLines`, and its bool delegate is not followed by an automatic refresh (the handler refreshes when it needs to); an image Cell takes the same styles. Section `id="name"` renames `section<N>` in the section and row identifiers (`name`, `name_row<M>`, `name_<key>`), and `<TextInput focus={dto.<bool>}>` focuses the field when the flag is set. In a multi-list screen a list gets a select, longPress, remove, display, toggle, accessory or change handler only when one of its rows uses that event.
- Section `footerPositive={dto.<bool>}` tints the footer green; a TextInput in a FlatList row takes `onChangeText={{change: true}}` (handler `changeModel:text:`), `onFocus={{focus: true}}`, `marked={item.<bool>}` with `onMark={{mark: true}}` (the check marker), `onPress`, `title` with `titleColumn`, `prefill` (a literal such as "+"), `tone`, and a removal (`removable`, `removeTitle`, `onRemove={{remove: true}}`, plus `removeControl` for the inline minus); a value Cell takes `copy` (tap copies its detail; the Screen names the indicator with `copied`); an avatar Cell takes `badge` (an item or dto number field, the unread count) and any Cell takes `onDismiss` (the dismiss cross accessory); a Section takes `editingHeaderGap={N}` (extra header height while the table is editing); SearchBar `status={dto.<text>}` shows a text under the search bar and `when={dto.<bool>}` shows the bar only while it is true; a Component `height` may be `item.<int>` or `dto.<int>`; a Component `enabled` (an item or dto bool) switches its tap off; a Component `onChange={{change: true}}` forwards the value its factory reports (factory last label `changed:`); a bar item with only `busy` is a spinner; TextInput takes `sanitize` (username or phone), `prefix` and `debounce` with `onDebounce`.
- Not yet mapped: edit mode (4), pull to refresh (4), search visibility (3), styled rows (4), text fields with limit or returns, choice rows (2), table style from a getter (2), and single-spec features (table header, copied text, row copy, navigation, a bold getter, a done button, a bar item without a title and an action).

A spec with a dynamic section needs a hand-written bridge for its rows, so it is not converted by this tool alone; the authored template only describes the rows it shows.

## 4. The screen contract

The contract is an object literal in the same file as the view tree. It declares what the bridge provides and what the generator owns.

- `content`: the UI DTO, typed: `text`, `bool`, `int`, `int64`, `double`, `list` of an `item`, `object`.
- `item`: the record type of list rows. `item.selected` is generator state when the screen selects.
- `input`: typed screen inputs, passed as the first argument of each bridge call.
- `load`: one bridge method returning `content` or an error. The generator owns `loading`, `loaded`, `failed`, and the declared failed footer or toast.
- `save`: one bridge method taking named fields and returning an error. The generator owns in-flight, the guard, success (pop or toast) and failure (alert or toast). `canSave` is generator-owned: `TGFormCanSave(loaded, failed, readOnly)` (`src/Utilities/TGFormSaveState.h`), so Save stays disabled until the read has succeeded.
- `select`: single or multi, typed id, the initial set from `content`.
- `derived`: bridge getters called with named generator state, returning text, bool or int.
- `observe`: notification names from the app's catalog; each one triggers `load`.
- `navigate`: targets are screen names with typed `params`; a result is delivered to a named bridge method. Unmigrated controllers are declared as legacy targets with their class and init selector.
- The generated state `isEditing` (bool) is read as `dto.isEditing` in a bool position: the table is rebuilt when its edit mode changes, so `<Cell hiddenWhen={dto.isEditing} ...>` hides the row while the table is editing and shows it again when editing ends. `hiddenWhen` is the inverse of `when` and is accepted by a Cell only.
- The table's background and separator colours come from the environment by role (`UGTableColourRole`) and table style, read once when the table is built. The spec does not know the theme.

Naming follows React Navigation (`navigate(to, params)`) and React (`onPress`, `onValueChange`, `value`, `keyExtractor`, `data`).

## 5. Styles

### 5.1 The language

A style file is TypeScript with two exports. `tokens` holds theme values. `styles` is `StyleSheet.create({...})`, whose entries are RN style objects.

- Property names are RN names: `backgroundColor`, `borderRadius`, `borderWidth`, `borderColor`, `opacity`, `shadowColor`, `shadowOffset`, `shadowRadius`, `shadowOpacity`, `fontSize`, `fontWeight`, `fontFamily` (`System` only), `color`, `textAlign`, `textShadowColor`, `textShadowOffset`, `textShadowRadius`, `flex`, `flexDirection`, `justifyContent`, `alignItems`, `alignSelf`, `padding*`, `margin*`, `width`, `height`, `minWidth`, `maxWidth`, `minHeight`, `maxHeight`, `position`, `top`, `left`, `right`, `bottom`.
- Colours: `#rrggbb`, `#rrggbbaa`, `rgba(r, g, b, a)` with integers 0–255 and `a` in 0–1, and `rgb(r, g, b)` with floats 0–1 where the code uses floats (the grouped footer's green is `colorWithRed:0.16f green:0.55f blue:0.16f`, so the float form keeps it exact).
- Tokens: `tokens.accent` anywhere a value is allowed. Tokens may refer to other tokens; cycles are an error.
- States (extension): nested keys `pressed`, `disabled`, `selected`, `highlighted`, with the same property names. A state inherits the base entry and overrides what it names.
- Cascade: RN array order (`style={[styles.base, styles.plate]}`, later wins). Inheritance, as in CSS, for `color`, `fontSize`, `fontWeight`, `fontFamily`, `textAlign`, `textShadow*`: a `Text` takes them from its nearest parent that sets them.
- Scale variants (extension): a key `"@2x"` inside an entry applies when the screen scale is above 1.5 (the same test as `TGIcons.m` line 90). Both variants are generated, so the runtime does one comparison.
- Slots (extension): a plugin declares slot names in the catalog (for example `tail`); a prop takes a style entry for the slot (`tailStyle={styles.tailOutgoing}`). Slot styles are ordinary entries.
- Path values (extension): a `path` prop takes an absolute-coordinate path string (`M`, `L`, `C`, `Z`, `H`, `V`), drawn with CGPath.
- Stretch (extension): `capLeft` (the legacy `stretchableImageWithLeftCapWidth:topCapHeight:` form the app uses today) and `capInsets` (`resizableImageWithCapInsets:`, available on iOS 6). Percentages are resolved at build from the PNG size.

### 5.2 Mapping to UIKit on iOS 6

| Property | iOS 6 mechanism | Limit |
|---|---|---|
| `backgroundColor`, `opacity` | `UIView` background and alpha | none |
| `borderRadius`, `borderWidth`, `borderColor` | `CALayer` corner radius and border | corners are all equal; per-corner radius needs a path mask (kit) |
| `shadow*` | `CALayer` shadow; kit sets `shadowPath` | offscreen cost, use sparingly |
| `backgroundImage` with `capLeft` or `capInsets` | `UIImage` stretchable images | PNG only; no SVG on iOS 6 |
| `linearGradient` (extension) | `CAGradientLayer` | two or more stops |
| `fontSize`, `fontWeight`, `fontFamily` | `UIFont` system fonts | custom fonts only through the app's bundle |
| `textShadow*` | `UILabel` or `UIButton` `titleLabel` shadow | one shadow per label |
| `flex*`, `padding*`, `margin*`, `width`, `height`, `position` | Yoga, with RN semantics (section 6) | refusals listed in section 6 |
| `path` | `CGPath` in a `drawRect:` or a cached `UIImage` | colours come from tokens |

Hairlines: the kit computes the device hairline from the screen scale; the sample's hairlines are colours, not widths, so the width rule is not needed for the examples.

### 5.3 Tokens and runtime overrides

Tokens are resolved when the generator runs. The only runtime change of appearance is an explicit override: a token marked `overridable` may be replaced at runtime by the bridge. The sample has one such case: `TGBubbleCellBase.m` line 195 uses `TGActiveChatThemeBubbleMineColour(item.chatId) ?: [theme bubbleMineColour]`, so a per-chat colour overrides the outgoing bubble token. Any other runtime colour is a bug in the app, not a style.

### 5.4 From styles to code

The generator reads `styles/*.ts` with the same parser, resolves tokens, states, cascade and scale variants for every (component kind, style reference, state, scale) the specs use, and emits `UGStyles.h` and `UGStyles.m`: `static const` records per resolved entry, colours as `uint32_t` RGBA, fonts as enum plus size, images as resource names with caps, paths as generated `CGPath` calls. The runtime never parses text. Resolution errors (unknown token, unknown style, unknown property, a value of the wrong type, a missing image asset) are build errors with file and line.

Implementation notes (P3, `spec/styles.lua`). A `capLeft` number is the legacy cap form: the runtime applies it as `stretchableImageWithLeftCapWidth:N topCapHeight:0`, which is the form of every plate-button call site in `TGIcons.m` (116 sites, topCapHeight always 0). A `capLeft` percentage is resolved at build time as `floor(points x pct / 100)`, where points is the pixel width of the `@2x` asset divided by its scale; that matches the app's `(int)(rawDone.size.width / 2)`. `capInsets` is the four-cap form. Colours pack as `0xRRGGBBAA`: `#rrggbb` is opaque, `rgba` alpha from 0 to 1 becomes `round(a x 255)`, and `rgb` takes 0 to 1 floats. An overridable token gets one id, `UGStyleOverride_<token name>`, which its entries carry. Variant symbols are `UGStyle_<style>_<state>_<1x|2x>` with `UGStyleEntries_` arrays; a variant with no entries is `{NULL, 0}`. Enum constants are `UGStyleEnum_<enum>_<option>`, with `-` replaced by `_`. A path emits `UGStylePath_<name>()`, which returns a +1 `CGPathRef` that the caller releases; only the absolute commands M, L, C, Z, H and V are accepted. `compile_styles` returns nil and the error list when any error exists, so the emitters only see valid styles. The emitted C is checked with `clang -fsyntax-only -Wall -Werror` on sample output; that check is not in `xmake check`, and nothing is linked or run on a device.

### 5.5 Examples from this app

Each example gives the values the cited code uses, read in this session. Localization keys and labels are placeholders. Each example lists its source lines.

Example 1, nav-bar plate button. Source: `src/Theme/TGIcons.m` lines 87 (height 30), 90 (scale test), 93–113 (images and caps), 125–139 (label, font, shadow).

```ts
export const tokens = {
  plateText: "#FFFFFF",
  plateShadowDone: "rgba(4, 38, 81, 0.3)",
  plateShadowPlain: "rgba(14, 40, 77, 0.4)",
};
export const styles = StyleSheet.create({
  plate: {
    height: 30, paddingHorizontal: 7,
    backgroundImage: "HeaderButton", capLeft: 6,
    pressed: {backgroundImage: "HeaderButton_Pressed"},
  },
  plateDone: {
    backgroundImage: "HeaderButton_Blue", capLeft: "50%",
    pressed: {backgroundImage: "HeaderButton_Blue_Pressed"},
  },
  plateTitle: {
    color: tokens.plateText, fontSize: 12, fontWeight: "bold",
    textShadowColor: tokens.plateShadowPlain, textShadowOffset: {width: 0, height: -1},
    "@2x": {top: -1},
  },
  plateTitleDone: {textShadowColor: tokens.plateShadowDone},
});
```

The plate's width is the title width plus 14 (`TGIcons.m` line 127), which the layout engine expresses as `paddingHorizontal: 7`. The label lift of −1 on scale above 1.5 (line 90) is the `"@2x"` entry. The "done" look (`bold` in the code) selects the blue plate and the darker shadow; the title font is always bold 12 (line 125).

Example 2, chat bubble and tail. Source: `src/Theme/TGTheme.m` lines 278–279 (fills), 328–331 (border colour), 519–521 (radius); `src/Theme/TGIcons+MenuGlyphs.m` lines 584–604 (tail path, 6×10).

```ts
export const tokens = {
  bubbleOut: "#D3FBB1",
  bubbleIn: "#FBFBFB",
  bubbleBorder: "rgba(1, 41, 104, 0.204)",
  bubbleOutOverride: {token: "bubbleOut", overridable: true},
};
export const styles = StyleSheet.create({
  bubble: {borderRadius: 10, borderColor: tokens.bubbleBorder, backgroundColor: tokens.bubbleIn},
  bubbleOutgoing: {backgroundColor: tokens.bubbleOutOverride},
  tailOutgoing: {width: 6, height: 10, backgroundColor: tokens.bubbleOutOverride},
});
```

The spec uses the plugin: `<Bubble outgoing style={styles.bubble} tailStyle={styles.tailOutgoing} tailPath="M0 0 L0 10 C3 9 5 7 6 4 L0 4 Z" />`. The incoming tail is the mirror, `M6 0 L6 10 C3 9 1 7 0 4 L6 4 Z`. The border width is not read in this session and is left out. The bubble plugin receives the colours as resolved style values and draws only the geometry.

Example 3, grouped table cell and grouped footer. Source: `src/Theme/TGGroupedMetrics.m` lines 3–5 (46 / 8 / 14) and 13–15 (comment height = text + 14); `src/Theme/TGTheme.m` lines 276–291 (palette), 334–336 (list background), 384–400 (separator, grouped separator, footer font 14), 427 (footer colours).

```ts
export const tokens = {
  listBackground: "#FFFFFF",
  groupedSeparator: "#DFE3E8",
  textPrimary: "#111111",
  textSecondary: "#888888",
  accent: "#0779D0",
  footerCaption: "#697487",
  footerPositive: rgb(0.16, 0.55, 0.16),
};
export const styles = StyleSheet.create({
  sectionTitled: {height: 46},
  sectionUntitled: {height: 8},
  comment: {fontSize: 14, color: tokens.footerCaption, commentPadding: 14},
  commentPositive: {color: tokens.footerPositive},
  row: {backgroundColor: tokens.listBackground, borderBottomColor: tokens.groupedSeparator},
  rowTitle: {color: tokens.textPrimary},
  rowDetail: {color: tokens.textSecondary},
});
```

`commentPadding` is an extension: the total vertical padding added to the measured text height, as `TGGroupedCommentHeight` does. The row font sizes are not read in this session; they are read in P3 with the row kinds. The hairline in the plain table is `#E5E5E5` (`TG_HAIRLINE`, `separatorColour`), a different token from the grouped one.

Example 4, scope switcher. Source: `src/Views/UIButton+TGScopeButtonStyle.m` lines 7–33.

```ts
export const tokens = {
  scopeTitle: "#5C708B",
  scopeTitleOn: "#FFFFFF",
  scopeShadowOn: "rgba(17, 46, 92, 0.2)",
  scopeShadowOff: "rgba(255, 255, 255, 0.25)",
};
export const styles = StyleSheet.create({
  scope: {
    backgroundImage: "SearchBarScopeButton", capLeft: "50%",
    color: tokens.scopeTitle,
    textShadowColor: tokens.scopeShadowOff, textShadowOffset: {width: 0, height: -1},
    selected: {
      backgroundImage: "SearchBarScopeButton_Highlighted", color: tokens.scopeTitleOn,
      textShadowColor: tokens.scopeShadowOn,
    },
  },
});
```

Lines 16–17 fall back to an accent colour when the image is missing. That fallback is removed: a missing asset is a build error (section 5.4), so the switcher draws nothing it has not been given.

Example 5, action button. Source: `src/Theme/TGIcons.m` lines 272–297 (kinds, font 17, shadow offsets at line 280, shadow colours at lines 289–296).

```ts
export const tokens = {
  actionDestructiveShadow: "rgba(161, 6, 3, 0.5)",
  actionPositiveShadow: "rgba(18, 70, 6, 0.3)",
  actionPlainText: "#4A6587",
  actionPlainShadow: "rgba(255, 255, 255, 0.45)",
};
export const styles = StyleSheet.create({
  action: {
    fontSize: 17, fontWeight: "bold", color: "#FFFFFF",
    textShadowOffset: {width: 0, height: -1},
  },
  actionDestructive: {textShadowColor: tokens.actionDestructiveShadow},
  actionPositive: {textShadowColor: tokens.actionPositiveShadow},
  actionPlain: {
    color: tokens.actionPlainText, textShadowColor: tokens.actionPlainShadow,
    textShadowOffset: {width: 0, height: 1},
  },
  actionPlainHighlighted: {color: "#FFFFFF"},
});
```

The shadow offset is −1 for destructive and positive and +1 for plain (line 280). Destructive and positive titles are white in both states; the plain title is `#4A6587` and turns white when highlighted (lines 287–295).

Fallbacks found while reading: `UIButton+TGScopeButtonStyle.m` lines 16–17 (accent background when the image is missing) and `TGBubbleCellBase.m` line 23 (`kBubbleCellPlateFallbackCornerRadius = 10.5`). Both are values the design does not allow unless declared; each is reported as a behaviour change when the sample is migrated.

### 5.6 What the style language cannot express

- Per-corner radius, blur, gradients on arbitrary shapes, text outline, `letterSpacing`, `textTransform`: iOS 6 has no direct mechanism, so they are plugin drawing or unsupported (error, never silent).
- Geometry that depends on measured text or on the screen (a bubble that grows with its text, the tail placed beside a measured line): layout code, which lives in a plugin.
- Anything depending on the device at run time beyond scale (orientation-specific values, dynamic type, dark mode): not in v1.

## 6. Layout: Yoga behind a layout interface

Decision (coordinator, 2026-10-31): layout is Yoga, React Native's flexbox engine. This reverses the first revision, which chose our own subset engine, `UGFlex`. We write no layout engine. We write three small things: a layout interface, an adapter that builds a Yoga tree from the spec's style objects, and a frame applier that copies Yoga's computed frames to views. The interface keeps the engine replaceable.

Why Yoga: it is the engine RN itself uses, so RN flexbox semantics come with it. A hand-written subset would have to be checked against RN case by case, and the owner's rule is to cut hand-written code maximally. Reported by the paseo-app worker, not re-run in this worktree: Yoga's sources compile for armv7 iOS 6 with zero warnings, and its 21-check layout test passes on host. Style objects are plain data, resolved at build time. RN's own component views are the reference for how props map to UIKit.

Our code (new lines, estimates):

- `UGLayout` protocol: set a node's style, add a child, calculate at a size, read a frame. About 40 lines.
- Yoga adapter: builds nodes through Yoga's C API. `YGNodeNew` is declared with `YG_EXPORT` in `yoga/YGNode.h`, so the adapter is plain Objective-C. About 200 lines.
- Frame applier: copies Yoga's computed left, top, width and height to `UIView` frames. About 60 lines.
- Host tests for the adapter and the applier, in `host-tests`. About 120 lines.

Layout total: about 420 new lines. The first revision's estimate was 700 to 900 lines plus 300 test lines.

Properties: the spec accepts the RN layout properties and passes them to Yoga, which applies RN semantics. Refused, because they have no iOS 6 meaning or the kit cannot render them:

- `elevation`: Android only.
- `direction` (RTL): not used by the 10-screen sample; refused until a screen needs it.
- `overflow` other than `hidden`.

`gap`, `aspectRatio` and `flexWrap` are accepted if the pinned Yoga has them. The P3 spike checks that; the setters for `gap` and `aspectRatio` are in `yoga/YGNodeStyle.h` in the reference copy.

Costs of Yoga, measured in the paseo-app reference copy (read-only; the build does not use it):

- Source size: 19 non-test `.cpp` files, 59 non-test headers, 11,789 lines of `.cpp` and `.h` together (6,183 in `.cpp`), in `paseo-app/build/ref/paseo/node_modules/react-native/ReactCommon/yoga`.
- Code size: 19 armv7 objects, 181,220 bytes in total, in `paseo-app/build/.objs/rn-yoga/iphoneos/armv7`. `size -m` sums the `(__TEXT, __text)` sections to 96,358 bytes. An earlier figure of 100,967 bytes came from a different command and is not reproduced; both are about 100 KB. The `__data` total was not re-measured.
- Standard library: only C and C++ standard headers, plus one `<android/log.h>` include that needs a platform guard (to confirm in the P3 spike). None of `std::optional`, `std::variant`, `if constexpr`, `std::string_view` or `std::span` appears in its sources, so C++17 is enough for the library. RN compiles it with `-std=c++20` (`paseo-app/docs/RN-MODULES.md` line 138).
- C++ in the app: C++ with libc++ already builds for iOS in this repo (`xmake.lua` lines 190 and 225 with `-std=c++17`, line 445 with `-std=c++20`, from the earlier measurement). The link-time dependency is not new. The adapter itself is Objective-C.
- Build time: not measured.
- Armv7 build and tests: reported by the paseo-app worker (zero warnings; 21 checks pass on host). Not re-run here.
- Source of the package: no Yoga package exists in Revenant yet. The coordinator has asked Revenant to package Yoga for armv7 iOS 6. Until that package exists, the layout part of P3 does not start (the rest of P3 does not depend on it), and this design does not vendor the copy from paseo-app.
- Version: the Yoga version follows the pinned RN version; the package revision carries the pin.
- License: to be checked when the package is made; not checked here.
- Fallback: if the package cannot be built for armv7 iOS 6, the layout interface stays and the engine behind it changes. The fallback is the subset engine of the first revision, estimated at 700 to 900 lines plus 300 test lines. That is the hand-written code this decision avoids.

### Related approaches

- Keep React at run time, and replace RN's Fabric renderer with a thin UIKit mounter driven by Yoga. A typical RN app is state-driven rather than static: hooks, react-query, zustand and reanimated carry its screens' state. Compiling an arbitrary RN app's UI ahead of time is therefore a research project. The mounter variant is the cheaper future path, but it needs a JavaScript engine in the app, which section 0 rules out for v1.
- Compiling arbitrary RN apps statically: not attempted, for the reason above.

## 7. Components: the RN vocabulary and what it degrades to

Standard RN names where UIKit has an equivalent. Extensions are named in the catalog and documented. Anything with no iOS 6 equivalent is declared unsupported: the generator refuses a spec that uses it, with the reason. Nothing is ignored.

| RN component or prop | iOS 6 implementation | Status |
|---|---|---|
| `View` | `UIView` | supported |
| `Text` (nested runs) | `UILabel`, attributed runs | supported; `numberOfLines` yes |
| `Image` | `UIImageView` from a bundled asset | supported; remote URLs only through the bridge |
| `ImageBackground` | `UIImageView` with caps | supported (extension `capLeft` and `capInsets`) |
| `ScrollView` | `UIScrollView` | supported |
| `FlatList`, `SectionList` | `UITableView` with cell reuse | supported; `numColumns` > 1 unsupported (UICollectionView is out of bounds for AGENTS.md) |
| `Pressable`, `TouchableOpacity` | `UIControl` subclass, pressed state | supported; `onLongPress` through a gesture recogniser |
| `TextInput` | `UITextField`; `UITextView` when multiline | supported |
| `Switch` | `UISwitch` | supported |
| `ActivityIndicator` | `UIActivityIndicatorView` | supported |
| `RefreshControl` | `UIRefreshControl` (iOS 6) | supported |
| `Modal` | `presentModalViewController` | full screen only; overlays unsupported (no `UIModalPresentationCurrentContext` before iOS 8) |
| `Alert.alert` | `UIAlertView` | supported up to two buttons and a text field |
| `ActionSheetIOS` | `UIActionSheet` | supported |
| `StatusBar` | application status bar style | supported |
| `Linking`, `Clipboard` | bridge action, `UIPasteboard` | supported |
| `KeyboardAvoidingView` | none | unsupported; a plugin may inset |
| `Animated` | `UIView` animations | unsupported in v1 except opacity and transform |
| `BlurView` | `UIVisualEffectView` is iOS 8 | unsupported |
| `Haptics` | `UIFeedbackGenerator` is iOS 10 | unsupported |
| `SVG` | none | unsupported; the `path` prop covers the shapes used here |
| `Dimensions` in specs | runtime values | refused: widths come from the layout (AGENTS.md) |
| `hitSlop` | kit hit test | supported |
| `elevation` | Android only | refused |
| `direction` (RTL), `overflow` other than `hidden` | not in the sample; not in the kit | refused until a screen needs them |
| `gap`, `aspectRatio`, `flexWrap` | Yoga | passed to Yoga if the pinned version has them (P3 spike) |

Extensions in the catalog that are not RN names: `Screen`, `Section`, `Cell`, `Checkmark`, `Map`, `Bubble` (through a plugin).

## 8. Plugins

A plugin is a hand-written ObjC class for a component the kit cannot draw. It sits in the app, outside `uigen/`, and is registered by name.

- Catalog entry (in `app.json`): `{"kind": "Bubble", "class": "TGBubbleView", "props": {"outgoing": "bool", "tailPath": "path", "tailStyle": "style", "text": "text"}, "events": ["onLongPress"], "slots": ["tail"], "children": "none"}`.
- Interface: the class conforms to `UGComponent`, with four required selectors: `+ (instancetype)newWithProps:(UGProps *)props;`, `- (void)applyStyles:(UGStyleSet *)styles;`, `- (CGSize)sizeThatFits:(CGSize)size;`, `- (void)setEvent:(NSString *)name handler:(void (^)(id payload))handler;`. Drawing is `drawRect:` or a cached image from `UGPath`.
- The generator writes the registry (kind to class), checks at build time that each required selector is implemented (the same check as bridges, section 9), and gives the plugin's props and events the same type checking as kit components.
- A plugin receives its look as resolved style values and draws geometry only. The bubble plugin reads the tail path and colours from the style; the colours come from tokens, not from constants in the plugin.

Implementation (P3, `spec/registry.lua`). The registry file is `{"plugins": [...]}`. Each entry needs all six keys (`kind`, `class`, `props`, `events`, `slots`, `children`) and no others. An event `onX` becomes a prop of type `event:none`; a slot `s` needs a prop `sStyle` of type `style`; a kind may not repeat or name a catalog kind; prop types and children go through the checker's catalog rules, and the checker reads the registry's kinds as catalog kinds. `emit_registry_source` writes `UGPluginClassForKind(NSString *kind)`, which returns `[Class class]` for each kind, or nil. `missing_selectors(source, prefix)` checks that a class's `.m` defines each of the four selectors. A definition is the signature followed by `{`, so a declaration does not count. The names are renamed from `UG` to the app's prefix first, as the copy does. The check is text based and is wired in P4, when the generator reads the plugin sources.

## 9. Generated code and the bridge contract

For each screen the generator writes:

- `<P><Name>Content`: the DTO, typed.
- `<P><Name>Bridge`: the protocol. Its members are the contract's bridge methods plus every `delegate.` reference in the tree. Selectors and parameter types come from the contract. Every member is required.
- `<P><Name>Controller`: the UIKit controller on the kit's table controller. It owns the states, the selection, navigation and alerts, and calls only the protocol.
- The view tree, emitted as the table build function and the Yoga layout.

A missing bridge method is a check-time error: the generator reads each bridge's `@implementation` and fails on a missing selector. `-Werror=protocol` makes the compiler agree.

Who the bridge is. The controller's `bridge` property is weak. `initWithBridge:` also retains the bridge it is given, so a separate bridge object made at the call site lives as long as its controller. A subclass that is its own bridge calls `init`, which builds the controller without a bridge, and sets `self.bridge = self`; it keeps no second object, so there is no retain cycle. `viewDidLoad` raises `NSInternalInconsistencyException` when no bridge is set. The Swift target still holds its bridge strongly; it is not built for iOS 6 and is golden-tested only in the toy.

## 10. Mapper add-on

Status: a documented option, not built. It is not part of P3. The coordinator decided on 2026-10-31 to keep it as a documented option and revisit it when screens are converted (P4 and P5). The first revision kept mapping hand-written, on the accounting that a generated mapper moves the same copy lines into the spec. The owner asked for the add-on, so this section specifies it and measures what it moves and what it adds.

The mapper generates the functions that turn library models (TDLib objects in this app) into UI DTOs, at build time, so a bridge holds no field-to-field copies. It follows MapStruct's contract: a declarative mapping per target, checked at generation time, named converters for logic, no defaults.

### 10.1 Existing tools (searched during P2, none fits)

Web search, standard mode. The results are as the search reported them; the URLs were not reopened for this section.

- MappableObjectGenerator (werner77): model and mapping code from XSD or JSON Schema, BMRestKit mapping for Objective-C. It generates models from schemas, not mappings between existing types. https://www.github.com/werner77/MappableObjectGenerator
- Sourcery (ggrell): templates over Swift source metadata. Its templates would have to be written for Objective-C, and nothing in it checks targets. https://github.com/ggrell/Sourcery
- AutoMap (Swift package): Swift macros, Swift 5.9 and later, one-to-one initializers, transforms by hand. The iOS 6 toolchain cannot run it. https://swiftpackageregistry.com/0xkalinowski/AutoMap
- SwiftMapping (.NET): a Roslyn source generator. A design reference only. https://github.com/armanbul/SwiftMapping
- objc-crust: Mantle models from JSON schema, schema-driven. https://www.rubydoc.info/gems/objc-crust
- Clang ObjCMT: source rewriting, no mapping generation. https://llvm.googlesource.com/clang/+/refs/heads/release_39/lib/ARCMigrate/ObjCMT.cpp

The schema-driven tools cannot check a target against a library's real types. The tools that check types at compile time need Swift macros or .NET, which the iOS 6 build does not use. So the add-on is ours. Its library types come from an adapter, so the core stays library-agnostic.

### 10.2 Inputs

- Mapping spec: the TSX subset, read by the literal grammar of the screen reader (`parse_literal`, section 3). It is a module with `export const mapping: MappingSpec = {...};`, no default export and no JSX. The positions, refusals and imports are the reader's. `MappingSpec` comes from a generated `uigen-mapper.d.ts`.
- Source descriptors: JSON written by the adapter plug-in, one entry per source type: `struct` (fields with kinds), `union` (constructors with their fields) and `enum`. Field kinds: `int32`, `int53`, `int64`, `double`, `bool`, `string`, a named object (nullable, since TDLib object fields can be absent) and a list. The core reads only this JSON, never a TD name.
- Telegram adapter: builds the JSON from `tdlib/td_api.tl` with `schema.parse`, the call that `tools/tdlib/repository.lua` (line 289) and `tools/tdlib/fixtures.lua` (line 216) already make. `int53` occurs 872 times in that file, so it is a scalar kind.
- Target DTOs: the `content` and `item` declarations of the screen contract (section 4).
- Converters: `converters.json`, with name, inputs, outputs in order, `accepts` (`"nil"` where a nil input is allowed, together with the value that nil gives) and the C function name. The app implements them. The generator compares each declared signature in the implementation header with the catalog.
- Bridge context: a `context` block in the spec. The generator declares a context class from it and the bridge fills it. The mapper reads no state; a converter takes only its declared inputs.

### 10.3 Two mappings from this app

Mapping A: `TDUser` to the profile header. The target is `TGTableProfileHeaderData` (`name`, `status`, `avatar`; `src/Views/TGTableProfileHeaderData.h`). The source is `user` in `tdlib/td_api.tl` line 2403. Its `status` is `UserStatus`, with six constructors (lines 6407 to 6422), and `profile_photo` can be absent.

```ts
import type { MappingSpec } from "uigen-mapper";

export const mapping: MappingSpec = {
  target: "ProfileHeader",
  sources: {
    user: "User",
    context: {avatarCache: "object"},
  },
  fields: {
    name: {from: ["user.firstName", "user.lastName"], via: "fullName"},
    status: {from: "user.status", via: "presenceText"},
    avatar: {from: ["user.profilePhoto", "context.avatarCache"], nullable: true, via: "avatarImage"},
  },
  unmapped: "error",
};
```

Measured: no code in `src/` creates `TGTableProfileHeaderData`. A grep for the class finds only its own two files and the cast in `src/Views/TGTableProfileHeaderCell.m` line 67. So the hand lines this mapping removes are 0. It still exercises the union check (10.4, item 6) and the nullable check (item 5), which the chat row alone does not.

Mapping B: `TDChat` to the chat row. The target is `TGChatListRowData`. The fields are the ones that `dataForChat:search:` (`src/Screens/ChatList/TGChatListDataSource+Rows.m` lines 84 to 151) and `TGChatListApplyPreview` (lines 27 to 65) assign: 29 in the first function and 5 outputs of the second, which the spec gives as one converter with five outputs. The context values are the client and controller calls those functions make. The last message is `chat.lastMessage`; there is no separate message argument.

```ts
import type { MappingSpec } from "uigen-mapper";

export const mapping: MappingSpec = {
  target: "ChatRow",
  sources: {
    chat: "Chat",
    context: {
      search: "bool",
      plain: "bool",
      controller: "object",
      savedChatId: "int64",
      secretChatId: "int64",
      chatUnreadFlag: "bool",
      online: "bool",
      muted: "bool",
      premium: "bool",
      credibility: "object",
      folderTag: "object",
      avatarPhoto: "object",
      multiSelecting: "bool",
      selected: "bool",
      swipeActions: "object",
      actionPhrase: "string",
      handshakeText: "string",
      previewLine: "string",
      searchResults: "bool",
    },
  },
  fields: {
    controller: {from: "context.controller"},
    chatId: {from: "chat.identifier"},
    chat: {from: "chat"},
    title: {from: ["chat", "context.savedChatId"], via: "chatTitle"},
    secretTitle: {from: ["context.search", "chat.identifier", "context.secretChatId"], via: "secretTitleShown"},
    date: {from: "chat.lastMessage", nullable: true, via: "chatDateParts", fills: ["dateText", "dateSuffix", "dateBold"]},
    unread: {from: "chat.unreadCount"},
    markedUnread: {from: ["chat.unreadCount", "context.chatUnreadFlag"], via: "markedUnread"},
    mention: {from: "chat.unreadMentionCount", via: "isPositive"},
    reaction: {from: "chat.unreadReactionCount", via: "isPositive"},
    pinned: {from: "chat", via: "isPinnedInMain"},
    online: {from: "context.online"},
    outgoing: {from: ["chat", "chat.lastMessage", "context.savedChatId"], nullable: true, via: "outgoingState", fills: ["outgoing", "pending", "failed"]},
    outgoingRead: {from: ["chat", "chat.lastMessage"], nullable: true, via: "outgoingRead"},
    muted: {from: "context.muted"},
    group: {from: "chat", via: "isGroup"},
    premium: {from: "context.premium"},
    credibilityText: {from: "context.credibility", via: "credibilityMark"},
    credibilityWarning: {from: "context.credibility", via: "credibilityIsWarning"},
    folderTag: {from: "context.folderTag", nullable: true, via: "folderTagTitle", fills: ["folderTagText", "folderTagColour"]},
    avatar: {from: "context.avatarPhoto"},
    multiSelecting: {from: "context.multiSelecting"},
    selected: {from: "context.selected"},
    swipeActions: {from: "context.swipeActions"},
    preview: {from: ["chat", "context.actionPhrase", "context.handshakeText", "context.previewLine", "context.searchResults", "context.plain"], via: "chatPreview", fills: ["previewText", "authorText", "previewAccented", "previewTyping", "draft"]},
  },
  unmapped: "error",
};
```

This spec has 19 context values, 25 field entries and 34 target fields (counting each `fills` output). The `date` entry is the case the rule in 10.4 item 5 exists for. Line 101 of the current file reads `last.date` with no nil check on that line. The spec forces the nil case to be declared in the converter. If the current code gives a value for a chat with no last message, the mapping changes that behaviour, and the change is reported in the migration.

Generated signatures (the prefix is the app's, passed to the generator as in section 2; the context classes are declared from the `context` blocks):

```objc
TGTableProfileHeaderData *TGMapProfileHeaderFromUser(TDUser *user, TGProfileHeaderContext *context);
TGChatListRowData *TGMapChatRowFromChat(TDChat *chat, TGChatRowContext *context);
```

For a nullable source, the generator emits a guard that calls the converter's declared nil result instead of reading from nil. The chat's date becomes:

```objc
NSString *dateSuffix = nil;
BOOL dateBold = NO;
NSString *dateText = chat.lastMessage
	? TGChatDateParts((double)chat.lastMessage.date, &dateSuffix, &dateBold)
	: TGChatDateMissing(&dateSuffix, &dateBold);
```

`TGChatDateMissing` is a catalog converter with `accepts: "nil"`; it has to be written by hand, with its value stated.

### 10.4 Checks at generation time (each is an error)

1. A source path that is not in the descriptor (`user.firstNme`).
2. A target field with no mapping and not listed in `ignored`. `unmapped: "error"` is the only policy; there is no default value.
3. A type mismatch with no converter (`int53` to `NSString`).
4. A converter that is not in the catalog, or whose declared signature in the implementation header differs from the catalog's arity or types.
5. A nullable source (an object field) used without `nullable: true` and without a converter that accepts nil (`accepts: "nil"` in the catalog).
6. A union whose constructors are not all listed in `table`, or a listed constructor the union does not have.
7. A list source with no `each` mapping and no converter; the element type is checked.
8. A nested `mapping` that does not exist, or whose target does not match the field.
9. A multi-output converter whose `fills` count or types differ from its outputs.
10. Duplicate target fields or duplicate mapping names.

MapStruct to this design: `@Mapping(target, source)` is `fields`; `unmappedTargetPolicy = ERROR` is `unmapped: "error"`; `@Mapping(expression)` is `via`; `uses` is the converter catalog; `@IterableMapping` is `each`; `@ValueMapping` is `table`; the null-value strategy is replaced by the explicit `nullable` flag, because nothing defaults.

### 10.5 Testing

Generated mappers are written to `build/generated/mappers/` (never committed), compiled into the app and into `host-tests`, and tested there with fixture TD objects. Every check in 10.4 has a negative selftest in `uigen/tests/`, and the two mappings above have positive fixtures. The generator is host-testable, so no device run is needed for the mapping logic.

### 10.6 Accounting and estimate

Marginal per mapping = (spec lines + app lines after) − (hand lines before). Converters are app code that stays; they are counted in "app lines after", not as removed.

| Mapping | Hand lines before (measured) | Spec lines (estimate) | App lines after (estimate) | Marginal (estimate) |
|---|---:|---:|---:|---:|
| A, TDUser to profile header | 0 (no creator in `src/`) | about 14 | about 3 (context fill) | about +17 |
| B, TDChat to chat row | 107 (`dataForChat:search:` 68 lines; `TGChatListApplyPreview` 39 lines) | about 55 (19 context, 25 field entries, headers) | about 108 (context builder 23, context class 22, converter wrappers 24, preview converter 39 moved from the hand code) | about +56 |

The sum for both is about +73. The add-on does not remove hand lines for these two mappings. It adds them: a spec line restates each field, and the context class restates each context value. What it adds in return is the checks in 10.4, and the one place where a field's mapping is written.

Absorbable hand mapping across the derivation and presentation files:

- Measured in one file only: `TGChatListDataSource+Rows.m` has 151 lines, 46 `data.x =` assignments, and 13 of them are plain copies of a variable or a property.
- Derivation files (46 files, 3,035 `.m` lines and 510 `.h` lines, measured with `wc` over `*Derivation*`) and `TGMessagePresentation.m` (689 lines) were not counted for copies. Extrapolating the copy share of that one file (about 9%) gives 5% to 10% of 3,724 `.m` lines, about 190 to 370 lines, as the gross wiring. This is an estimate from one file, not a measurement.
- Net saving from the gross wiring is about 0. A spec line replaces a copy line one for one. A block of several hand lines that becomes one `via` reference keeps its body, which moves into a converter. So the mapper saves lines only where a field's mapping is a single call and the spec line is shorter than the hand line it replaces, which these two mappings do not show.

One-time estimate for P3b (new lines): spec loader and descriptor model 300, checks 170, Objective-C emitter 220, converter catalog and header check 90, selftests with fixtures 260, Telegram adapter over the schema 120, catalog and the two specs 110. Total about 1,270 new lines: about 1,040 in `uigen/` and about 230 app glue. No lines move in P3b.

Decision for the owner, not taken here: the add-on pays only if the mapping wiring of the migrated screens is larger than its own cost. The two mappings here show about +73 lines against about 1,270 one-time. The recommendation is to build P3b only if the owner values the checks at that price. Otherwise P4 proceeds with hand mapping, and each bridge keeps its copies, with the bridge's own tests covering them.

## 11. What exists today, and where it goes

| Part (measured) | Lines | Destination |
|---|---:|---|
| Kit core: `TGTableScreen*`, `TGTableSection`, `TGTableRow`, `TGTableBarItem`, `TGTableOption`, `TGTableSlot`, `TGTableFormat`, `TGTableReloadCoalescer`, `TGSegmented*` (the controller `.m` is 1,462 lines and imports 22 app headers) | 3,145 | `uigen/runtime`, after app imports become providers (theme, strings, alerts, images) |
| Cells with generic drawing: badge, category header, chart, ranked bar, disk usage, colour swatch, location map, fingerprint, time picker, hosted view, rich footer, unread badge | 1,213 | `uigen/runtime` once colours come from tokens; most import `TGTheme` today (count confirmed in P1) |
| Cells with Telegram content: chat row, message row, event row, three sticker kinds, story preview, call summary, profile header, avatar loader | 1,597 | app plugins |
| Generator: `tools/screens` (5,656 lines, of which selftest 2,279) | 5,656 | `uigen/generator` and `uigen/tests`, rewritten for the subset, the catalog and styles |
| Theme: `src/Theme` | 2,659 | app. Tokens go to `styles/*.ts`; `TGTheme` stays app code behind a provider |
| Library components (8 files), fidelity presets (`tokens/fidelity.lua`, 10 presets) | 70 | presets become app style settings; components move or are dropped |
| UI lints (16 files under `tools/lint`) | 942 | generic rules to `uigen/lint`; Telegram-only rules stay |
| Strings generator and localization | 1,922 | app; uigen sees a string reference only |
| Screens: 138 controllers (`.m` 39,038 lines), 72 data-source files (6,750), all of `src/Screens` (120,940) | — | one bridge per screen; controllers and data sources are deleted screen by screen |

## 12. Phases, estimates and stop rules

Estimates are new lines only. Moved lines are reported but are not cost.

| Phase | Content | One-time new lines (estimate) | Stop rule |
|---|---|---:|---|
| P1 kit core | Move the 3,145 core lines; providers replace app imports; prefix rewrite; host tests | 350 | Stop if the core still imports an app header, or a host test fails |
| P2 parser and checker | TSX-subset reader, literal values, catalog and contract checks, `.d.ts` emitter, selftests | 1,350 | Stop if the subset cannot read the 138 existing screens once converted |
| P3 styles (layout deferred) | `.ts` style reader (`parse_styles`), tokens with overridable colours, states and `@2x` variants, slots, `capLeft` and `capInsets` from PNG sizes (`spec/png.lua`), path commands, style-to-code emitter (`spec/styles.lua`), plugin registry (`spec/registry.lua`), `UGStyleTypes.h`. The layout part (section 6) is not in P3; it waits for the Revenant Yoga package | 1,225 measured at commit: 1,167 in new files, 58 added in existing files (reader 44, checker 11, xmake 2, dts 1; the checker and dts changes each replace one line). The layout part, about 420, is added when it starts | Stop if the emitted C fails `clang -fsyntax-only -Wall -Werror`, or a P3 selftest fails. The layout part starts only when the Yoga package builds for armv7 iOS 6 |
| P3b mapper add-on (documented option) | Section 10: mapping spec, checks, emitter, Telegram adapter, the two mappings, selftests | 1,270 if built | Not built in P3. Revisit when screens are converted (P4 and P5). If built: stop if a check in 10.4 has no negative selftest, or if the generated mappers cannot be host-tested with fixture objects. Built only on the owner's word, with the accounting in 10.6 at hand |
| P4 sample of 10 | Contract, view tree, bridge, deletion, per screen | measured per screen | After the first 5 screens: stop if the average marginal is 0 or more |
| P5 remaining screens | Batches of 10 | none | Stop if the marginal average over all migrated screens is 0 or more |
| P6 extraction | `uigen/` moves to its own repository; the app vendors it through a manifest with an identity check | 100 | Stop if the app build needs a file that is not in the manifest |

Estimated one-time cost: P1, P2 and P6 are about 1,800 new lines. P3 without the layout part is 1,225 new lines, measured at its commit; the layout part (about 420, section 6) is added when the Yoga package lands. P3b's about 1,270 new lines are a documented option and are not counted. Moved lines (about 6,000 kit and generator lines) are reported separately.

Accounting, fixed for every phase:

- Marginal per screen = bridge lines after (`.h` plus `.m`) − controller and data-source lines before (`.h` plus `.m`) + spec lines after − before (the `.tsx` file, counted as lines).
- One-time = new lines in `uigen/` and app glue (plugins excluded: they are per component, not per screen).
- Projection = average marginal × number of screens − one-time.
- The stop rule reads the marginal average only.

## 13. Sample evidence and violations

The 10 sample screens (Business Location, Similar Bots, Business Start Page, Close Friends, Saved Messages Tags, Secret Chat, Chat Folder Link Preview, Colour, Story Settings, Blocked Users as the list) have 2,235 hand-written lines before, measured this session with `wc`: 2,129 `.m` lines (12 files, controllers and the Similar Bots and Blocked data sources) plus 106 `.h` lines (11 headers; Blocked Users has no controller header). `TGBlockedListPaging.{h,m}` is shared support and is not counted.

Features the sample uses: load to typed content with a failed state (all 10); save with guard, typed error and pop or toast (Business Location, Business Start Page, Close Friends, Chat Folder Link Preview, Secret Chat TTL); single or multi selection (Close Friends, Chat Folder Link Preview, Colour); navigation with params and a result (Business Location, Business Start Page, Similar Bots, Story Settings, Blocked Users; Saved Messages Tags and Chat Folder Link Preview take params; Secret Chat opens an unmigrated chat controller); action sheets with choice ids (Saved Messages Tags, Secret Chat, Story Settings); a text prompt with a limit (Saved Messages Tags, twelve characters); notification observers (Saved Messages Tags, Secret Chat, Colour, Blocked Users); pagination and swipe removal (Blocked Users); plugin components (Saved Messages Tags glyph and badge, Secret Chat fingerprint, Colour swatch, Business Location map, the chat bubble in other screens).

Silent errors and defaults in the sample. Each becomes a declared state or error, and the migration reports each as a behaviour change:

- Story Settings: a failed count load shows 0.
- Secret Chat: a failed encryption-key read drops the fingerprint without a message.
- Chat Folder Link Preview: a failed title read falls back to cached titles and "unnamed chat".
- Blocked Users: a failed load-more adds nothing and shows nothing.
- Colour: an unknown colour is treated as none, and the selection is allowed.
- Story Settings reads and writes `NSUserDefaults` directly, which the preference rule forbids. It moves behind the bridge.
- Switcher and bubble fallbacks in section 5.5 (accent background; radius 10.5).

### 13.1 Backlog: Saved Messages Tags (not migrated, not in the sample count)

Saved Messages Tags (`src/Screens/Chat/TGSavedMessagesTagsViewController.m`, its cell and data files, 716 lines with the filter controller) is recorded here as the next-phase backlog. It is not migrated in the sample, and the five-screen sample does not count it. The coordinator decided this on 2026-11-01.

Features it needs that the first five screens do not have:

- Plugin components: a tag glyph that can be a custom emoji (the cell draws `TGSavedMessagesTagData` glyph, or a custom emoji image when the glyph is an id), and a count badge. Both draw with app code and belong in app plugins (section 8), not in `uigen/runtime`.
- Notification observers: the controller observes `TGSavedMessagesTagsDidChange` and `TGCustomEmojiImagesDidChange` and reloads on each. The contract needs a declared observer that maps to a bridge method and a reload, with removal on dealloc generated.
- Action sheet with choice ids: each tag row opens a sheet with `show` (filter by tag), `rename`, and `cancel` (the cancel type). The sheet is a declared choice with ids, sent to the bridge; the bridge decides what to do with each id.
- Text prompt with a limit: rename uses a plain-text alert (`UIAlertViewStylePlainTextInput`) with a twelve-character limit. This is a declared prompt with a title, a limit, and a save and cancel pair, mapped to a bridge call with the typed text.
- Premium alert: a non-premium user who creates a tag gets a premium alert. This is a declared alert with a bridge-decided condition, not a spec condition.
- Navigation with params: the filter controller (`TGSavedMessagesTagFilterViewController`) takes the chosen tag as a param and returns nothing, so it needs the param form already in the sample, not a new feature.

Until these exist, the Saved Messages Tags controller stays hand-written. Its marginal cannot be measured yet.

### 13.2 Search filter bar

`TGSearchFilterBarCell` (branch `move-search`) is expressible with the Bar grammar in section 3.5: the chat-type strip and the saved-tag strip are two `Chips` children, the chat-scope and sender controls are two `Button` children, and the sender's member list is a completion-backed `sheets` getter. The strip's look comes from the environment's `styleScopeButton:`, the same style the old cell applied by hand.

Two behaviours of the old cell are not in the constructs: it drops the tag strip's 34 points when there are no tags and swaps that row for the 44-point scope row, so its height follows state, whereas a Bar's height is one number or one binding; and its sender sheet is keyed by a sheet "kind" and dismisses the keyboard before showing, neither of which is a prop. A screen that needs them must expose a bool binding for "has tags" and let the bridge own the keyboard and the sheet kind.

### 13.3 Avatar picker header

The element is named `AvatarPicker`, not `PhotoHeader` or a generic `Component` slot. A generic slot needs an app-written data class and slot cell, which is the hand-written `TGNewContactHeaderView` this replaces. Like Bar, it is a direct child of `Screen` and fills the same `tableHeaderSlotData`/`tableHeaderSlotHeight` pair; it is exclusive with a `tableHeader` prop and with a Bar. The name says what the element owns: the avatar button, its placeholder, the source sheet, the image picker and the returned image.

`TGNewContactHeaderView.m` is the only hand-written photo header in this app. `edit_profile` has no avatar or photo in its content or header, and group and channel creation raise a plain-text `UIAlertView` for the title; there is no second header to generalise from. The grammar therefore reproduces the one measured header and leaves the other screens free to adopt it when they gain a photo.

**Layout decision.** The old header puts the 70-point avatar at `(inset, 14)` and the two 44-point grouped name fields in the *same* header at `x = maxX(avatar) + 14`, `y = 14`, with 15-point field padding and stretched `GroupedCellTop.png`/`GroupedCellBottom.png` backgrounds. The fields are not rows of the first table section. Two forms were considered. Giving the following `Section` a leading inset would leave the fields as ordinary rows *below* the avatar, would also indent every other row in that section, and could not draw the grouped pair inside the header. Making the header contain the two grouped fields as `TextInput` children reproduces the measured x, y, widths and background art exactly. That is the form chosen: the generated `UGAvatarPickerField` descriptors keep the value, placeholder, edit delegate, return key and length limit, and the runtime cell lays them out in the grouped container. A screen whose name fields really are ordinary rows (edit_profile today) can use an `AvatarPicker` with no children; it then draws only the avatar strip. The one shape the construct cannot express is an avatar button that is hidden while its name fields stay in place: the old `showsPhoto = NO` branch shifts the group left without removing it. Here `when` hides the whole header, so such a screen must expose two header forms and switch between them.

The rest of the smaller design is deliberate. The element owns the placeholder art (both variants), the two captions, the press, the source sheet built from the supplied localized titles through the environment's `presentChoiceWithTitle:`, availability filtering, the picker presentation and the picked `UIImage` returned to a bridge delegate of shape `- (void)photoPicked:(UIImage *)image;`. It does not own:

- The address-book write, the contact import, the save guard or the form-changed callback. The picked image reaches the bridge, which stores it; the old data source's `saveToAddressBookFirst:last:phones:` and QR scanner stay in the app.
- Auto-focusing the first name on appear, the field's app text style (`TGStyleTextField`) and the name-changed revalidation. The generated field descriptors carry the value and the edit delegate; focus order is by child order only.
- The full-screen photo viewer, its zoom, page control, download-on-demand and long-press report flows. Those belong to a profile header, not to a picker.
- A sheet title, a destructive option or a sheet kind. The old sheet has no title and offers only camera and photo library; the source list is the two title bindings, in that order, with unavailable sources dropped.
- Group or channel photo art. Only `profile` and `generic` placeholders exist in the resource bundle; a screen that adds new art adds a placeholder case and a selftest rather than a new prop shape.

The environment gains `isImageSourceAvailable:` and `presentImagePickerForSource:anchorRect:inView:completion:`. The app implements them once in `TGTableKitEnvironment.m` using `UIImagePickerController` with `allowsEditing = YES` and `EditedImage ?: OriginalImage`, the same convention the old data source used; no screen changes are needed. The bridge stores the image in an `object` content field, which the next refresh binds back to `AvatarPicker.image`.
### 13.4 Profile header

The grammar element is named `ProfileHeader` rather than `AvatarHeader` or `IdentityHeader`: it is the header of a profile screen, occupies that screen's `tableHeader` slot, and its props are exactly the fields that header renders (identity, name, the badge forms and their detail line, status, variant, and the three taps). A more general name would promise a reusable component the grammar does not yet have, so the narrow name keeps the contract honest.

`TGProfileViewController+Header.m` does more than draw four views. The component covers the avatar (user or chat, resolved through the environment's avatar source, repainted when the photo loads), the name, the status line, the user/group variant with its height and offsets, and the three no-argument taps. It also carries the four badge forms. `badge` with `badgeTone` is the text glyph beside the name: the verified tick, the uppercase SCAM and FAKE words, or the emoji fallback. `badgeImage` is an `object` content field holding a `UIImage`, nil while the sticker preview is still downloading. `badgeAnimation` is an `object` content field holding a `UIView` the bridge has already loaded and started: the runtime only places it in the badge frame, so it reuses the app's `TGLottieView` as the TGS player instead of growing a second one. `detail` is a text line under the status for the "verified by" text or the emoji-status gift title; its presence adds 16 points to the data's height so the slot fits it. The runtime resolves the forms animation, then image, then glyph: a downloaded image or animation replaces the glyph the same way the old header hid its `TGEmojiLabel` when the `UIImageView` or `TGLottieView` became ready.

The bridge keeps the rules the view must not own. It applies the account-badge precedence scam > fake > verified; it suppresses bot verification and the account badges while an emoji status is shown; it downloads the sticker file, decodes the preview into the `UIImage`, and loads and plays the TGS file on the view it hands over; and it formats the "verified by <bot> - <description>" and "gift title, until <date>" strings. `TGPeerBadges` also carries `isPremium`, but this header never drew a premium mark next to the name, so the grammar has no premium form. The grammar carries only the resolved form and its detail line, never the downloader or the precedence. There is no `onBadgePress`: the old header taps only the avatar and the status, never the badge. It deliberately does not cover:

- The report sheet and alert raised by a long-press on a chat photo, and the report request itself. The `PhotoViewer` fires `onLongPress` with the page index; the bridge owns the reason sheet, the details alert and the report RPC.
- Cancellation of in-flight page downloads when the overlay closes. The bridge owns the downloads behind `onPhotoRequest`, so it must cancel them itself when the screen goes away; the runtime only stops asking.
- Live status refresh from the user/chat observers (profile change, emoji status change, online member count, permissions) and the hidden-presence hint alert on tapping the status. The generated header repaints when `status` changes in the content; a bridge that needs observer-driven updates refreshes the screen.
- The `TGDateLabel` relative-time formatting and the am/pm widths for a user's "last seen" line are supplied by the environment's status label factory; an optional `statusDate` int64 binding lets the runtime ask that label to format the live timestamp instead of storing one string in the bridge.

The crossfade on image arrival, the stretched `ProfileAvatarOverlay.png` ring (`ring`, on by default) and the 7-point table footer (`footerHeight`) are covered by the runtime and need no bridge code. With those three in place the screen can switch from the `{type: "TGProfileHeaderData", factory: "dataWithView:", args: [dto.headerView], ...}` slot to the `ProfileHeader` element.

### 13.5 Photo viewer

The construct is one element, `PhotoViewer`, a direct child of `Screen`. It is a presentation, not a row or a slot: it contributes no height and no cell, and at most one may appear. It is named for the single thing it does — the full-screen profile photo overlay — rather than `Overlay` or `Modal`, because those names would promise a general presentation system the grammar does not have; iOS 6 has one full-screen modal and no general overlay stack. The narrower name keeps the contract honest: this element exists to replace `TGProfileViewController+Header.m`'s `avatarTapped` overlay.

`photos` is a list field, so it reuses the contract's item machinery rather than inventing a second "array of photo objects" type. The item must declare `image` (an `object` holding a `UIImage`, nil until the page is downloaded) and `needsDownload` (a bool): those are the two facts the old overlay reads from its `fileId` dictionaries. `index` is an optional `int` binding for the page to open on; the runtime owns the page control afterwards. `onPageChange` and `onPhotoRequest` take the page index (`- (void)photoPaged:(NSInteger)index` and `- (void)photoRequested:(NSInteger)index`); `onLongPress` takes the page index and the press point (`- (void)photoLongPressed:(NSInteger)index point:(CGPoint)point`).

The generator writes a `UGPhotoViewerData` onto the screen and wires the `ProfileHeader`'s photo button to present it from the avatar's frame. The runtime `UGPhotoViewer` owns the black full-screen view, the paging scroll view, the page control, the tap to close, the long-press recogniser, the zoom in from the avatar and zoom back out on close, and the on-demand page loading: it asks for page `i` only when `i` is within one of the current page and the item reports `needsDownload`, and it repaints a page when the bridge reloads the list with the image filled in. The bridge supplies the photos through the list and handles the three events; it does not build, present or dismiss any view.

What the construct does not carry, and why:

- The report sheet, the details alert and the report RPC stay in the bridge. `onLongPress` reports only the index; the reason titles, the "verified by" style detail and the toast after `reportChatPhoto:fileId:reason:text:` are app strings and app actions, not view state.
- Cancellation of in-flight page downloads on close. The runtime stops requesting pages, but the bridge owns `TGFileDownloadService` and must cancel its own requests; there is no `onClose` event because downloading is the bridge's concern, not the overlay's.
- The avatar crossfade when the header photo arrives, the stretched `ProfileAvatarOverlay.png` ring and the 7-point table footer belong to the header runtime, not the viewer; the viewer only reads the avatar's frame at open time.
- The old overlay fetched the photo list itself with `profilePhotosForUser:offset:limit:` and kept dictionaries keyed by `fileId`. Here the bridge puts the list in content and reloads it, so the runtime never sees a `fileId` and never decides a limit; the page images and the `needsDownload` flag are the whole contract.
## 14. What remains untestable by data

- Pixels. Whether a bubble, a plate or a switch looks like the original needs screenshots, the look-verify skill, and a human. Data can prove the values are the ones declared, not that they look right.
- Text measurement and line breaking. Widths of labels depend on UIKit font metrics; host tests cannot measure them, so only device or simulator tests can.
- Timing and feel: animation curves, gesture thresholds, touch slop, scroll deceleration.
- Plugin geometry and drawing. A plugin's `drawRect:` is tested by its own tests, not by the generator.
- Runtime tokens. Overrides (per-chat colours) are checked for the names and the types, not for the colours chosen.
- Bridge behaviour. The generator proves the bridge has every method; whether the bridge calls the library correctly is a bridge test.
- Accessibility labels and VoiceOver. Not in the subset yet.

## 15. Decisions

Made at the go:

1. Screens are the TSX subset in this design, with a generated `.d.ts` for editors.
2. Styles are `.ts` `StyleSheet.create` objects with the named extensions in 5.1.
3. Layout is Yoga, React Native's flexbox engine, behind a layout interface (section 6). Revised on 2026-10-31: the first choice, our own subset engine `UGFlex`, is withdrawn. Unsupported properties are declared errors, not silent behaviour.
4. The prefix is `UG` in the source and is rewritten to the app's prefix at copy time. No macro aliases.
5. The 10-screen proof (P4) runs after P1 to P3, each phase merged only on the coordinator's word.
6. The mapper add-on (section 10) is a documented option, not built. The coordinator decided on 2026-10-31 not to build it now and to revisit it when screens are converted. The accounting in 10.6, about +73 lines for the two mappings against about 1,270 one-time, stands.

## 16. Binding layer: tried and removed

Built on the branch from `ddd057bc` to `b7b59aa2`, and removed by revert commits after them. The layer read a `.bind.ts` file per screen, checked it against the screen spec and a seam file (`services/tdlib.json`), and emitted a generated delegate base, `UG<Name>BridgeBase`, whose TDLib calls were the bindings. Hand code was reduced to hook overrides and pure converters. Four screens were bound: Business Location, Similar Bots, Close Friends (with a `call<Step>` escape hatch), and Business Start Page. The generator was `uibind/` (about 1,100 lines), plus the seam and a refactor of `uigen/generator/screen.lua`.

Measured at the end of the batch (lines; hand = bridge `.h` plus `.m`):

| Screen | Hand before | Hand after | Binding | Converter | Client removed | Net | Generator growth |
|---|---|---|---|---|---|---|---|
| Business Location | 86 | 19 | +24 | +8 | −19 | −54 | 0 |
| Similar Bots | 85 | 38 | +22 | +30 | −21 | −16 | 0 |
| Close Friends | 118 | 22 | +27 | +50 | 0 | −19 | +60 |
| Business Start Page | 88 | 30 | +25 | +11 | −17 | −39 | +7 |
| Total | 377 | 109 | +98 | +99 | −57 | −128 | +67 |

"Client removed" is the client and facade code the bindings made dead. "Generator growth" is the escape hatch (check +18, emit +42) and the seam (+7). The one-time cost was 1,174 lines at the baseline plus 67 of growth, 1,241 in all. The average saving was 32 lines per screen, so break-even was about 39 screens in total, roughly 35 more than these four. Without the client removal the average falls to 18 and break-even to about 70. The store hook was never built: the contacts write-back already sits inside `contactsWithCompletion:`, which the escape hatch reaches.

Why it was removed: the layer paid for itself only at about 39 screens, and the pool of spec-path screens that call TDLib was these four. The other spec-path screens make no TDLib calls, and Folder Icon uses hardcoded names. Kept, main would stay about 1,113 lines heavier (1,241 one-time less 128 saved), and every TDLib or runtime change would have to go through the generator too.

What stays: the table-kit footer fix (`4cc51e58`). A footer-only change on a plain table now draws the table again, because the plain style has no footer view to update in place.

To try again, one of these has to hold: at least about 40 screens of this shape are reachable, or the generator and seam together cost under about 320 lines (ten screens at the measured average).

Final scope (owner, 2026-11-01): there is no binding generator, in the library, in the app or anywhere else. The screens' logic lives in hand-written delegate implementations that call the generated service layer, and nothing generates them. The layers in sections 17 to 19 are the result, and this section stays as the record of the attempt. Its line counts are the measured evidence for that decision.

### 16.1 Second record: the bridge object removed, the mapping kept (wave 2)

Within the owner's scope, the bridge object went away. The generated controller holds its bridge weakly (`701fa37a`); `initWithBridge:` still retains a separate bridge, and a subclass that is its own bridge calls `init` and sets `self.bridge = self`. Bot search, chat links, time zone picker and storage downloads conform to their generated bridge protocol and keep the state and the row building that their bridges held (`333cbc6c`). No binding, no generated delegate code.

Measured hand-written `.h` and `.m` lines (`wc -l` at each revision; generated code and the Lua specs are not counted; `ScreenBridge` files count as hand code):

| Screen | Before wave 2 (`86a0832f`) | Now (`333cbc6c`) | Net |
|---|---:|---:|---:|
| bot_search | 192 (controller 118, data source 74) | 184 (controller 184) | −8 |
| chat_links | 242 (controller 162, data source 80) | 225 (controller 225) | −17 |
| time_zone_picker | 68 (bridge 68) | 73 (controller 73) | +5 |
| storage_downloads | 351 (controller 351) | 364 (controller 364) | +13 |
| total | 853 | 846 | −7 |

What the controllers still hold, and why. In storage downloads, about 60 lines are the paging state machine (a generation guard, the page offset, the loading flags); about 30 are the TDLib file-name fetch; about 30 are the download and file-state observers; about 100 are the per-entry and clear action sheets and their handling; about 40 are the mapping, the content fill and the row class; the rest are imports, enums and declarations. The paging, the name fetch, the observers and the sheets are logic with TDLib calls or UIKit in it; they stay in the controller as delegate implementations. The mapping (about 40 lines) is what a binding would remove. §16 and §17 keep that out, so the screen grows by that amount.

Two effects of the change are not in the table. The host tests that drove the chat links and bot search bridges were removed, because the controllers are not in the host test target; their logic is now checked only by the build and the uigen goldens. The chat links `loader` seam is gone: the controller calls the service facade `TGBusinessService` directly, as its other calls already do.

## 17. Extraction: the library, the app and the service layer

Status: designed (2026-11-01), built in the steps of 17.5. The library is the interface generator. The Telegram-specific service layer is not part of it.

### 17.1 Three parts

- Library: the interface generator, in `library/uigen/`. It reads UI specs (`.tsx`) and style files (`.ts`) and writes the screen's DTOs, its delegate protocol, its UIKit controller and the table kit's runtime (`UG*`, prefixed at copy time). It knows no service, no library type and no app name. It is built on the OpenAPI Generator model (section 18): templates are resources in the library, options come from a config file and flags.
- App: this repository's root. It holds the UI specs (`screens/`), the style tokens (`tokens/`, `styles/`), the config (`uigen.json`), the hand-written delegate implementations (the business logic of each screen), the plugins (hand-written ObjC components), and the template overrides, if any.
- Service layer: our repository only, outside the library. `tools/tdlib` (the TDLib schema reader) and `services/*.lua` (the service specs and the generator `tools/services`) turn TDLib into the service classes the delegates call. The same service layer also generates the demo backend (real or fake, owned by the demo worker). A second library would get its own service layer, and the library would not change.

The rule that holds the boundary: the library generates what is the same for every app, and what depends on a library, a service or a Telegram name is generated outside it, or written by hand.

### 17.2 Repository layout

```
library/uigen/         the interface generator (17.1)
  spec/                reader (literal subset), checker, styles, png, registry, dts
  generator/           screen (the .tsx generator), copy (the runtime copy with the prefix rewrite)
  templates/           objc/ and swift/ template sets, grouped by artifact (18.3)
  template/            the template engine (18.4)
  model/               the codegen model builder (18.2)
  runtime/             UG* kit (32 files, 3,302 lines measured)
  schema/              the component catalogue
  lint/                the library lint mechanism (18.5)
  tests/               selftests with golden output
  generate.lua         the one entry point (18.5)
  docs/parity.md       what the grammar expresses
app (repository root)
  screens/             UI specs: 138 .tsx screens, all listed in uigen.app.json; no legacy .lua spec remains
  tokens/              fidelity presets and tokens
  uigen.json           the app's config (18.5)
  src/                 hand-written delegates and plugins
  tools/lint/library_neutral.lua   the library-neutral word list (17.4)
  tools/tdlib, tools/services, services/   the service layer (ours)
  vendor/uigen/        the vendored library, after the P6 step (17.3)
  vendor/uigen.manifest.json       its manifest
```

### 17.3 Consuming the library

Now: `library/uigen/` is a directory of this repository, and the build reads it by path. There is no copy and no manifest yet.

Later (P6, section 12): `library/uigen/` becomes its own repository. Classicgram vendors it as `vendor/uigen/` with `vendor/uigen.manifest.json`, which lists every file with its SHA-256 and the upstream commit. The build recomputes the hashes; a changed, missing or extra file in `vendor/uigen/` fails the build. Upgrading means copying a new tree, regenerating and running the gates. The manifest change is the audit trail. The P6 stop rule is unchanged: stop if the app build needs a file that is not in the manifest.

### 17.4 What in the library is still Telegram-specific, and how each part is removed

Measured with `grep -rnE "Telegram|tdjson|tdlib|TDLib|TGClient|\bTD[A-Z]|\bTG[A-Z]" uigen`: 0 matches in `uigen/generator`, `uigen/spec`, `uigen/runtime` and `uigen/schema`. The remaining matches are the following, and each has a removal step.

| Where | What | Removal step |
|---|---|---|
| `uigen/lint/app_identifiers.lua`, lines 12 and 110 to 129 | the lint's word list (`telegram`, `tdjson`, the `TG` and `TD` rules) and its tests, which name app classes | done in G4: the word list and prefixes are in `tools/lint/library_neutral.lua`; the library keeps only the mechanism, `lint/neutral_names.lua`, which takes its rules as a table from the caller. The old lint read `library/src`, which does not exist, so it checked no app name; the new one reads the app's `src/` |
| `uigen/generator/screen.lua`, line 246 | the error message names the app's file `tokens/fidelity.lua` | the presets arrive as an argument (done in G3b: `fidelityModule` or the caller's table) and the message names the argument (done in G4) |
| `uigen/generator/copy.lua` and `screen.lua` `generate_specs` | they assume `root/uigen/runtime` and `root/screens` | the spec and output directories arrive as the options `screens` and `output` (done in G3b); `copy.lua` takes the runtime directory as its first argument (done in G4; the config option `runtimeDir` is not built) |
| `uigen/tests/fixtures/business_location.tsx` and `uigen/tests/screen_selftest.lua` (lines 45 and 83) | fixtures that are this app's screen and its string keys (`Business.Location`) | renamed to `fixtures/venue.tsx`, a screen with the same shape (done in G4); the app-screen expectations moved to `tests/uigen_golden/app_screens_selftest.lua` (done in G4) |

The runtime needs no change: it has no Telegram name, and the `UG` prefix is rewritten at copy time. The generator's `TG` prefix comes from the config (`prefix` in `uigen.json`), not from the source.

The mechanism collects the app's global names from `src/` by reading each function or constant definition. The app's `int main(` made `main` an app name, so the toy's host driver (its C entry point, which every C program defines) was refused. `global_names` in `lint/neutral_names.lua` skips that one name (`ENTRY_POINT`), and its self-test has a case for it (G5). No other name is exempted, so the lint still refuses every other app identifier.

### 17.5 Steps and gates

1. G2: this section and section 18 and 19, documentation only.
2. G3: the move. `git mv uigen library/uigen`, with the path edits in `xmake.lua` in the same commit and no content edits. The full gate chain must be green before step 3.
3. G3b: the emitters become templates and config with no change of output. Golden copies of the current generated output (the nine spec-path screens, five files each, 45 files) are kept under `tests/uigen_golden/expected/`, and `tests/uigen_golden/golden_selftest.lua` compares them byte for byte through the entry point. A difference stops the step and is reported. Done: 137 checks, 0 failures; the runtime copy is not in the golden set and is unchanged by G3b.
4. G4: the library-neutral lint in `tools/lint/`, the removal of the leftovers of 17.4, and the neutral example screen.
5. G5: the toy (`library/uigen/examples/toy/`), with two screens, a hand-written delegate in both, generated through the same `generate.lua` as Classicgram. Objc output is compiled and driven by a host test. Swift output is generated and golden-tested; it is not built, because the iOS 6 SDK cannot build Swift (18.6). The one template override and the one flipped option are checked by the golden test. Done: two screens, delegates in `app/objc` and `app/swift`, the override `templates/content.m.tmpl` (through `templateDir`), the flipped option `generator: swift`; the objc host test (`host/`, run by `tests/host.lua`, 36 checks), the Swift golden and parse check (`tests/golden.lua`, 55 checks; `tests/swift.lua`). The host test drives the real table controller through the library's UIKit shim; see 18.8 and 18.9.

### 17.6 Accounting

Moved lines are not cost. The one-time cost is the new library code: the template engine, the codegen model, the config reader, the lint mechanism and the toy. Each is reported with its line count when it lands. Landed in G5: `generator/screen_swift.lua` (537 lines) and `templates/swift/screen/` (about 100 lines); the toy's own code (specs, delegates, host shim, harness) is about 790 lines, and its reviewed output about 440 lines of goldens. The Swift builders are a second spelling of the objc statement builders; a shared statement layer would remove that duplication and is not built.

### 17.7 Standalone library: the split and the vendor manifest

`library/` is the root of the library. It holds `uigen/` (the code, the templates, the runtime, the UIKit shim, the toy), `README.md` (what it is, how to generate, the config table, the template override guide, how an app vendors it), `tests/run.lua` (every library test, needing no app: `xmake l -P . tests/run.lua`) and `tools/vendor.lua`. No file under `library/` names a path outside it: the toy's tests find the library from their own location, and the self-tests already did. A copy of `library/` outside the tree passes its own run (`/tmp/libcheck`: 14 tests, 0 failed, the same run as the Classicgram gate's step `library-standalone`).

The split is the owner's decision and is not done. `git subtree split --prefix=library -b uigen-standalone` writes a branch whose root is `library/`, with the history of the commits that touched `library/`. The owner creates the external repository and pushes that branch as its `main`. Classicgram then vendors the result as `vendor/uigen/` (P6). The license is also the owner's decision; no LICENSE file is written.

The vendor manifest, `vendor/uigen.manifest.json`, is written by `tools/vendor.lua manifest <library root> <out> version=V commit=C config=F templateDir=D`. It records the SHA-256 of every file of the vendored set (`uigen/` without `tests/` and `examples/`), keyed by its path under `vendor/uigen/`, and the library's version and commit, the app's config file and its template override directory. `tools/vendor.lua check <vendor dir> <manifest>` exits 1 and names each missing, changed or extra file; its self-test covers those three cases. The format is in `README.md` ("Vendoring").

### 17.8 The app manifest

An app names its screens in one root file, `uigen.app.json`, and the generator takes that file as its entry point: `generate.lua uigen.app.json`. Its keys are `uigen` (the format version, 1), `app`, `config` (the options file), `generator`, `options` (option names as in the config file), `styles` (style files), `legacy` (Objective-C classes of hand-written screens that a screen navigates to) and `screens` (id to `{"$ref": spec file}`, in the style of an OpenAPI document). The id is the spec file's stem, because the class name is derived from the stem.

The graph is not stored. The `navigate` entries in the specs are the only source: the checker records each navigate with its target, params and result delegate (`report.navigates`), and the target's class is in `report.targets`. The manifest check resolves each target class to a screen the manifest generates (by the class `prefix + name + "Controller"`) or to a declared legacy class, and names the edges. A second, stored graph would be a second copy of what the specs say, and would drift. `--graph` prints the derived edges; `--check` validates without writing.

The checks, all reported together: every listed file exists and parses and passes the checker; an id is lower_snake_case and equals its file stem; two screens do not generate the same class; every declared target resolves; every legacy class is some target's class; every `screens/*/*.tsx` is listed (an orphan fails); each style file exists and parses. The style list is checked but no screen consumes a style file yet, so it does not change output.

The app builds through the manifest: `generate_manifest("uigen.app.json")` in `xmake.lua`. `tests/uigen_golden/app_manifest_selftest.lua` checks that the manifest route writes the same nine files, byte for byte, as the `uigen.json` route. The 129 legacy `.lua` screens are not listed. They are not spec files, the generator does not read them, and 129 hand-written entries would be checked by nothing; each joins the manifest when it is migrated to a `.tsx` spec.

The checker and the screen emitter changed for this: `check_module` returns `targets` and `navigates`, and `screen_name(stem, mappings)` is the one place a stem becomes a class name. `generate_specs` takes an explicit `specs` list when the manifest gives one, and scans `screens/*/*.tsx` when it does not.

### 17.9 Editor support: the grammar as data, the emitted files

The contract grammar and the manifest grammar are data, in `uigen/schema/contract.json` and `uigen/schema/manifest.json`. The checker, the manifest module and the emitters read them, so none of them keeps its own copy of a key list. `contract.json` also holds the event shapes (`events`), which the `.d.ts` writes out.

`uigen/editor/emit.lua` writes `uigen.d.ts`, `uigen.schema.json` and `uigen.manifest.schema.json` into `uigen/editor/`. The golden self-test (`tests/editor_selftest.lua`) and `emit.lua --check` fail when a committed file is not what the grammar emits. `emit.lua --validate` checks a real `uigen.app.json` or `uigen.json` against its schema with `editor/validate.lua`, which reads the subset of JSON Schema the emitter writes.

Checking the `.d.ts` against real code found three faults in the earlier emitter, all fixed: the catalog's `View` kind made `ViewProps extend ViewProps`, so the shared props are `CommonProps`; the event object lacked `pick` and the `off` key beside `navigate`; and `tsc` found no export for the component values the screens import. The nine Classicgram screens and the toy's two screens pass `tsc --strict` against the emitted file (TypeScript 5.9.3, by hand; the gate does not run `tsc`, which needs npm). A deliberately wrong screen fails with three errors (a content type, an enum value, an unknown event key), so the check is not passing for lack of input.

The bindings are declared as loose globals. A per-screen type for `dto` (from that screen's `content`) is `emit_screen`'s job, and is not yet part of the editor file.

### 17.10 Scaffolding: `new-app` and `new-screen`

`uigen/scaffold/scaffold.lua` has two commands. `new-app <dir>` writes a complete app into an empty directory: the manifest, `uigen.json` with a `fidelityModule`, a tokens file with the presets the sample names, one sample screen, a style file, a strings file for the sample's title, and a hand-written bridge stub. `new-screen <manifest> <id>` adds one screen file from a template and lists it. The templates are `uigen/templates/scaffold/*.tmpl`, rendered by the same engine as the generator's own templates, so they are resources and not Lua strings.

Each command checks its own result before it returns. `new-app` checks both config files against the editor schemas and the manifest against the checker, and removes what it wrote if a check fails. `new-screen` checks the whole manifest after the change, and restores the manifest's original bytes and removes the new file if that check fails. A refusal (an id already listed, a file that exists, a directory that is not empty, an invalid app name or prefix) happens before any write, so a refused command leaves the tree as it found it. The test checks the manifest bytes after a refusal.

Two things were found by the test and fixed in the templates. A `Screen` title and a `TextInput` placeholder are localization keys in the checker, so the sample's title is a key and its string is in the scaffolded strings file; the placeholder is left out. And the stub's property named `label` synthesized a `setLabel:`, which the stub's own `setLabel:` then overrode, so `self.label = value` called itself; the property is `labelText`. `-Wall -Werror` found the second when the stub was compiled against the generated headers.

The scaffold's stub is compiled, and the scaffolded strings are compiled. The generated controller is not, because that needs the UIKit shim, which is the toy host test's job; a scaffolded app therefore has a checked manifest, checked config and a stub that compiles, but its controller is not yet compiled.

### 17.11 The list bridge

A screen whose rows are the elements of a list that the app loads (the common case behind the converter's refusals "rows come from the data source getter") declares a `list` entry in its contract instead of a hand-written data source. The entry names the content field that holds the items (`items`), the class of one loaded model (`model`), how its values are read (`access`: `dictionary` reads `model[@"key"]`, `object` reads a property), the content flag that is on until the first load ends (`loading`), the header files with the converters (`imports`) and, for each item field, the source key (or several keys) and the converter (`via`). The generator then emits `<Name>ListBridge`, a bridge that holds the models, builds the content and the items from them, loads through one handler method and forwards the selection and every derived getter. The app writes a controller that subclasses the generated controller, creates the list bridge, sets itself as the handler, and implements `loadModelsWithCompletion:`, `selectModel:` and the derived getters. The checker rejects a field without a converter, an item field the list does not map, a content field with no source, items that do not name a list field and an access that is neither `dictionary` nor `object`. The Swift emitter refuses a `list` entry until it has the same bridge.

More than one list on a screen is `lists`, a map from the content list field to the same entry without `items`; a contract has `list` or `lists`. All lists share the one `item` shape, and each maps every item field from its own model class. The handler loads every list in one call (`loadModelsWithCompletion:` with a dictionary of models by list name) and has `select<Name>Model:`, `isSelected<Name>Model:` and `set<Name>Model:on:` for each list; the list bridge keeps the models of each list in `<name>Models`, and each list item knows its list by `listIndex`. Item fields can also be a model's position in its list (`{position: true}`) or computed from the whole model (`from: "self"`). A section can hold several row templates, each with `when` on an item flag, to show one kind of row per item; a link cell (`accessory="link"`) and a title-only cell (`titleStyle` with no press and no detail) cover the rows the legacy data sources built by hand. `tools/screens/check_screen.lua <output dir> <spec>...` checks and generates single screens to a scratch directory.

## 18. Generator architecture

Status: G3b and G5 done (2026-11-01). The emitter (`library/uigen/generator/screen.lua`, 872 lines before G3b) built Objective-C text by string concatenation. It now builds a per-screen model and renders the objc screen templates (`library/uigen/templates/objc/screen/`); its output is byte-identical to the goldens. The full model of 18.2 and the interface and styles split of 18.3 are not built yet; the Swift target (18.6) is built for the forms the toy uses. Each section below says which part is built.

### 18.1 Pipeline

```
UI specs (.tsx), style files (.ts)  --> readers and checkers --> codegen model --> templates --> files
config (uigen.json), flags (--set, --template-dir)  -----------------^
```

Each stage is a pure function of its inputs. A template reads only the model, never a spec or the config. A file is written only when its content changed, so a rebuild touches only what changed.

### 18.2 The codegen model

The model is a Lua table: the analogue of OpenAPI Generator's `CodegenModel`, `CodegenProperty` and `CodegenOperation`. The fields this generator needs:

- `target` (`objc` or `swift`), `options` (the resolved config, 18.5), `artifacts` (the files being generated).
- `types`: the DTO types of each screen's content and items: `{name, className, fields}`, where a field is `{name, propertyName, type, nullable, list}` and `type` is `{kind (bool | int | int64 | double | text | list | object), mapped, imports}`. `mapped` is the target spelling from `typeMappings`.
- `screens`: `{name, className, content, items, delegate, controller, sections, rows, bars, navigate, observe, vendorExtensions}`. `delegate` is `{protocolName, methods: [{name, kind (load | save | select | derived | action | observe), params, returns}]}`, the protocol the app's delegate implements.
- `runtime`: the list of the kit's files after the prefix rewrite.
- `styles`: the resolved style records per target (`UGStyles.h` and `UGStyles.m` in the current design).
- `imports` and `reservedWords` for the target, and `protocols` from the config.

Every object carries `vendorExtensions`: the keys that begin with the configured prefix (`x-`) in the spec. The generator passes them to the templates as data and attaches no meaning to them, so an app can add a template input without a library change. The exact field list is fixed by G3b, from the emitter it replaces; this list is the contract for the templates, and a field is added only when a template needs it.

### 18.3 Template sets on disk, per target generator

```
library/uigen/templates/objc/interface/   dto.h.tmpl, dto.m.tmpl, delegate.h.tmpl, controller.h.tmpl, controller.m.tmpl, screen.m.tmpl
library/uigen/templates/objc/styles/      styles.h.tmpl, styles.m.tmpl
library/uigen/templates/swift/interface/  the same artifact grouping, Swift syntax
library/uigen/templates/swift/styles/
```

Built in G3b: `templates/objc/screen/`. Built in G5: `templates/swift/screen/`, the same grouping in Swift syntax (`content.swift`, `bridge.swift`, `controller.swift`, and the fragments `method_build`, `method_load`, `method_save`, `method_pick`). The objc set holds `content.h`, `content.m`, `bridge.h`, `controller.h` and `controller.m`, one per file the emitter writes, and six method frames: `method_build`, `method_load`, `method_save`, `method_save_completion`, `method_open` and `method_pick`. Each file is `<name>.tmpl`. The frames are fragments: the generator renders them and removes the final newline, then places them in the controller. Lookup: the option `templateDir`, when set, is searched first, and a file with the same name there replaces the set's file. That is the only override mechanism; the list of directories (`templateDirs`) is not built. A template is never patched by the generator. The runtime is not a template: it is copied, with the prefix rewrite of `copy.lua`.

Target generators are selected by `generator`. A target has its own template set, its own `typeMappings` (objc: `long long`, `NSString *`, `BOOL`, `double`; swift: `Int64`, `String`, `Bool`, `Double`), its own reserved words and its own file extensions. Nothing else differs; the model is the same for both.

### 18.4 The template subset (`library/uigen/template/engine.lua`)

Written in Lua and kept small: no filters, no lambdas, no inheritance. Built in G3b; `library/uigen/tests/template_selftest.lua` checks each rule below (30 checks).

- `{{name}}`: the value, written as it is. There is no escaping rule: the model already holds target text, so the engine does not rewrite it. The tag name must be an identifier. `{{.}}` is the current element of a list of scalars.
- `{{#name}}...{{/name}}`: over a list, renders once per element (a table element is the new frame, a scalar element is `{{.}}`); over a boolean, renders once when true; over an object, renders once with the object as the frame. Names resolve through the frames from the innermost outward, so a nested section sees its parent's names.
- `{{^name}}...{{/name}}`: renders when the value is false or an empty list. A missing value is an error in both forms, never an empty value.
- `{{> name}}`: a partial, looked up through the template chain of 18.3. When the tag is alone on its line, that line's indentation is applied to every line of the partial.
- A section or partial tag alone on its line takes its line's indentation and newline with it, so the tags leave no blank lines.
- Not in the subset: `{{{name}}}` and `{{"name}}` (neither exists), comments (`{{!` is refused), filters and lambdas.
- Errors name the template file and line: an empty or unclosed tag, a name that is not an identifier, an unclosed section, a mismatched or unopened closing tag, a missing value, a value of the wrong kind for its tag, and a partial that the loader does not have. None falls back to an empty string.

### 18.5 The config file, the flags and `config-help`

Built in G3b. One optional file, `uigen.json`, at the app root (the xmake json module reads it; a missing file means the defaults). Flags override it. Every key in the file must be an option of the table; an unknown key, a value of the wrong type, or an unknown `generator` is an error that names the file. The table is data in `library/uigen/schema/options.json`, and `generate.lua --config-help` prints it, so the two cannot disagree.

Built options:

| Option | Flag | Type | Default | Meaning | Classicgram (`uigen.json`) |
|---|---|---|---|---|---|
| `generator` | `--generator` | `objc` or `swift` | `objc` | the template set and the statement builders of the target, `templates/<generator>/screen/`; swift covers the forms the toy uses and refuses the rest by name | `objc` (default) |
| `prefix` | `--prefix` | string | `UG` | the class prefix written in place of `UG` in every name and line | `TG` |
| `screens` | `--screens` | string | `screens` | the spec directory, relative to the root, read as `<screens>/<group>/<screen>.tsx` | `screens` (default) |
| `output` | `--out` | string | `build/generated/uigen_screens` | the output directory; relative paths come from the root | `build/generated/uigen_screens` |
| `templateDir` | `--template-dir` | string | `""` | template overrides, relative to the root; a file named like a template replaces that template | none |
| `fidelityModule` | `--fidelity-module` | string | `""` | a module, relative to the root, whose `tokens()` returns the fidelity presets | `tokens.fidelity` |
| `typeMappings` | config file only | object, spec type to Objective-C type | `{}` | overrides for `text`, `bool`, `int`, `int64`, `double`, `object`; an unknown spec type is an error | none |
| `nameMappings` | config file only | object, spec file stem to screen name | `{}` | the screen name in place of the CamelCase of the stem | none |

The root is the project directory, or `--root`. The entry point is `library/uigen/generator/generate.lua`: `generate.settings_for(root, config, overrides)` resolves the settings, `generate.generate(settings)` writes the files, and `main(...)` runs the command line. The Classicgram build calls the first two with `uigen.json`; the golden test does too.

Command-line examples:

```
xmake lua -P . library/uigen/generator/generate.lua --config-help
xmake lua -P . library/uigen/generator/generate.lua --config uigen.json --out build/generated/uigen_screens
xmake lua -P . library/uigen/generator/generate.lua --config uigen.json --template-dir templates-overrides
```

Not built, kept as the design for later steps: `artifacts` (writing only some files), `protocols`, `baseClass`, `stringsPrefix`, `fileLayout`, `vendorExtensions`, a `--set key=value` flag, and `--dump-config`.

### 18.6 The Swift target and the iOS 6 ceiling

AGENTS.md sets the iOS 6 SDK as the ceiling. Swift arrived with Xcode 6, and its toolchain and runtime come with that Xcode, which has no iOS 6 SDK. So Swift cannot be built against the ceiling. The Swift target is generated and golden-tested by the library, and it is not built for Classicgram. It is built in G5 for the forms the toy uses (18.8); any other form is refused with its name. Its output is checked with `swiftc -parse` and not compiled, because the iOS 6 SDK cannot build Swift. It serves apps whose deployment target allows Swift. Its cost is its own template set and its own type and reserved-word tables, about the size of the objc set (estimate). Nothing in the library's model is objc-specific, so a second target does not change the model.

What the Swift target lacks to be a real target. It refuses by name, in `generator/screen_swift.lua`: a Cell form other than the switch, destructive, checkmark, text and value rows (line 202); a Section child other than a Cell or a FlatList (line 208); a Screen element other than a Section (line 244); `navigate` (line 138); a save action other than `actions.save` (line 146); a `rightItem` beyond title, onPress and enabled, so no left item (line 267); a save success other than pop or pop with a toast, and a failure other than a toast (lines 317 to 325); a save guard other than `blankWhen` over one text and one bool field, with an alert (lines 337 to 340); a load failure other than a toast (line 361); a delegate payload the bridge does not carry (lines 129 and 424); a value outside the Swift target (line 108); a FlatList whose data is not a contract list, and a key that is not a text item field (lines 228 and 232); a table style other than grouped or plain (line 484). Beyond the refusals, it is not a target yet: its output is parse-checked only, never type-checked or compiled, because no toolchain for iOS 6 builds Swift; the Swift controllers' use of the Objective-C runtime (the bridged names, and the `UGTableScreenController` initializer they call) is not verified; the hand-written Swift delegates in the toy are not used by any test; and the reserved-word handling is tested only against the toy's names. The Classicgram app is iOS 6, so its generated screens stay objc.

### 18.7 Kept hand-written Lua, and why it stays

The generator code that is not a template is listed here so that every line has a reason.

- `library/uigen/generator/generate.lua`: the command line, the config read and the flag parsing. Parsing flags and calling stages cannot be a template.
- The spec reader and the checkers in `uigen/spec/`: parsing and checking must refuse what they do not know, with a position. A template cannot do that.
- The screen model: `library/uigen/generator/screen.lua` computes each statement and the data of each template from the checked spec. It decides what a field is and which row builder applies, which is logic, not text. A separate `library/uigen/model/` is not built.
- `library/uigen/template/engine.lua`: the subset of 18.4.
- The file writer and the copy of the runtime: write a file only when it changed, rewrite the prefix.
- The type and name mapping: a table lookup from the config, with no code path per target language.

Done in G3b: the text of every generated file and of every method frame (the signatures, the fixed lines, the block skeletons) is a template, and the string-concatenating functions that wrote it are gone. What stays in the emitter is the statement text inside a method body (the expressions, the row constructors, the navigation calls): it is computed from the checked spec, so it is logic, not fixed text.

### 18.8 The toy and its host test

`library/uigen/examples/toy/` is the second app. `screens/` holds two specs: `shelf/pick_shelf.tsx` (a list whose rows pick an item) and `notes/note_editor.tsx` (a form with a save guard, a switch, a row derived from the content, and a destructive row). `uigen.json` sets the prefix `TY`, the fidelity module and `templateDir: templates`. `templates/content.m.tmpl` is the one override. `app/objc` and `app/swift` hold the hand-written strings and delegates, which implement the bridges. `expected/objc` and `expected/swift` are the reviewed output. `host/` is the objc host test, and `tests/` holds `host.lua` (the objc host test, run through `generate.lua` and the runtime copy), `golden.lua` (both targets byte for byte, and the override and the flip) and `swift.lua` (`swiftc -parse` on the generated and the hand-written Swift).

The objc host test compiles the generated objc with the runtime's model files (`UGTableScreen`, `UGTableRow`, `UGTableSection`, `UGTableBarItem`, `UGTableKit`, `UGTableOption`, copied with the toy's prefix) and drives the generated controllers through them. The real `UGTableScreenController.m` is compiled with every other runtime file (`runtime/*.m`, copied with the toy's prefix), against the library's UIKit shim (18.9). The view layer is the shim's: the test loads the view the way UIKit does (`[controller view]` runs `viewDidLoad`), and it reads and drives the cells, fields, switches and buttons through the table, so the controller's cell building, change handlers and reload path run. The driver's `int main` is the C entry point; the neutral lint reads it as no app name (17.4). The environment double (`host/TYToyEnvironment.m`) implements every method of the environment protocol: the methods the toy's screens reach return plain values, and the rest raise, so a call the toy does not support fails loudly. The stand-in controller of the first G5 commit is gone.

### 18.9 The UIKit shim

`library/uigen/host/UIKit/UIKit.h` declares the UIKit identifiers that the runtime and the generated code use: 66 classes, constants and enums, and every selector the runtime sends to them. It is compiled with the runtime and the toy, and it belongs to the library, not to an app. `UIKit.m` implements the behaviour the toy's screens reach: the view tree (`addSubview:`, `removeFromSuperview`, `viewWithTag:`), target and action on controls (`sendActionsForControlEvents:` calls the registered target), the table's data path (`reloadData` asks the data source for the sections, rows and cells; the row update methods rebuild the cells from the data source, which already holds the new screen, so the final state matches UIKit's), `indexPathForCell:`, the header and footer lookups through the delegate, the view controller's load (`view` runs `viewDidLoad` once), navigation (push, pop, and the child's `navigationController`), and the colour, font and index-path values. Cell reuse is not modelled: `dequeueReusableCellWithIdentifier:` returns nil and the controller builds new cells. Selection is not modelled: `deselectRowAtIndexPath:animated:` does nothing.

Thirty-two selector names (33 declarations) have no implementation. Each raises "unrecognized selector" if called, and the toy's screens do not reach any of them. The list comes from compiling the shim with `-Wincomplete-implementation` enabled; `UIKit.m` turns that warning off, so the build log stays quiet. The shim does not reproduce the iOS 6 SDK: the controller uses a few identifiers that the iOS 6 SDK lacks (`UIRectEdgeNone` and `edgesForExtendedLayout`, behind a `respondsToSelector:` check, and `UITableViewCellSelectionStyleDefault`), so the shim declares them as the controller uses them. The app's own build compiles the real controller against its SDK, which is the check that matters for those names.

The shim is the library's, so the library can be tested without any app: a second app uses the same shim, and a change to the shim is a change to the library's tests.


## 19. What else belongs in the interface generator

The library generates what every app needs for a screen. The candidates below are evaluated for that test, not for what the Telegram app happens to use. Each has a recommendation and a cost estimate (new lines, estimate). Nothing here is built until the owner decides.

- Routing and typed route arguments. The spec already declares navigation targets with typed parameters and a named result method. Recommend: build, right after the templates. The generator emits the call sites and a route table that is checked at build, so a wrong parameter name or type fails there, and the set of edges is available to tools. The navigation stack is runtime, and stays in the kit. Estimate: about 150 lines.
- Form fields with validation. Recommend: build, narrowly: required, a maximum length, and a declared set of allowed characters. No expression language. The save guard already exists (`canSave`), so the validation adds the field-level checks and their messages, which come from the localized string functions. Estimate: about 120 lines. A rule that needs code stays in the delegate.
- Localization key extraction. Recommend: build as a check, not a generator. The library lists every key a spec uses, and the app's strings tool confirms each one exists, so a missing key fails the build. String generation stays app-side, where the strings tool already is. Estimate: about 60 lines.
- Theme and style tokens. Already in the library (`uigen/spec/styles.lua`, 563 lines, and the style language of section 5). Recommend: keep, with no new work. Token values stay the app's, and the only change is the path of the fidelity presets, which moves into the config (17.4).
- List and table data sources. Recommend: build; this is the largest saving the interface generator can give. The spec's list templates with an item type and selection generate the data source, which the sample needed as 72 hand files (section 11, 6,750 lines). Paging, swipe removal and other behaviour that depends on state stay in the delegate, declared as a hook. Estimate: about 300 lines, since the table kit exists.
- Loading, empty and error states. Recommend: build the gaps only. The spec already has `status` with loading and empty entries, and a failed state (section 4). The task is to require all three in every list, so no screen can show an empty list for a failed read. Estimate: about 40 lines.
- Accessibility labels and test identifiers. Recommend: build. Each row, control and screen gets an identifier from its spec id, and an accessibility label from a localized key. The identifiers give UI tests a stable handle that does not change when the text does. iOS 6 has the accessibility API that VoiceOver uses. Estimate: about 40 lines.
- Preview fixtures. Recommend: build first among the candidates. From each screen's DTO types the generator emits a fixture function with deterministic values: text from a pool the app supplies in the config, numbers from a seeded sequence, and lists of a size the spec declares. The spec may declare a value; a field with neither a declared value nor a pool entry is an error, not a default. A screen then renders without a service layer, which gives three things: snapshot tests against the look-verify workflow of AGENTS.md, UI-only demos, and host tests of the screens inside the library itself. Estimate: about 200 lines, plus one fixture declaration per screen.
- Analytics event hooks. Recommend: defer. The spec would name an event per action and the generator would emit one hook call, which is small (about 50 lines). No app here needs it yet, so build it with the second app that does.

Excluded on purpose: service and API calls, persistence, and any screen logic. Those are the delegate's, and the service layer is generated outside the library (17.1).

## Appendix A: three screens, both ways

Keys, labels and option names are placeholders that show the shape; the real keys are read from the controllers in P4. Both forms use the same element names and props: the TSX form is the JSX tree, and the JSON form is the same tree written as `{type, props, children}` nodes. In JSON, a string whose whole value is `{path}` is a binding, so `"{dto.addressText}"` is a binding and `"Plain text"` is text.

### A.1 Business Location (form, save guard, conditional map row, destructive row)

TSX subset:

```tsx
import type { ScreenContract } from "uigen";
import { Screen, Section, Cell, TextInput, Map } from "uigen";
import { styles } from "../../styles/business";

export const contract: ScreenContract = {
  content: {addressText: "text", hasPoint: "bool", latitude: "double", longitude: "double", deleteShown: "bool"},
  load: {bridge: "loadWithCompletion", failed: {toast: {key: "Toast.CouldNotLoadBusinessSettings"}}},
  save: {bridge: "saveAddress", args: ["addressText", "latitude", "longitude", "hasPoint"],
    guard: {blankWhen: {text: "addressText", flag: "hasPoint"}, alert: {key: "BusinessLocationSetup.ErrorAddressEmpty.Text"}},
    success: "pop", failure: {toast: {key: "Toast.CouldNotSaveBusinessLocation"}}},
  derived: {deleteShown: {bridge: "deleteRowShownWithAddressText", args: ["addressText", "hasPoint"]}},
};

export default (
  <Screen title={{key: "Business.Location"}} rightItem={{title: {key: "Common.Save"}, onPress: actions.save, enabled: dto.canSave}}>
    <Section footer={{key: "BusinessLocationSetup.Text"}}>
      <TextInput value={dto.addressText} onChangeText={delegate.setAddressText} maxLength={96} style={styles.field} />
    </Section>
    <Section>
      <Cell title={{key: "BusinessLocationSetup.SetLocationOnMap"}} accessory="switch" value={dto.hasPoint} onValueChange={delegate.setPointOn} />
      <Map when={dto.hasPoint} height={160} latitude={dto.latitude} longitude={dto.longitude}
        onPress={{navigate: {to: "LocationPicker", params: {hasPoint: dto.hasPoint, latitude: dto.latitude, longitude: dto.longitude}, onResult: delegate.pickedLocation}}} />
    </Section>
    <Section when={dto.deleteShown}>
      <Cell title={{key: "BusinessLocationSetup.DeleteLocation"}} destructive onPress={delegate.clearLocation} />
    </Section>
  </Screen>
);
```

JSON with the same tree:

```json
{
  "contract": {
    "content": {"addressText": "text", "hasPoint": "bool", "latitude": "double", "longitude": "double", "deleteShown": "bool"},
    "load": {"bridge": "loadWithCompletion", "failed": {"toast": {"key": "Toast.CouldNotLoadBusinessSettings"}}},
    "save": {"bridge": "saveAddress", "args": ["addressText", "latitude", "longitude", "hasPoint"],
      "guard": {"blankWhen": {"text": "addressText", "flag": "hasPoint"}, "alert": {"key": "BusinessLocationSetup.ErrorAddressEmpty.Text"}},
      "success": "pop", "failure": {"toast": {"key": "Toast.CouldNotSaveBusinessLocation"}}},
    "derived": {"deleteShown": {"bridge": "deleteRowShownWithAddressText", "args": ["addressText", "hasPoint"]}}
  },
  "tree": {"type": "Screen", "props": {"title": {"key": "Business.Location"},
    "rightItem": {"title": {"key": "Common.Save"}, "onPress": "{actions.save}", "enabled": "{dto.canSave}"}}, "children": [
    {"type": "Section", "props": {"footer": {"key": "BusinessLocationSetup.Text"}}, "children": [
      {"type": "TextInput", "props": {"value": "{dto.addressText}", "onChangeText": "{delegate.setAddressText}", "maxLength": 96, "style": "{styles.field}"}}]},
    {"type": "Section", "children": [
      {"type": "Cell", "props": {"title": {"key": "BusinessLocationSetup.SetLocationOnMap"}, "accessory": "switch", "value": "{dto.hasPoint}", "onValueChange": "{delegate.setPointOn}"}},
      {"type": "Map", "props": {"when": "{dto.hasPoint}", "height": 160, "latitude": "{dto.latitude}", "longitude": "{dto.longitude}",
        "onPress": {"navigate": {"to": "LocationPicker", "params": {"hasPoint": "{dto.hasPoint}", "latitude": "{dto.latitude}", "longitude": "{dto.longitude}"}, "onResult": "{delegate.pickedLocation}"}}}}]},
    {"type": "Section", "props": {"when": "{dto.deleteShown}"}, "children": [
      {"type": "Cell", "props": {"title": {"key": "BusinessLocationSetup.DeleteLocation"}, "destructive": true, "onPress": "{delegate.clearLocation}"}}]}
  ]}
}
```

### A.2 Close Friends (list, selection, save, status footer)

TSX subset:

```tsx
import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Pressable, Text, Checkmark } from "uigen";
import { styles } from "../../styles/settings";

export const contract: ScreenContract = {
  content: {contacts: {list: "contact"}, selected: {list: "int64"}, captionText: "text"},
  item: {contact: {id: "int64", name: "text"}},
  load: {bridge: "loadWithCompletion", failed: {footer: {key: "CloseFriends.LoadFailedFooter"}}},
  select: {name: "chosen", multi: true, id: "contact.id", initial: "selected"},
  save: {bridge: "saveFriendIds", args: ["chosen"], success: "pop", failure: {toast: {key: "Toast.CouldNotSaveCloseFriends"}}},
};

export default (
  <Screen title={{key: "Story.Privacy.CategoryCloseFriends"}} rightItem={{title: {key: "Common.Done"}, onPress: actions.save, enabled: dto.canSave}}>
    <Section footer={dto.captionText}>
      <FlatList data={dto.contacts} keyExtractor="id">
        <Pressable style={styles.row} onPress={{select: true}}>
          <Text style={styles.rowTitle}>{item.name}</Text>
          <Checkmark checked={item.selected} />
        </Pressable>
      </FlatList>
    </Section>
  </Screen>
);
```

JSON with the same tree:

```json
{
  "contract": {
    "content": {"contacts": {"list": "contact"}, "selected": {"list": "int64"}, "captionText": "text"},
    "item": {"contact": {"id": "int64", "name": "text"}},
    "load": {"bridge": "loadWithCompletion", "failed": {"footer": {"key": "CloseFriends.LoadFailedFooter"}}},
    "select": {"name": "chosen", "multi": true, "id": "contact.id", "initial": "selected"},
    "save": {"bridge": "saveFriendIds", "args": ["chosen"], "success": "pop", "failure": {"toast": {"key": "Toast.CouldNotSaveCloseFriends"}}}
  },
  "tree": {"type": "Screen", "props": {"title": {"key": "Story.Privacy.CategoryCloseFriends"},
    "rightItem": {"title": {"key": "Common.Done"}, "onPress": "{actions.save}", "enabled": "{dto.canSave}"}}, "children": [
    {"type": "Section", "props": {"footer": "{dto.captionText}"}, "children": [
      {"type": "FlatList", "props": {"data": "{dto.contacts}", "keyExtractor": "id"}, "children": [
        {"type": "Pressable", "props": {"style": "{styles.row}", "onPress": {"select": true}}, "children": [
          {"type": "Text", "props": {"style": "{styles.rowTitle}"}, "children": ["{item.name}"]},
          {"type": "Checkmark", "props": {"checked": "{item.selected}"}}]}]}]}]}
}
```

### A.3 Story Settings (three counts, a choice sheet, a switch row with a setter, a picker with a result)

TSX subset:

```tsx
import type { ScreenContract } from "uigen";
import { Screen, Section, Cell } from "uigen";

export const contract: ScreenContract = {
  content: {reactionSourceTitle: "text", exceptionCountText: "text", closeFriendsText: "text", hiddenCountText: "text", preloadOnMobile: "bool", preloadOnWifi: "bool"},
  load: {bridge: "loadWithCompletion", failed: {alert: {key: "Toast.CouldNotLoadStoryCounts"}}},
  choose: {reactionSource: {title: {key: "Notifications.Reactions.SheetTitleStories"},
    options: [{id: 0, title: {key: "PrivacySettings.LastSeenEverybody"}}, {id: 1, title: {key: "PrivacySettings.LastSeenContacts"}}, {id: 2, title: {key: "PrivacySettings.LastSeenNobody"}}],
    onSelect: "setReactionSource"}},
};

export default (
  <Screen title={{key: "Stories.StorySettings"}}>
    <Section header={{key: "Stories.Settings.Exceptions"}}>
      <Cell title={{key: "Stories.Settings.Reactions"}} value={dto.reactionSourceTitle} accessory="disclosure" onPress={{choose: "reactionSource"}} />
      <Cell title={{key: "Stories.Settings.CloseFriends"}} value={dto.closeFriendsText} accessory="disclosure" onPress={{navigate: {to: "CloseFriendsPicker", onResult: delegate.closeFriendsPicked}}} />
      <Cell title={{key: "Stories.Settings.Hidden"}} value={dto.hiddenCountText} accessory="disclosure" onPress={{navigate: {to: "HiddenStories"}}} />
      <Cell title={{key: "Stories.Settings.Exceptions"}} value={dto.exceptionCountText} accessory="disclosure" onPress={{navigate: {to: "StoryExceptions"}}} />
    </Section>
    <Section header={{key: "Stories.PreloadStories"}} footer={{key: "Stories.PreloadStoriesFooter"}}>
      <Cell title={{key: "Stories.Preload.Cellular"}} accessory="switch" value={dto.preloadOnMobile} onValueChange={delegate.setPreloadOnMobile} />
      <Cell title={{key: "Stories.Preload.Wifi"}} accessory="switch" value={dto.preloadOnWifi} onValueChange={delegate.setPreloadOnWifi} />
    </Section>
  </Screen>
);
```

JSON with the same tree:

```json
{
  "contract": {
    "content": {"reactionSourceTitle": "text", "exceptionCountText": "text", "closeFriendsText": "text", "hiddenCountText": "text", "preloadOnMobile": "bool", "preloadOnWifi": "bool"},
    "load": {"bridge": "loadWithCompletion", "failed": {"alert": {"key": "Toast.CouldNotLoadStoryCounts"}}},
    "choose": {"reactionSource": {"title": {"key": "Notifications.Reactions.SheetTitleStories"},
      "options": [{"id": 0, "title": {"key": "PrivacySettings.LastSeenEverybody"}}, {"id": 1, "title": {"key": "PrivacySettings.LastSeenContacts"}}, {"id": 2, "title": {"key": "PrivacySettings.LastSeenNobody"}}],
      "onSelect": "setReactionSource"}}
  },
  "tree": {"type": "Screen", "props": {"title": {"key": "Stories.StorySettings"}}, "children": [
    {"type": "Section", "props": {"header": {"key": "Stories.Settings.Exceptions"}}, "children": [
      {"type": "Cell", "props": {"title": {"key": "Stories.Settings.Reactions"}, "value": "{dto.reactionSourceTitle}", "accessory": "disclosure", "onPress": {"choose": "reactionSource"}}},
      {"type": "Cell", "props": {"title": {"key": "Stories.Settings.CloseFriends"}, "value": "{dto.closeFriendsText}", "accessory": "disclosure", "onPress": {"navigate": {"to": "CloseFriendsPicker", "onResult": "{delegate.closeFriendsPicked}"}}}},
      {"type": "Cell", "props": {"title": {"key": "Stories.Settings.Hidden"}, "value": "{dto.hiddenCountText}", "accessory": "disclosure", "onPress": {"navigate": {"to": "HiddenStories"}}}},
      {"type": "Cell", "props": {"title": {"key": "Stories.Settings.Exceptions"}, "value": "{dto.exceptionCountText}", "accessory": "disclosure", "onPress": {"navigate": {"to": "StoryExceptions"}}}}]},
    {"type": "Section", "props": {"header": {"key": "Stories.PreloadStories"}, "footer": {"key": "Stories.PreloadStoriesFooter"}}, "children": [
      {"type": "Cell", "props": {"title": {"key": "Stories.Preload.Cellular"}, "accessory": "switch", "value": "{dto.preloadOnMobile}", "onValueChange": "{delegate.setPreloadOnMobile}"}},
      {"type": "Cell", "props": {"title": {"key": "Stories.Preload.Wifi"}, "accessory": "switch", "value": "{dto.preloadOnWifi}", "onValueChange": "{delegate.setPreloadOnWifi}"}}]}
  ]}
}
```

Measured with an awk count of the code blocks above: the three TSX blocks total 77 lines and 14,625 characters; the three JSON blocks total 56 lines and 19,983 characters. The JSON has fewer lines because each node sits on one line, but it is about 37% more characters, since every key and binding is a quoted string. The TSX form is also the one an editor checks against the `.d.ts`; the JSON form is not checked by any editor unless a JSON schema is written for it.

## Appendix B: generated declarations (excerpt)

```ts
declare module "uigen" {
  export interface ViewProps { style?: ViewStyle | ViewStyle[]; when?: boolean; children?: ReactNode }
  export interface PressableProps extends ViewProps { onPress?: PressEvent }
  export type PressEvent = ActionRef | SelectAction | NavigateAction | ChooseAction | AlertAction;
  export function Pressable(props: PressableProps): JSX.Element;
}

export interface ContactItem { id: number; name: string }
export interface CloseFriendsDto { contacts: ContactItem[]; selected: number[]; captionText: string; canSave: boolean }
export interface CloseFriendsBridge { loadWithCompletion(): LoadResult<CloseFriendsDto>; saveFriendIds(ids: number[]): SaveResult }

declare const dto: CloseFriendsDto;
declare const delegate: CloseFriendsBridge;
declare const actions: { save: ActionRef };
declare const item: ContactItem & { selected: boolean };
```

The excerpt illustrates what the generator would emit for the Close Friends contract (it is not generated yet); the same catalog and contract feed the Lua checker.
