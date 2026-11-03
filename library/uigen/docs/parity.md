# Parity: legacy Lua specs against uigen TSX

Scope: the 128 legacy specs in `screens/<area>/<name>.lua` (3,413 lines), read by `tools/screens/describe.lua` (1,635 lines) and emitted by `tools/screens/emit.lua` (651 lines). The target is the uigen TSX subset (`library/uigen/schema/catalog.json`, `library/uigen/schema/contract.json`, `library/uigen/spec/reader.lua`, `library/uigen/spec/checker.lua`) and its emitter (`library/uigen/generator/screen.lua`).

## How the counts were measured

`xmake lua tools/screens/inventory.lua` walks every legacy description table and counts, for each structural path, how many specs contain it. `xmake lua tools/screens/inventory.lua <spec> ...` restricts the walk to the named specs. A path such as `screen.sections[].rows[].kind=action` counts the specs that have a row of kind `action`. Counts are specs out of 128 (or out of 13 for the wave-1 column), not occurrences. The tables below group those paths by feature; each row names the paths it sums.

## Where uigen stands today

The grammar is `catalog.json` (kinds Screen, Section, SearchBar, Segmented, Cell, FlatList, TextInput, Switch, Pressable, Map, Checkmark, Image, Text, ActivityIndicator, StatusBar, View, ScrollView). The emitter builds switch, destructive, disclosure, avatar (userId or chatId, with or without a disclosure), checkmark, plain action and plain value rows, with busy and enabled, and the row styles; bar items with bold, busy, visible, enabled and text bindings; status flags; a SearchBar; a Segmented control; untitled heights; load more; and row removal. That is P1 to P9, landed in `7be2b08d`. The runtime (`library/uigen/runtime/UG*`) already implements every feature below, including search, segmented control, load more, row removal, header slots and bottom buttons; the gap is the grammar and the emitter, not the kit.

