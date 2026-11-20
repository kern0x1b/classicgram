# Parity: legacy Lua specs against uigen TSX

Scope: the 120 legacy specs still in `screens/<area>/<name>.lua` (3,165 lines), read by `tools/screens/describe.lua` (1,635 lines) and emitted by `tools/screens/emit.lua` (651 lines). Eight of the 128 specs are uigen TSX now (`business/chat_links`, `business/bot_search`, `storage/storage_downloads`, `settings/text_size`, `stories/story_settings`, `profile/direct_messages_settings`, `settings/bot_verification`, `settings/security_step`) and are no longer measured. The target is the uigen TSX subset (`library/uigen/schema/catalog.json`, `library/uigen/schema/contract.json`, `library/uigen/spec/reader.lua`, `library/uigen/spec/checker.lua`) and its emitter (`library/uigen/generator/screen.lua`).

## How the counts were measured

`xmake lua tools/screens/inventory.lua` walks every legacy description table and counts, for each structural path, how many specs contain it. `xmake lua tools/screens/inventory.lua <spec> ...` restricts the walk to the named specs. A path such as `screen.sections[].rows[].kind=action` counts the specs that have a row of kind `action`. Counts are specs out of 120 (or out of 10 for the wave-1 column, the wave-1 specs still in Lua), not occurrences. The tables below group those paths by feature; each row names the paths it sums.

## Where uigen stands today

The grammar is `catalog.json` (kinds Screen, Section, SearchBar, Segmented, Cell, FlatList, TextInput, Switch, Pressable, Map, Checkmark, Image, Text, ActivityIndicator, StatusBar, View, ScrollView). The emitter builds switch, destructive, disclosure, avatar (userId or chatId, with or without a disclosure), checkmark, plain action and plain value rows, with busy and enabled, and the row styles; bar items with bold, busy, visible, enabled and text bindings; status flags; a SearchBar; a Segmented control; untitled heights; load more; and row removal. That is P1 to P9, landed in `7be2b08d`. P14 adds text arguments to a localized text, `{key, args}`, in every text prop and status footer. The runtime (`library/uigen/runtime/UG*`) already implements every feature below, including search, segmented control, load more, row removal, header slots and bottom buttons; the gap is the grammar and the emitter, not the kit.

