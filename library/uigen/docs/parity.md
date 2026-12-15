# Parity: what the uigen TSX grammar expresses

Status: this file records what the grammar expresses now; it is not a plan.

The grammar is `library/uigen/schema/catalog.json`, the emitter is `library/uigen/generator/screen.lua`, and the runtime
(`library/uigen/runtime/UG*`) implements the same features. For a new feature, change the grammar, the emitter and the
runtime together, as the design in the app's docs describes.

## What a spec can say

Screen:

- `title` as a localized key or as a text binding; `style` grouped or plain; the fidelity preset, named in
  the config's `fidelityModule`.
- Right and left bar items with a title, an action, `enabled`, `bold`, `busy` and `visible`; several items on one side.
- A navigation search bar (`SearchBar`), a segmented control (`Segmented`), and `revealsChecked`.

Section:

- `dynamic`: a `FlatList` over a getter, with one template row whose bindings are the item's fields.
- A header and a footer as localized keys, or as bindings; a footer with text arguments (`{key, args}`).
- `untitledHeader` and `untitledFooter`; status footers (`loadingWhen`, `failedWhen`); `when` for visibility.
- Load more (`hasMore`, `onLoadMore`); swipe removal (`removeTitle`, `onRemove`).

Row:

- The plain action, value, disclosure, switch, destructive and checkmark rows; an avatar row with or without a
  disclosure; a plain row with a subtitle; `busy` and `enabled` on those rows.
- An action with a `request` (its `call`, and the `onSuccess` and `onFailure` policies `reload`, `pop` and `alert`), an
  `alert`, a `confirm` or a `prompt`. A switch takes a request or an alert, not a confirm or a prompt.
- A text field (`TextInput`): value, placeholder, `maxLength`, `returns`, `fill`, `secure`, `numeric`, `email`, `exact`,
  `disabled`, `focus`, `onSubmit`, `onBlur` and `capitalization` (none, words, sentences or all, overriding the keyboard's default) and `textStyle` (the same font names as `titleStyle`, the 17-point system font by default). `bold15` is added to the title and detail styles as well.
- A multi-line text field (`TextInput multiline`, or `multiline={dto.<flag>}`): a `UITextView` row of a fixed height,
  with the placeholder shown while it is empty. It takes the value, the placeholder, `disabled` and `onChangeText`; it
  refuses the other text-field options (title, prefill, fill, prefix, the keyboard and secure flags, `maxLength`,
  `exact`, `returns`, focus, submit, debounce, and the removal and marking props), so none is ignored.

Not expressed. `catalog.json` has no kind for these:

- A section list built at run time, a section index, a table header, pull to refresh, a bottom button, an empty state,
  reordering, a rich footer, a positive footer.
- Header slots, a plugin row for a custom component (the catalog's `Component` kind is the only plugin slot), choice rows.
- A row that opens a screen, the link tone, the copy action, title and detail style options on a row.
- A text field's prefix, input sanitizing and debounce: no prop yet.

Values that come from the controller's data (a title, a footer, a row's visibility or detail) are bindings to the
content class, not spec features. The spec names the getter; the controller supplies the value.

## Generated per screen

For each spec, `library/uigen/generator/screen.lua` writes into the `output` directory of the config. With the prefix `AC`
and a screen `notes/editor.tsx`:

- `ACEditorContent.{h,m}`: the content the controller fills in.
- `ACEditorBridge.h`: the protocol the hand-written controller implements.
- `ACEditorController.{h,m}`: the generated controller that owns the table.
- `ACEditorListBridge.{h,m}`, when the contract has a list.

The hand-written part is the app's controller, a subclass of the generated one. It conforms to the bridge and holds
the logic; the generated files are never edited by hand.

## Fidelity presets

The spec names a preset (`settings_grouped`, `plain_rows`, `media_list`, and the others the app's fidelity module returns).
The generator reads the same names from that module, so a preset is renamed in one place only.