Status values: **yes** (uigen expresses it), **partial** (some forms), **no** (refused by the checker or the emitter today), **binding** (not a spec feature: the converter maps the legacy getter to a field of the screen's content, so the grammar needs no change).

## Screen level

| Feature | Specs | Wave-1 (of 13) | uigen | Plan |
|---|---:|---:|---|---|
| `title = {key}` | 81 | 7 | yes | in place |
| `title = {source}` | 47 | 6 | binding (`title={dto.x}`) | converter |
| `style = "grouped"` / `"plain"` | 90 / 36 | 12 / 1 | yes | in place |
| `style = {source}` | 2 | 0 | no | refuse |
| `fidelity` (named preset) | 128 | 13 | yes (presets from `tokens/fidelity.lua`) | in place |
| `right`: `title = {key}` | 28 | 4 | yes | in place |
| `right`: `title = {source}` | 9 | 2 | yes (a text binding) | done (P2) |
| `right`: `action` | 37 | 6 | yes (`delegate.<name>`, `actions.save`) | in place |
| `right`: `enabled` | 17 | 4 | yes (path) | in place |
| `right`: `bold = false` | 16 | 3 | yes | done (P2) |
| `right`: `busy` | 2 | 1 | yes | done (P2) |
| `right`: `visible` | 6 | 0 | yes (`hidden`) | done (P2) |
| `right_items` (several right items) | 6 | 0 | no | P2b, open |
| `left`: `action`, `title = {key}` | 10, 9 | 1, 0 | yes | in place |
| `left`: `title = {source}`, `enabled`, `visible` | 1, 1, 2 | 1, 1, 1 | yes | done (P2) |
| `left_items` | 1 | 0 | no | P2b |
| `search` (navigation bar search) | 14 | 1 | yes (`SearchBar`) | done (P4) |
| `segmented` (bar or top control) | 7 | 1 | yes (`Segmented`) | done (P5) |
| `section_list` (sections from the data source) | 12 | 0 | no (the tree is static) | refuse |
| `data_source` (legacy data source class) | 10 | 1 | binding (the bridge replaces it) | converter |
| `section_index` | 3 | 0 | no | refuse for now |
| `table_header` | 1 | 0 | no | refuse for now |
| `refresh`, `bottom_button`, `empty_state` | 4, 3, 1 | 0 | no | later |
| `editable`, `done`, `copied`, `typed` | 4, 1, 1, 1 | 0 | no | refuse (edit mode, close, copy text, TDLib type) |
| `reveal_checked` | 0 | 0 | yes (`revealsChecked`) | in place |

## Section level

| Feature | Specs | Wave-1 | uigen | Plan |
|---|---:|---:|---|---|
| `dynamic = <getter>` (rows from the data source) | 105 | 13 | yes for the Cell forms (`FlatList`, one template row) | done (P6); the converter needs the row template |
| `header = {key}` | 39 | 6 | yes | in place |
| `header = {source}` | 19 | 3 | binding | converter |
| `footer = {key}` | 45 | 3 | yes | in place |
| `footer = {source}` | 44 | 5 | binding | converter |
| `footer` with `args` | 3 | 0 | no | later |
| `footer_positive` | 1 | 0 | no | later |
| `rich_footer` | 1 | 0 | no | refuse for now |
| `untitled_header`, `untitled_footer` | 10, 2 | 3, 0 | yes (`untitledHeader`, `untitledFooter`) | done (P7) |
| `status` (loading, failed, empty footers) | 37 | 6 | yes (footers, plus `loadingWhen` and `failedWhen`) | done (P3) |
| `visible = <getter>` | 35 | 3 | yes (`when={dto.flag}`) | binding |
| `more = {available, action}` (load more) | 17 | 2 | yes (`hasMore`, `onLoadMore`) | done (P8) |
| `remove = {setter, title}` (swipe to remove) | 6 | 1 | yes (`removeTitle`, `onRemove`) | done (P9) |
| `reorder` | 5 | 0 | no | refuse for now |
| `header_slot` (call summary, disk usage, story preview) | 3 | 2 | no | P10 |

## Row level

| Feature | Specs | Wave-1 | uigen | Plan |
|---|---:|---:|---|---|
| `kind = "destructive"` | 18 | 3 | yes | in place |
| `kind = "action"` (plain tappable row) | 15 | 4 | yes | done (P1) |
| `kind = "disclosure"` | 12 | 2 | yes | in place |
| `kind = "switch"` | 9 | 0 | yes | in place |
| `kind = "value"` (title and value, no accessory) | 6 | 2 | yes | done (P1) |
| `kind = "text"` (editable text field) | 6 | 0 | partial (value, placeholder, limit, returns, fill, changed) | P11 |
| `kind = "choice"` | 2 | 0 | no | P12 |
| `kind = "avatar"` | 1 | 1 | yes (with or without a disclosure) | done (P1) |
| `kind = "subtitle"` | 1 | 0 | yes (a plain or disclosure Cell with a subtitle) | done (P1); not in the wave-1 set |
| `kind = "component"` (plugin slot) | 1 | 0 | no (only `Map`) | P10 |
| row `visible = <getter>` | 13 | 2 | yes (`when`) | binding |
| row `title = {source}` | 3 | 1 | binding | converter |
| row `value = <getter>` | 17 | 3 | yes (detail) | binding |
| row `busy`, `enabled` on a value or action row | 1, 2 | 1, 2 | yes | done (P1) |
| row `disclosure = true` on an avatar row | 1 | 1 | yes (`disclosed`) | done (P1) |
| row `action` with `request`, `confirm`, `prompt`, `alert` | 1 each (`alert` 5) | 1 each | no | P13 |
| row `action.screen` | 1 | 0 | no | refuse |
| row `tone` (link tone) | 2 | 0 | no | refuse for now |
| row `disabled`, `copy`, `title_style`, `detail_style` | 2, 1, 2, 1 | 0 | no | later |

## Text fields (kind = text)

`keyboard`, `numeric`, `email`, `secure`, `submit`, `focus`, `prefix`, `sanitize`, `debounce`, `exact` each occur in 1 to 3 specs, none in the wave-1 set. They are P11, after the wave-1 set.

## Fidelity presets used

`settings_grouped` 88, `plain_rows` 12, `media_list` 8, `settings_leading` 9, `settings_grouped_lines` 7, and one spec each for `device_info`, `passcode_lock`, `settings_grouped_tall`, `settings_leading_lines`. uigen reads the same presets from `tokens/fidelity.lua`, so the names need no change.

## Wave-1 set (13 specs)

bot_search, business_connected_bot, business_message, business_opening_hours, chat_links, file_details, storage, storage_chat, storage_downloads, call_detail, calls, group_call, colour. All 13 have a dynamic section. The rest of their features, measured: a search field (bot_search, P4), a segmented control and a left bar item (calls, P5 and P2), load more (calls, storage_downloads, P8), swipe removal (chat_links, P9), header slots (group_call, storage, P10), flagged status (5 specs, P3), untitled header heights (storage, storage_chat, storage_downloads, P7), value, busy and enabled rows (storage, storage_chat, file_details, P1), avatar with a disclosure (call_detail, P1), and request, confirm and alert actions (storage_chat, P13).

## Parity plan, in order

Status: P1 to P9 are in `7be2b08d`. That is one commit, not one per capability, because the checker, catalog, generator and tests were edited together before the commit rule was applied. P2b, P10 to P13 are open, and P1 still refuses a subtitle on a plain row.

Each step is a commit that keeps the golden output of the committed screens byte for byte, adds its own selftest, and updates the grammar (`catalog.json`, `contract.json` where it changes), the TSX parser and checker where they need it, the emitter, `editor/uigen.d.ts` and the JSON Schemas.

- P1 rows: a plain `action` row (a Cell with `onPress` and no accessory), a plain `value` row (a Cell with `value` and no accessory), `busy` and `enabled` on those rows, an `avatar` Cell with `accessory="disclosure"`, and `subtitle` on a plain row.
- P2 bar items: `bold={false}`, `busy`, `visible` and `enabled` on the right and left items, and a text binding for `title`.
- P2b several bar items on either side, if a wave-1 spec needs them (none does).
- P3 status flags: `loading` and `failed` as content bools, next to the footers.
- P4 search: `search={{placeholder, onChangeText}}` on the Screen.
- P5 segmented control: `segmented={{items, selected, onSelect, placement, style, touch}}` on the Screen.
- P6 dynamic template: a `FlatList` template is any P1 row, its bindings are the item's fields.
- P7 untitled heights: `untitledHeader` and `untitledFooter` on a Section.
- P8 load more: `more={{available, onLoadMore}}` on a Section.
- P9 swipe removal: `remove={{title, onRemove}}` on a Section, with the bridge's index payload.
- P10 header slots and the component row: after P1 to P9, if a wave-1 spec still needs them.
- P11 text field extras, P12 choice rows, P13 request actions (confirm, prompt, alert): after the wave-1 set, unless a wave-1 spec needs them.

With P1 to P9 in place, the wave-1 set still needs P10 (header slots: group_call and storage) and P13 (the confirm and alert request action with its success and failure handlers: storage_chat). The plain-row subtitle is not in the wave-1 set; the one spec that uses it is `settings/proxy`. The converter (`tools/screens/convert.lua`) refuses every feature that has no step yet, naming the spec, the row or section and the feature.
