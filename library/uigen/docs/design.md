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
  docs/         this document, and parity.md (what the grammar expresses)
```

## 3. Inputs

### 3.1 Spec files

A screen is one `.tsx` file: a static subset of TSX with one `export const contract` object and one `export default`
element tree. The subset is what the checker accepts: literal attributes, bindings rooted at `dto`, `item`,
`delegate`, `actions`, `styles` and `tokens`, and no code (no calls, arrows, spreads or operators). Anything else fails
with a file, line, column and the construct's name. TypeScript reads the same files through the emitted `.d.ts`.

The element names are catalog kinds: `Screen`, `Section`, `FlatList`, `Cell`, `TextInput`, `Segmented`, `SearchBar`,
`Chips`, `Bar`, `PhotoViewer` and `Component`. An element the app registers (`ProfileHeader`, for one) is
a plugin, described in section 3.6. `parity.md` lists the features each element takes.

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

The contract declares what the bridge provides and what the generator owns:

- `content`: the typed DTO the bridge fills (`text`, `bool`, `int`, `int64`, `double`, `object`, `texts`, or a list of an
  `item`).
- `load`, `save`, `select`, `derived`, `observe` and `navigate`: the bridge methods the screen calls, and the state the
  generator owns around them (loading, failure, the save guard, selection, navigation results).
- The generated state `isEditing` (bool) is read as `dto.isEditing` in a bool position: the table is rebuilt when its
  edit mode changes, so `<Cell hiddenWhen={dto.isEditing} ...>` hides the row while the table is editing and shows it
  again when editing ends. `hiddenWhen` is the inverse of `when` and is accepted by a Cell only.
- The table's background and separator colours come from the environment by role (`UGTableColourRole`) and table style,
  read once when the table is built. The spec does not know the theme.
- `list` and `lists`: rows that are the elements of a model list the bridge loads. The contract maps each item field to
  a model key or a converter.

### 3.3 Styles

A style file is TypeScript with two exports: `tokens` (theme values) and `styles`, a `StyleSheet.create` object. Property
names are RN names. The language adds named extensions: states (`pressed`, `disabled`, `selected`, `highlighted`), scale
variants (`"@2x"`), slot styles for plugin slots, path values for `path` props, and stretch forms (`capLeft`,
`capInsets`). The generator resolves tokens, states, the cascade and the scale variants for every combination the specs
use, and writes `UGStyles.h` and `UGStyles.m` with static records. The runtime never parses text.

### 3.4 Config and manifest

The config file is JSON with the option names in `schema/options.json`; `README.md` has the table. An app may name all
its screens in a manifest, `uigen.app.json`, which lists each spec by id; the manifest check reports missing, unlisted
and unresolved screens together. The navigation graph is not stored: it is read from the `navigate` entries of the
specs.

### 3.5 Strings

A localized key in a spec (`{key: "Section.Title"}`) becomes a call to `<P>Str_Section_Title()`, a function the app
provides. The library never reads a localization file, so the app chooses the language and the table.

### 3.6 Plugins

An element the catalog does not draw is registered by the app. The registry file, named by the `plugins` option
(`{"plugins": [...]}`), holds one entry per element: `kind`, `class`, `factory`, `args`, `props` and `children`. A prop
`onX` typed `event:<payload>` takes any payload the checker's `PAYLOADS` lists (`none`, `string`, `bool`, `number`,
`point`, `move`, `link`, `image`, `interval` as `NSTimeInterval`, `url` as `NSURL *`). The bridge method and the block
the element's event property receives take the same arguments, both from the generator's `PAYLOAD_PARTS` table. A row element (`placement: row`) lists its events in `rowEvents` instead: each is passed to the factory as a trailing label after the args, and the block it receives calls the bridge method `<event>:(id<Item>)item value:(...)` with the row's item, so the event needs no prop in the spec. The
class conforms to `UGTableSlotData` and is built by its factory, and the element is drawn by the same component row
that `Component` uses. `args` name the props passed to the factory, one for each label of the selector. The generator
checks the entries against the catalog, merges them into the catalog for the checker and the manifest check, and emits
the row. Props that are not declared by a registration stay out of the library: the library names no app prop.

A registration places its element with `placement`: `row` (a row of a section), `tableHeader` (the screen's table header,
one at most) or `child` (an element inside its parent, which the parent names with `childKind`). A parent with
`childKind` takes the children written in its spec: each one is built by the child's registration and stored in the
array named by the child's `into`. `keyed` maps a prop written as `{key: {key: "..."}}` to two arrays on the object: the
localized titles (`titles`) and the enum values (`types`), one per option, where each option name is a `values` key
that the registration maps to an enum value of the app. A `keyed` prop takes no other form, and an option not listed is
refused. Both are general: the library does not name the element that uses them.

An entry with `extends` adds props to a catalog kind. With `"role": "rowImage"` on a `Cell`, the entry names the prop
that selects it (`when`) and a factory that builds a row image source from it. The runtime draws the cell as a subtitle
row with that source: the source supplies the image for the row's title, its height and its corner radius, and posts
`UGTableRowImageSourceDidChangeNotification` when the image changes, so the screen reloads the rows that hold it.

## 4. Outputs

For each screen the generator writes, into the configured `output` directory:

- `<P><Name>Content`: the DTO.
- `<P><Name>Bridge`: the protocol the bridge implements. Its members are the contract's bridge methods and every
  `delegate.` reference in the tree; every member is required.
- `<P><Name>Controller`: the UIKit controller on the table kit. It owns states, selection, navigation and alerts, and
  calls only the protocol.
- `<P><Name>ListBridge`, when the contract has a list.
- The table build function and the layout.

`<P>` is the config's `prefix`. A missing bridge method is a check-time error: the generator reads the bridge's
`@implementation` and fails on a selector it does not find. The runtime is copied to the output with its `UG` prefix
rewritten to `<P>`; the copy is not a generated screen.

## 5. Checks

Every check is an error, reported with its file and position:

- Spec syntax and subset (section 3.1), catalog kinds, prop types, events and their payloads.
- Contract consistency: every `delegate.`, `actions.` and `dto.` reference is declared; list fields map to converters.
- Styles: unknown tokens, cycles, unknown properties, colour and number forms.
- Manifest: listed files exist and parse; each spec file under `screens/` is listed; targets resolve to a screen or a
  declared legacy class; no two screens generate the same class.
- Plugins: each registered entry matches the catalog and names a factory whose labels are its args.
- Names: the library-neutral check (section 6).

The editor files (`editor/`) are emitted from the same schemas. `emit.lua --check` fails when a committed file is not
what the schema emits, and `emit.lua --validate` checks an app's `uigen.app.json` or `uigen.json`.

## 6. Independence from the app

- Source, tests, docs and examples carry no app identifier. The examples are the toy (`examples/toy`, prefix `TY`) and
  the scaffold's sample (prefix `AC`). Their names are neutral and they stand for no product.
- Paths: the library finds its own files from its location (`os.scriptdir`). It never reads a file outside `library/`
  and never names one, so a copy of `library/` alone runs its own tests (`tests/run.lua`).
- The library-neutral check of the repository fails for an app name in the library. The mechanism is
  `lint/neutral_names.lua`: it reads the app's global names from the app's sources and refuses a library identifier that
  renames one of them. The same check refuses the forbidden words and the path references in every text file under
  `library/`.
- The app uses the library through one documented entry point (`README.md`, "Using it from an app"). Moving the library
  out of the repository changes that one path.

## 7. Decisions

1. Specs are a subset of TSX, not YAML or JSON: the subset gives editor support and the TypeScript types, and one reader
   reads specs, styles and config.
2. Styles are `StyleSheet.create` objects with the named extensions above.
3. Layout is a flexbox engine behind a layout interface. Unsupported properties are declared errors, not silent behaviour.
4. The prefix is `UG` in the source and is rewritten at copy time. No macro aliases: they double the symbol table and
   make crash logs unreadable.
5. A bridge holds no UIKit and no navigation. A bridge that is also its controller's delegate is its own bridge: the
   controller keeps a weak reference, so no cycle forms.
6. Specialised components (the bar slot, the avatar picker, the profile header, the photo viewer, the rich footer) are
   elements with their own checks, not generic component slots, so the generator writes their data and cells.