Status values: **yes** (uigen expresses it), **partial** (some forms), **no** (refused by the checker or the emitter today), **binding** (not a spec feature: the converter maps the legacy getter to a field of the screen's content, so the grammar needs no change).

## Screen level

| Feature | Specs | Wave-1 (of 10) | uigen | Plan |
|---|---:|---:|---|---|
| `title = {key}` | 76 | 5 | yes | in place |
| `title = {source}` | 44 | 5 | binding (`title={dto.x}`) | converter |
| `style = "grouped"` / `"plain"` | 83 / 35 | 10 / 0 | yes | in place |
| `style = {source}` | 2 | 0 | no | refuse |
| `fidelity` (named preset) | 120 | 10 | yes (presets from `tokens/fidelity.lua`) | in place |
| `right`: `title = {key}` | 27 | 3 | yes | in place |
| `right`: `title = {source}` | 7 | 1 | yes (a text binding) | done (P2) |
| `right`: `action` | 34 | 4 | yes (`delegate.<name>`, `actions.save`) | in place |
| `right`: `enabled` | 16 | 3 | yes (path) | in place |
| `right`: `bold = false` | 14 | 1 | yes | done (P2) |
| `right`: `busy` | 1 | 1 | yes | done (P2) |
| `right`: `visible` | 6 | 0 | yes (`hidden`) | done (P2) |
| `right_items` (several right items) | 6 | 0 | yes (`rightItems`, two or more) | done (P2b) |
| `left`: `action`, `title = {key}` | 9, 8 | 1, 0 | yes | in place |
| `left`: `title = {source}`, `enabled`, `visible` | 1, 1, 1 | 1, 1, 1 | yes | done (P2) |
| `left_items` | 1 | 0 | yes (`leftItem`; two or more as `leftItems`) | done (P2b) |
| `search` (navigation bar search) | 13 | 0 | yes (`SearchBar`) | done (P4) |
| `segmented` (bar or top control) | 7 | 1 | yes (`Segmented`) | done (P5) |
| `section_list` (sections from the data source) | 12 | 0 | no (the tree is static) | refuse |
| `data_source` (legacy data source class) | 9 | 1 | binding (the bridge replaces it) | converter |
| `section_index` | 3 | 0 | no | refuse for now |
| `table_header` | 1 | 0 | no | refuse for now |
| `refresh`, `bottom_button`, `empty_state` | 4, 3, 1 | 0, 0, 0 | no | later |
| `editable`, `done`, `copied`, `typed` | 4, 1, 1, 1 | 0, 0, 0, 0 | no | refuse (edit mode, close, copy text, TDLib type) |
| `reveal_checked` | 0 | 0 | yes (`revealsChecked`) | in place |

## Section level

| Feature | Specs | Wave-1 | uigen | Plan |
|---|---:|---:|---|---|
| `dynamic = <getter>` (rows from the data source) | 101 | 10 | yes for the Cell forms (`FlatList`, one template row) | done (P6); the converter needs the row template |
| `header = {key}` | 38 | 6 | yes | in place |
| `header = {source}` | 17 | 2 | binding | converter |
| `footer = {key}` | 42 | 3 | yes | in place |
| `footer = {source}` | 41 | 4 | binding | converter |
| `footer` with `args` | 3 | 0 | yes for text arguments, `{key, args}` (P14); date and count arguments no | text done (P14); date and count later |
| `footer_positive` | 1 | 0 | no | later |
| `rich_footer` | 1 | 0 | no | refuse for now |
| `untitled_header`, `untitled_footer` | 8, 1 | 2, 0 | yes (`untitledHeader`, `untitledFooter`) | done (P7) |
| `status` (loading, failed, empty footers) | 34 | 3 | yes (footers, plus `loadingWhen` and `failedWhen`) | done (P3) |
| `visible = <getter>` | 31 | 2 | yes (`when={dto.flag}`) | binding |
| `more = {available, action}` (load more) | 16 | 1 | yes (`hasMore`, `onLoadMore`) | done (P8) |
| `remove = {setter, title}` (swipe to remove) | 5 | 0 | yes (`removeTitle`, `onRemove`) | done (P9) |
| `reorder` | 5 | 0 | no | refuse for now |
| `header_slot` (call summary, disk usage, story preview) | 3 | 2 | no | P10 |

## Row level

| Feature | Specs | Wave-1 | uigen | Plan |
|---|---:|---:|---|---|
| `kind = "destructive"` | 17 | 3 | yes | in place |
| `kind = "action"` (plain tappable row) | 12 | 3 | yes | done (P1) |
| `kind = "disclosure"` | 9 | 2 | yes | in place |
| `kind = "switch"` | 8 | 0 | yes | in place |
| `kind = "value"` (title and value, no accessory) | 5 | 2 | yes | done (P1) |
| `kind = "text"` (editable text field) | 5 | 0 | partial (value, placeholder, limit, returns, fill, changed, secure, numeric, email, exact, disabled, focus, submit) | P11 (in part) |
| `kind = "choice"` | 2 | 0 | no | P12 |
| `kind = "avatar"` | 1 | 1 | yes (with or without a disclosure) | done (P1) |
| `kind = "subtitle"` | 1 | 0 | yes (a plain or disclosure Cell with a subtitle) | done (P1); not in the wave-1 set |
| `kind = "component"` (plugin slot) | 1 | 0 | no (only `Map`) | P10 |
| row `visible = <getter>` | 12 | 2 | yes (`when`) | binding |
| row `title = {source}` | 2 | 1 | binding | converter |
| row `value = <getter>` | 13 | 3 | yes (detail) | binding |
| row `busy`, `enabled` on a value or action row | 1, 2 | 1, 2 | yes | done (P1) |
| row `disclosure = true` on an avatar row | 1 | 1 | yes (`disclosed`) | done (P1) |
| row `action` with `request`, `confirm`, `prompt`, `alert` | request 4, confirm 3, prompt 0, alert 4 | request 1, confirm 1, prompt 0, alert 1 | yes (`request` with its policies, `alert`, `confirm`, `prompt`) | done (P13) |
| row `action.screen` | 1 | 0 | no | refuse |
| row `tone` (link tone) | 1, 1 | 0, 0 | no | refuse for now |
| row `disabled`, `copy`, `title_style`, `detail_style` | 1, 1, 2, 1 | 0, 0, 0, 0 | no | later |

## Text fields (kind = text)

After P11 (the first step, `16ffdad6`, and the converter step `9c1b2ba4`), a text field takes `secure`, `numeric`, `email`, `exact`, `disabled`, `focus` and `onSubmit`, and the converter maps them; `settings/security_step` is the first spec to use them. Measured now (specs still in Lua): `exact` 2, `focus` 2, `disabled` 1 (all with other blockers), and still refused by the converter: `limit` 2, `returns` 2, `prefix` 1, `sanitize` 1 (username), `debounce` 1. `limit` and `returns` already have uigen props (`maxLength`, `returns`), so their open step is the converter rule only; `prefix`, `sanitize` and `debounce` have no uigen prop yet.

## Fidelity presets used

`settings_grouped` 82, `plain_rows` 12, `media_list` 8, `settings_leading` 8, `settings_grouped_lines` 7, and one spec each for `device_info`, `passcode_lock`, `settings_grouped_tall`. uigen reads the same presets from `tokens/fidelity.lua`, so the names need no change.

## Wave-1 set (13 specs; `bot_search`, `chat_links` and `storage_downloads` are TSX now, ten are still Lua)

bot_search, business_connected_bot, business_message, business_opening_hours, chat_links, file_details, storage, storage_chat, storage_downloads, call_detail, calls, group_call, colour. All 13 have a dynamic section. The rest of their features, measured: a search field (bot_search, P4), a segmented control and a left bar item (calls, P5 and P2), load more (calls, storage_downloads, P8), swipe removal (chat_links, P9), header slots (group_call, storage, P10), flagged status (5 specs, P3), untitled header heights (storage, storage_chat, storage_downloads, P7), value, busy and enabled rows (storage, storage_chat, file_details, P1), avatar with a disclosure (call_detail, P1), and request, confirm and alert actions (storage_chat; P13 supports them, and the spec still needs an authored row template for its type rows).

## Parity plan, in order

Status: P1 to P9 are in `7be2b08d`, and the plain-row subtitle is in `86a0832f`. That is one commit, not one per capability, because the checker, catalog, generator and tests were edited together before the commit rule was applied. P2b (several bar items, `rightItems` and `leftItems`) is done in this round. P13 (request actions) is done in the commit that moves `stories/story_settings` and `profile/direct_messages_settings` to TSX. P14 (text arguments) is done in the commit that moves `settings/bot_verification`. P11 is in part: the text field flags the security step needs are in `16ffdad6` (grammar) and `9c1b2ba4` (converter), and the commit that moves `settings/security_step` to TSX removes its Lua. P10 and P12 are open.

Each step is a commit that keeps the golden output of the committed screens byte for byte, adds its own selftest, and updates the grammar (`catalog.json`, `contract.json` where it changes), the TSX parser and checker where they need it, the emitter, `editor/uigen.d.ts` and the JSON Schemas.

- P1 rows: a plain `action` row (a Cell with `onPress` and no accessory), a plain `value` row (a Cell with `value` and no accessory), `busy` and `enabled` on those rows, an `avatar` Cell with `accessory="disclosure"`, and `subtitle` on a plain row.
- P2 bar items: `bold={false}`, `busy`, `visible` and `enabled` on the right and left items, and a text binding for `title`.
- P2b several bar items on either side, `rightItems` and `leftItems` (two or more bar item literals each). No wave-1 spec needs them. Three specs have several right items and are still refused for other reasons, so this step converts none on its own.
- P3 status flags: `loading` and `failed` as content bools, next to the footers.
- P4 search: `search={{placeholder, onChangeText}}` on the Screen.
- P5 segmented control: `segmented={{items, selected, onSelect, placement, style, touch}}` on the Screen.
- P6 dynamic template: a `FlatList` template is any P1 row, its bindings are the item's fields.
- P7 untitled heights: `untitledHeader` and `untitledFooter` on a Section.
- P8 load more: `more={{available, onLoadMore}}` on a Section.
- P9 swipe removal: `remove={{title, onRemove}}` on a Section, with the bridge's index payload.
- P10 header slots and the component row: after P1 to P9, if a wave-1 spec still needs them.
- P11 text field extras, P12 choice rows: after the wave-1 set, unless a wave-1 spec needs them. P11 done: `secure`, `numeric`, `email`, `exact`, `disabled`, `focus` and `onSubmit` on a `TextInput` (`16ffdad6`), converted by the converter (`9c1b2ba4`). Open: the converter rules for `limit` (maxLength) and `returns`, and the uigen props for `prefix`, `sanitize` and `debounce`.
- P13 request actions (done): `request` on an event with its `call`, the `onSuccess` and `onFailure` policies (`reload`, `pop`, `alert`), an `alert` text, `confirm` (title, message, button) and `prompt` (message, button, a text or number keyboard, an initial value). A switch takes a request with policies or an alert; it cannot take a confirm or a prompt.
- P14 localized text arguments (done): `args` on a localized text in any text prop or status footer, written `{key: "...", args: [{format: "text", source: dto.<field>}]}`. The emitter calls the accessor with the content field, `UGStr_<key>(content.<field>, ...)`, which the strings tool generates with one `NSString *` per `%@`. The checker refuses other formats (date, count and relative), a source that is not a text field, and a list that is not `args`. The Swift target refuses the form by name. It converts `settings/bot_verification`.

With P1 to P9 in place, the wave-1 set still needs P10 (header slots: group_call and storage). P13 is in place, so storage_chat's request, confirm and alert actions are supported, but the spec still needs an authored row template for its type rows. The plain-row subtitle is not in the wave-1 set; the one spec that uses it is `settings/proxy`. The converter (`tools/screens/convert.lua`) refuses every feature that has no step yet, naming the spec, the row or section and the feature.

## Converter coverage after wave 2

Each line is one of the 120 Lua specs still in `screens/`, as `tools/screens/convert.lua` sees it: `CONVERTS`, or `REFUSED` with the distinct reasons. Eight more specs of the 128 were migrated and have no Lua (`settings/security_step` the last, in P11): `business/chat_links`, `business/bot_search` and `storage/storage_downloads` in wave 2, and `settings/text_size` after them, all converted through authored templates (`tools/screens/authored.lua`); and `stories/story_settings` and `profile/direct_messages_settings` in P13, converted by the converter alone. The text size conversion was proved before its Lua was removed: the equivalence check of `tools/screens/convert_selftest.lua` reported `convert equivalence: 2 of 2 converted specs match their legacy model` with the Lua still present, and the converter's TSX is byte-identical to the committed `screens/settings/text_size.tsx`. The P13 pair was proved the same way: with their Lua present, the check reported `convert equivalence: 3 of 3 converted specs match` (`settings/account_settings`, `stories/story_settings`, `profile/direct_messages_settings`), and the two P13 TSX files are byte-identical to the converter's output. P14 moved `settings/bot_verification` the same way: its title carries a text argument, the equivalence check compares the arguments, and it reported `convert equivalence: 2 of 2 converted specs match their legacy model` with the Lua present, then the Lua was removed. P11 moved `settings/security_step` the same way: its text field takes the flags the converter now maps (`secure`, `numeric`, `email`, `disabled`, `exact`, `fill`, `focus`, the placeholder text and the submit action). The equivalence check reported `convert equivalence: 2 of 2 converted specs match their legacy model` with the Lua present, and it is sensitive to the field: with the secure flag left out of the converter it reported `1 of 2` and named the row, so the flag was restored before the conversion. The TSX is the converter's output, written byte for byte. The wave-1 specs that are still refused are: business_connected_bot, business_message, business_opening_hours, call_detail, calls, group_call, colour, file_details, storage, storage_chat.

```
chat/chat_background: REFUSED — section 'backgrounds': rows come from the data source getter 'backgroundRows'; an authored row template is needed
chat/chat_events: REFUSED — screen chat_events: a search submit action is not converted yet; screen chat_events: a section_list is not converted yet
chat/forward_picker: REFUSED — screen forward_picker: a section_list is not converted yet
chat/message_info: REFUSED — screen message_info: a section_list is not converted yet
chat/poll_composer: REFUSED — section 'question' row 'question_text': limit is not converted yet; section 'question' row 'question_text': returns_next is not converted yet; section 'options': rows come from the data source getter 'optionRows'; an authored row template is needed; section 'explanation' row 'explanation_text': limit is not converted yet; section 'explanation' row 'explanation_text': returns_next is not converted yet
chat_list/chat_list: REFUSED — screen chat_list: a section_list is not converted yet
contacts/new_contact: REFUSED — section 'phones': rows come from the data source getter 'phoneRows'; an authored row template is needed; section 'options': rows come from the data source getter 'optionRows'; an authored row template is needed
groups/group_public_link: REFUSED — section 'link': footer_positive is not converted yet; section 'link' row 'link_name': debounce is not converted yet; section 'link' row 'link_name': debounce_delay is not converted yet; section 'link' row 'link_name': prefix is not converted yet; section 'link' row 'link_name': sanitizer is not converted yet; section 'chats': rows come from the data source getter 'publicChatRows'; an authored row template is needed
groups/member_rights: REFUSED — section 'rank' row 'rank': limit is not converted yet; section 'rights': rows come from the data source getter 'rightRows'; an authored row template is needed
media/media: REFUSED — screen media: an empty state is not converted yet; screen media: a search visibility is not converted yet; screen media: a search submit action is not converted yet; screen media: a section_list is not converted yet
profile/profile: REFUSED — screen profile: a table style from a getter is not converted yet; screen profile: a section_list is not converted yet
profile/profile_statistics: REFUSED — screen profile_statistics: a segmented control is not converted yet; screen profile_statistics: a section_list is not converted yet
search/public_post_search: REFUSED — screen public_post_search: a bottom button is not converted yet; screen public_post_search: a search status is not converted yet; screen public_post_search: a search submit action is not converted yet; section 'posts': rows come from the data source getter 'postRows'; an authored row template is needed
search/search: REFUSED — screen search: a search status is not converted yet; screen search: a segmented control is not converted yet; screen search: a section_list is not converted yet
settings/account_settings: CONVERTS
settings/auto_download_kind: REFUSED — section 'media': rows come from the data source getter 'mediaRows'; an authored row template is needed; section 'loading': rows come from the data source getter 'loadingRows'; an authored row template is needed
settings/data: REFUSED — section 'privacy': rows come from the data source getter 'privacyRows'; an authored row template is needed; section 'archive': rows come from the data source getter 'archiveRows'; an authored row template is needed
settings/notifications: REFUSED — section 'private': rows come from the data source getter 'privateRows'; an authored row template is needed; section 'groups': rows come from the data source getter 'groupRows'; an authored row template is needed; section 'channels': rows come from the data source getter 'channelRows'; an authored row template is needed; section 'reactions': rows come from the data source getter 'reactionRows'; an authored row template is needed; section 'stories': rows come from the data source getter 'storiesRows'; an authored row template is needed; section 'contacts': rows come from the data source getter 'contactRows'; an authored row template is needed; section 'sounds': rows come from the data source getter 'soundRows'; an authored row template is needed; section 'badge': rows come from the data source getter 'badgeRows'; an authored row template is needed; section 'in_app': rows come from the data source getter 'inAppRows'; an authored row template is needed
settings/passcode: REFUSED — section 'security' row 'auto_lock': row kind choice is not converted yet; section 'security' row 'change': row kind link is not converted yet
settings/privacy: REFUSED — section 'security' row 'blocked': navigation is not converted yet; section 'security' row 'websites': navigation is not converted yet; section 'security' row 'passcode': navigation is not converted yet; section 'security' row 'two_step': navigation is not converted yet; section 'security' row 'auto_delete': row kind choice is not converted yet; section 'privacy': rows come from the data source getter 'privacyRows'; an authored row template is needed; section 'delete' row 'account_ttl': row kind choice is not converted yet
settings/proxy_edit: REFUSED — section 'type': rows come from the data source getter 'typeRows'; an authored row template is needed; section 'fields': rows come from the data source getter 'fieldRows'; an authored row template is needed
settings/root: REFUSED — screen root: a table header is not converted yet; screen root: edit mode is not converted yet; section 'suggestions': rows come from the data source getter 'suggestionRows'; an authored row template is needed; section 'accounts': rows come from the data source getter 'accountRows'; an authored row template is needed; section 'proxy' row 'proxy': styled is not converted yet; section 'payment' row 'premium': styled is not converted yet
settings/wallpaper: REFUSED — section 'chooser': rows come from the data source getter 'chooserRows'; an authored row template is needed; section 'builtin': rows come from the data source getter 'builtinRows'; an authored row template is needed; section 'account': rows come from the data source getter 'accountRows'; an authored row template is needed
stars/gift_premium: REFUSED — section 'tiers': rows come from the data source getter 'tierRows'; an authored row template is needed; section 'message' row 'message_text': returns_next is not converted yet
stars/stars: REFUSED — section 'balance': rows come from the data source getter 'balanceRows'; an authored row template is needed; section 'transactions': rows come from the data source getter 'transactionRows'; an authored row template is needed; section 'subscriptions': rows come from the data source getter 'subscriptionRows'; an authored row template is needed; section 'gifts': rows come from the data source getter 'giftRows'; an authored row template is needed; section 'gift_tools': rows come from the data source getter 'giftToolRows'; an authored row template is needed; section 'more': rows come from the data source getter 'moreRows'; an authored row template is needed
stickers/emoji_keywords: REFUSED — screen emoji_keywords: a search visibility is not converted yet; section 'categories': rows come from the data source getter 'categoryRows'; an authored row template is needed; section 'emojis': rows come from the data source getter 'emojiRows'; an authored row template is needed; section 'exact': rows come from the data source getter 'exactRows'; an authored row template is needed; section 'suggestions': rows come from the data source getter 'suggestionRows'; an authored row template is needed
stickers/emoji_status_picker: REFUSED — section 'none': rows come from the data source getter 'noneRows'; an authored row template is needed; section 'icons': rows come from the data source getter 'iconRows'; an authored row template is needed; section 'clear': rows come from the data source getter 'clearRows'; an authored row template is needed
stickers/stickers: REFUSED — screen stickers: a bottom button is not converted yet; screen stickers: a search visibility is not converted yet; screen stickers: a table style from a getter is not converted yet; screen stickers: a section_list is not converted yet; screen stickers right item 5: a bold getter is not converted yet
storage/storage: REFUSED — section 'summary': header_slot is not converted yet; section 'types': rows come from the data source getter 'typeRows'; an authored row template is needed; section 'chats': rows come from the data source getter 'chatRows'; an authored row template is needed; section 'clear': rows come from the data source getter 'clearRows'; an authored row template is needed
```
business/business_message: REFUSED — section 'enabled': rows come from the data source getter 'enabledRows'; an authored row template is needed; section 'message': rows come from the data source getter 'messageRows'; an authored row template is needed; section 'recipients': rows come from the data source getter 'recipientRows'; an authored row template is needed; section 'schedule': rows come from the data source getter 'scheduleRows'; an authored row template is needed
