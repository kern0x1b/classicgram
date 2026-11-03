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

Status: P1 to P9 are in `7be2b08d`, and the plain-row subtitle is in `86a0832f`. That is one commit, not one per capability, because the checker, catalog, generator and tests were edited together before the commit rule was applied. P2b, P10 to P13 are open.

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

## Converter coverage at wave 2

Each line is one of the 126 Lua specs still in `screens/`, as `tools/screens/convert.lua` sees it: `CONVERTS`, or `REFUSED` with the distinct reasons. Two more specs of the 128 were migrated in wave 2 and have no Lua: `business/chat_links` and `business/bot_search`, both converted through authored templates (`tools/screens/authored.lua`). The wave-1 specs that are still refused are: business_connected_bot, business_message, business_opening_hours, call_detail, calls, group_call, colour, file_details, storage, storage_chat, storage_downloads.

```
business/business_connected_bot: REFUSED — rows come from the data source getter 'recipientRows'; an authored row template is needed; rows come from the data source getter 'rightRows'; an authored row template is needed
business/business_message: REFUSED — rows come from the data source getter 'enabledRows'; an authored row template is needed; rows come from the data source getter 'messageRows'; an authored row template is needed; rows come from the data source getter 'recipientRows'; an authored row template is needed; rows come from the data source getter 'scheduleRows'; an authored row template is needed
business/business_opening_hours: REFUSED — rows come from the data source getter 'zoneRows'; an authored row template is needed; rows come from the data source getter 'dayRows'; an authored row template is needed
calls/call_detail: REFUSED — row kind avatar is not converted yet; rows come from the data source getter 'callRows'; an authored row template is needed
calls/calls: REFUSED — a segmented control is not converted yet; rows come from the data source getter 'callRows'; an authored row template is needed
calls/group_call: REFUSED — header_slot is not converted yet; rows come from the data source getter 'speakerRows'; an authored row template is needed
chat/bot_commands: REFUSED — rows come from the data source getter 'commandRows'; an authored row template is needed
chat/chat_background: REFUSED — rows come from the data source getter 'backgroundRows'; an authored row template is needed
chat/chat_events: REFUSED — a search submit action is not converted yet; a section_list is not converted yet
chat/chat_events_filter: REFUSED — rows come from the data source getter 'allRows'; an authored row template is needed; rows come from the data source getter 'categoryRows'; an authored row template is needed; rows come from the data source getter 'adminRows'; an authored row template is needed
chat/chat_events_other: REFUSED — rows come from the data source getter 'categoryRows'; an authored row template is needed
chat/chat_events_spam: REFUSED — rows come from the data source getter 'entryRows'; an authored row template is needed
chat/chat_id_picker: REFUSED — rows come from the data source getter 'chatRows'; an authored row template is needed
chat/chat_theme: REFUSED — rows come from the data source getter 'themeRows'; an authored row template is needed
chat/direct_messages: REFUSED — rows come from the data source getter 'topicRows'; an authored row template is needed
chat/forward_picker: REFUSED — a section_list is not converted yet
chat/message_info: REFUSED — a section_list is not converted yet
chat/old_channels: REFUSED — rows come from the data source getter 'chatRows'; an authored row template is needed
chat/poll_composer: REFUSED — row kind text is not converted yet; rows come from the data source getter 'optionRows'; an authored row template is needed
chat/poll_option_voters: REFUSED — pull to refresh is not converted yet; rows come from the data source getter 'voterRows'; an authored row template is needed
chat/poll_vote_statistics: REFUSED — row kind component is not converted yet
chat/public_forwards: REFUSED — pull to refresh is not converted yet; rows come from the data source getter 'forwardRows'; an authored row template is needed
chat/quick_reply_list: REFUSED — edit mode is not converted yet; reorder is not converted yet; rows come from the data source getter 'shortcutRows'; an authored row template is needed
chat/saved_messages: REFUSED — a segmented control is not converted yet; a section_list is not converted yet
chat/saved_messages_tag_filter: REFUSED — rows come from the data source getter 'messageRows'; an authored row template is needed
chat/saved_messages_tags: REFUSED — rows come from the data source getter 'tagRows'; an authored row template is needed
chat/scheduled_messages: REFUSED — rows come from the data source getter 'messageRows'; an authored row template is needed
chat/secret_chat: REFUSED — rows come from the data source getter 'stateRows'; an authored row template is needed; rows come from the data source getter 'autodeleteRows'; an authored row template is needed; rows come from the data source getter 'terminateRows'; an authored row template is needed; rows come from the data source getter 'keyRows'; an authored row template is needed
chat/seen_by: REFUSED — rows come from the data source getter 'viewerRows'; an authored row template is needed
chat/topic_info: REFUSED — rows come from the data source getter 'detailRows'; an authored row template is needed; rows come from the data source getter 'recentRows'; an authored row template is needed
chat/topics: REFUSED — pull to refresh is not converted yet; a search submit action is not converted yet; several right bar items are not converted yet; reorder is not converted yet; rows come from the data source getter 'pinnedRows'; an authored row template is needed; rows come from the data source getter 'topicRows'; an authored row template is needed
chat_list/chat_folder_link_preview: REFUSED — a bottom button is not converted yet; rows come from the data source getter 'chatRows'; an authored row template is needed
chat_list/chat_list: REFUSED — a section_list is not converted yet
contacts/contacts: REFUSED — pull to refresh is not converted yet; a section_list is not converted yet
contacts/invite_friends: REFUSED — rows come from the data source getter 'entryRows'; an authored row template is needed
contacts/invite_links: REFUSED — rows come from the data source getter 'primaryRows'; an authored row template is needed; rows come from the data source getter 'requestRows'; an authored row template is needed; rows come from the data source getter 'linkRows'; an authored row template is needed; rows come from the data source getter 'revokedRows'; an authored row template is needed
contacts/new_contact: REFUSED — rows come from the data source getter 'phoneRows'; an authored row template is needed; rows come from the data source getter 'optionRows'; an authored row template is needed
groups/group_add_members: REFUSED — rows come from the data source getter 'userRows'; an authored row template is needed
groups/group_members: REFUSED — a segmented control is not converted yet; rows come from the data source getter 'memberRows'; an authored row template is needed
groups/group_public_link: REFUSED — footer_positive is not converted yet; row kind text is not converted yet; rows come from the data source getter 'publicChatRows'; an authored row template is needed
groups/member_rights: REFUSED — row kind text is not converted yet; rows come from the data source getter 'rightRows'; an authored row template is needed
groups/new_group_members: REFUSED — rows come from the data source getter 'contactRows'; an authored row template is needed
groups/supergroup_usernames: REFUSED — rows come from the data source getter 'activeRows'; an authored row template is needed; rows come from the data source getter 'disabledRows'; an authored row template is needed
login/country_picker: REFUSED — a section_list is not converted yet
media/media: REFUSED — an empty state is not converted yet; a search visibility is not converted yet; a search submit action is not converted yet; a section_list is not converted yet
misc/colour: REFUSED — rows come from the data source getter 'accentRows'; an authored row template is needed; rows come from the data source getter 'profileRows'; an authored row template is needed
profile/common_groups: REFUSED — rows come from the data source getter 'chatRows'; an authored row template is needed
profile/direct_messages_settings: REFUSED — request is not converted yet
profile/edit_profile: REFUSED — rows come from the data source getter 'nameRows'; an authored row template is needed; rows come from the data source getter 'usernameRows'; an authored row template is needed; rows come from the data source getter 'bioRows'; an authored row template is needed
profile/link_joins: REFUSED — rows come from the data source getter 'joinRows'; an authored row template is needed
profile/profile: REFUSED — a table style from a getter is not converted yet; a section_list is not converted yet
profile/profile_audio: REFUSED — edit mode is not converted yet; reorder is not converted yet; rows come from the data source getter 'songRows'; an authored row template is needed
profile/profile_audio_picker: REFUSED — rows come from the data source getter 'audioRows'; an authored row template is needed
profile/profile_boosts: REFUSED — rows come from the data source getter 'summaryRows'; an authored row template is needed; rows come from the data source getter 'actionRows'; an authored row template is needed; rows come from the data source getter 'boosterRows'; an authored row template is needed; rows come from the data source getter 'featureRows'; an authored row template is needed
profile/profile_permissions: REFUSED — rows come from the data source getter 'permissionRows'; an authored row template is needed
profile/profile_statistics: REFUSED — a segmented control is not converted yet; a section_list is not converted yet
reactions/paid_reactors: REFUSED — rows come from the data source getter 'reactorRows'; an authored row template is needed
reactions/reaction_list: REFUSED — a segmented control is not converted yet; rows come from the data source getter 'reactorRows'; an authored row template is needed
search/public_post_search: REFUSED — a bottom button is not converted yet; a search status is not converted yet; a search submit action is not converted yet; rows come from the data source getter 'postRows'; an authored row template is needed
search/search: REFUSED — a search status is not converted yet; a segmented control is not converted yet; a section_list is not converted yet
search/search_calendar: REFUSED — rows come from the data source getter 'dayRows'; an authored row template is needed
settings/account_settings: CONVERTS
settings/account_usernames: REFUSED — rows come from the data source getter 'activeRows'; an authored row template is needed; rows come from the data source getter 'disabledRows'; an authored row template is needed
settings/age_verification: REFUSED — done (a close button) is not converted yet; section 'verify' footer: a localized text with arguments is not converted yet
settings/app_language: REFUSED — rows come from the data source getter 'languageRows'; an authored row template is needed
settings/appearance: REFUSED — rows come from the data source getter 'backgroundRows'; an authored row template is needed; rows come from the data source getter 'messageRows'; an authored row template is needed; rows come from the data source getter 'chatRows'; an authored row template is needed
settings/auto_download: REFUSED — rows come from the data source getter 'networkRows'; an authored row template is needed
settings/auto_download_kind: REFUSED — rows come from the data source getter 'mediaRows'; an authored row template is needed; rows come from the data source getter 'loadingRows'; an authored row template is needed
settings/autosave: REFUSED — rows come from the data source getter 'privateRows'; an authored row template is needed; rows come from the data source getter 'groupRows'; an authored row template is needed; rows come from the data source getter 'channelRows'; an authored row template is needed; rows come from the data source getter 'exceptionRows'; an authored row template is needed
settings/blocked_users: REFUSED — rows come from the data source getter 'senderRows'; an authored row template is needed
settings/bot_verification: REFUSED — section 'status' row 'status' title: a localized text with arguments is not converted yet; a row needs a localized title or a title getter
settings/connected_websites: REFUSED — rows come from the data source getter 'siteRows'; an authored row template is needed; request is not converted yet
settings/data: REFUSED — rows come from the data source getter 'privacyRows'; an authored row template is needed; rows come from the data source getter 'archiveRows'; an authored row template is needed
settings/data_usage: REFUSED — rows come from the data source getter 'totalRows'; an authored row template is needed; rows come from the data source getter 'mediaRows'; an authored row template is needed; rows come from the data source getter 'callRows'; an authored row template is needed; request is not converted yet
settings/device: REFUSED — a copied text is not converted yet; copy is not converted yet; rows come from the data source getter 'capabilityRows'; an authored row template is needed
settings/folder_chat_picker: REFUSED — rows come from the data source getter 'chatRows'; an authored row template is needed
settings/folder_editor: REFUSED — rows come from the data source getter 'detailRows'; an authored row template is needed; rows come from the data source getter 'includeRows'; an authored row template is needed; rows come from the data source getter 'excludeRows'; an authored row template is needed; rows come from the data source getter 'inviteRows'; an authored row template is needed; rows come from the data source getter 'deleteRows'; an authored row template is needed
settings/folder_list: REFUSED — edit mode is not converted yet; reorder is not converted yet; rows come from the data source getter 'folderRows'; an authored row template is needed; rows come from the data source getter 'actionRows'; an authored row template is needed; rows come from the data source getter 'recommendedRows'; an authored row template is needed
settings/frozen_account: REFUSED — rows come from the data source getter 'violationRows'; an authored row template is needed; rows come from the data source getter 'readOnlyRows'; an authored row template is needed; section 'appeal' footer: a localized text with arguments is not converted yet
settings/hidden_stories: REFUSED — rows come from the data source getter 'posterRows'; an authored row template is needed
settings/notification_exceptions: REFUSED — rows come from the data source getter 'exceptionRows'; an authored row template is needed
settings/notification_sounds: REFUSED — rows come from the data source getter 'soundRows'; an authored row template is needed
settings/notifications: REFUSED — rows come from the data source getter 'privateRows'; an authored row template is needed; rows come from the data source getter 'groupRows'; an authored row template is needed; rows come from the data source getter 'channelRows'; an authored row template is needed; rows come from the data source getter 'reactionRows'; an authored row template is needed; rows come from the data source getter 'storiesRows'; an authored row template is needed; rows come from the data source getter 'contactRows'; an authored row template is needed; rows come from the data source getter 'soundRows'; an authored row template is needed; rows come from the data source getter 'badgeRows'; an authored row template is needed; rows come from the data source getter 'inAppRows'; an authored row template is needed
settings/passcode: REFUSED — row kind choice is not converted yet; row kind link is not converted yet
settings/privacy: REFUSED — navigation is not converted yet; row kind choice is not converted yet; rows come from the data source getter 'privacyRows'; an authored row template is needed
settings/privacy_contact_picker: REFUSED — rows come from the data source getter 'contactRows'; an authored row template is needed
settings/privacy_rule: REFUSED — rows come from the data source getter 'valueRows'; an authored row template is needed; rows come from the data source getter 'exceptionRows'; an authored row template is needed
settings/proxy: REFUSED — row kind subtitle is not converted yet; rows come from the data source getter 'proxyRows'; an authored row template is needed
settings/proxy_edit: REFUSED — rows come from the data source getter 'typeRows'; an authored row template is needed; rows come from the data source getter 'fieldRows'; an authored row template is needed
settings/root: REFUSED — a table header is not converted yet; edit mode is not converted yet; rows come from the data source getter 'suggestionRows'; an authored row template is needed; rows come from the data source getter 'accountRows'; an authored row template is needed; styled is not converted yet
settings/security_step: REFUSED — row kind text is not converted yet
settings/session_detail: REFUSED — rows come from the data source getter 'infoRows'; an authored row template is needed; styled is not converted yet
settings/sessions: REFUSED — styled is not converted yet; rows come from the data source getter 'currentRows'; an authored row template is needed; rows come from the data source getter 'otherRows'; an authored row template is needed
settings/terms_of_service: REFUSED — rich_footer is not converted yet; rich_footer_link is not converted yet
settings/text_size: REFUSED — rows come from the data source getter 'sizeRows'; an authored row template is needed
settings/two_step: REFUSED — rows come from the data source getter 'loadingRows'; an authored row template is needed; rows come from the data source getter 'setPasswordRows'; an authored row template is needed; rows come from the data source getter 'statusRows'; an authored row template is needed; rows come from the data source getter 'changeRows'; an authored row template is needed; rows come from the data source getter 'removalRows'; an authored row template is needed
settings/wallpaper: REFUSED — rows come from the data source getter 'chooserRows'; an authored row template is needed; rows come from the data source getter 'builtinRows'; an authored row template is needed; rows come from the data source getter 'accountRows'; an authored row template is needed
settings/wallpaper_gradient: REFUSED — rows come from the data source getter 'presetRows'; an authored row template is needed
settings/web_browser_settings: REFUSED — request is not converted yet; rows come from the data source getter 'inAppRows'; an authored row template is needed; rows come from the data source getter 'externalRows'; an authored row template is needed; row kind link is not converted yet
stars/collectible_info: REFUSED — section 'phone' footer: a localized text with arguments is not converted yet; section 'username' footer: a localized text with arguments is not converted yet
stars/gift_premium: REFUSED — rows come from the data source getter 'tierRows'; an authored row template is needed; row kind text is not converted yet
stars/gift_value_info: REFUSED — rows come from the data source getter 'valueRows'; an authored row template is needed
stars/premium: REFUSED — rows come from the data source getter 'accountRows'; an authored row template is needed; rows come from the data source getter 'limitRows'; an authored row template is needed; rows come from the data source getter 'featureRows'; an authored row template is needed; rows come from the data source getter 'boostRows'; an authored row template is needed; rows come from the data source getter 'giftCodeRows'; an authored row template is needed
stars/premium_list: REFUSED — rows come from the data source getter 'rowItems'; an authored row template is needed
stars/prepaid_giveaway_editor: REFUSED — rows come from the data source getter 'prizeRows'; an authored row template is needed; rows come from the data source getter 'dateRows'; an authored row template is needed; rows come from the data source getter 'newMemberRows'; an authored row template is needed; rows come from the data source getter 'winnerRows'; an authored row template is needed
stars/prepaid_giveaways: REFUSED — rows come from the data source getter 'giveawayRows'; an authored row template is needed
stars/stars: REFUSED — rows come from the data source getter 'balanceRows'; an authored row template is needed; rows come from the data source getter 'transactionRows'; an authored row template is needed; rows come from the data source getter 'subscriptionRows'; an authored row template is needed; rows come from the data source getter 'giftRows'; an authored row template is needed; rows come from the data source getter 'giftToolRows'; an authored row template is needed; rows come from the data source getter 'moreRows'; an authored row template is needed
stars/stars_detail: REFUSED — rows come from the data source getter 'pairRows'; an authored row template is needed; rows come from the data source getter 'actionRows'; an authored row template is needed
stars/stars_list: REFUSED — a segmented control is not converted yet; rows come from the data source getter 'listRows'; an authored row template is needed
stars/upgraded_gift_info: REFUSED — rows come from the data source getter 'giftRows'; an authored row template is needed
stickers/emoji_keywords: REFUSED — a search visibility is not converted yet; rows come from the data source getter 'categoryRows'; an authored row template is needed; rows come from the data source getter 'emojiRows'; an authored row template is needed; rows come from the data source getter 'exactRows'; an authored row template is needed; rows come from the data source getter 'suggestionRows'; an authored row template is needed
stickers/emoji_status_picker: REFUSED — rows come from the data source getter 'noneRows'; an authored row template is needed; rows come from the data source getter 'iconRows'; an authored row template is needed; rows come from the data source getter 'clearRows'; an authored row template is needed
stickers/owned_sets: REFUSED — rows come from the data source getter 'createRows'; an authored row template is needed; rows come from the data source getter 'setRows'; an authored row template is needed
stickers/sticker_set_editor: REFUSED — several right bar items are not converted yet; rows come from the data source getter 'fieldRows'; an authored row template is needed; reorder is not converted yet; rows come from the data source getter 'stickerRows'; an authored row template is needed
stickers/stickers: REFUSED — a bottom button is not converted yet; a search visibility is not converted yet; a table style from a getter is not converted yet; a section_list is not converted yet; several right bar items are not converted yet
storage/file_details: REFUSED — a bar item without a title and an action is not converted yet; rows come from the data source getter 'infoTableRows'; an authored row template is needed; rows come from the data source getter 'actionRows'; an authored row template is needed
storage/storage: REFUSED — header_slot is not converted yet; rows come from the data source getter 'typeRows'; an authored row template is needed; rows come from the data source getter 'chatRows'; an authored row template is needed; rows come from the data source getter 'clearRows'; an authored row template is needed
storage/storage_chat: REFUSED — rows come from the data source getter 'typeRows'; an authored row template is needed; request is not converted yet
storage/storage_downloads: REFUSED — rows come from the data source getter 'entryRows'; an authored row template is needed; rows come from the data source getter 'clearRows'; an authored row template is needed
stories/story_contact_picker: REFUSED — rows come from the data source getter 'contactRows'; an authored row template is needed
stories/story_list: REFUSED — rows come from the data source getter 'storyRows'; an authored row template is needed
stories/story_menu: REFUSED — rows come from the data source getter 'libraryRows'; an authored row template is needed; rows come from the data source getter 'settingsRows'; an authored row template is needed
stories/story_message_picker: REFUSED — rows come from the data source getter 'messageRows'; an authored row template is needed
stories/story_post_options: REFUSED — header_slot is not converted yet; row kind text is not converted yet; styled is not converted yet
stories/story_settings: REFUSED — request is not converted yet
stories/story_viewers: REFUSED — rows come from the data source getter 'viewerRows'; an authored row template is needed
```
