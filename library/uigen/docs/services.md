# Services: facades, TGClient and the generated senders

Measured against `58f1075b`, the base of branch `wave3`. Scope: `src/Screens/Stars`, `src/Screens/Groups`, `src/Screens/Media`.

## 1. Layers

| Layer | Where | Written by |
|---|---|---|
| TDLib objects and senders | `td_api.tl` through `tools/tdlib` into `build/generated/tdlib`: the `TD*` classes and `TGClient+TDSenders.h`, whose `tdXxxWithA:…completion:` methods are `[self sendFunction:<TDXxx> typedCompletion:completion]` | generator |
| TGClient categories | `src/TDLibClient/TGClient*.{h,m}` | by hand |
| Facade specs | `services/<Class>.lua`: a list of selectors, each `"sel"` or `{"sel", as = "...", pin = {kw = "literal"}}` | by hand, data only |
| Facades | `build/generated/services/<Class>+Facade.{h,m}`: class methods that forward to the selector the spec names; the `.m` imports `TGClient.h` first, since the sender headers do not | `tools/services` (`facade.lua`, `generate.lua`) |
| Service classes | `src/Services/<Class>.{h,m}`: required for each spec; holds only hand-written methods; a name that collides with a generated one is an error | by hand |
| Controllers | `src/Screens/**` | by hand: call the facade, add business logic |

The generator resolves every selector of a spec against `TGClient*.h` and `TGClient+TDSenders.h`. A selector that resolves to neither is an error. `as:` renames the forwarder; `pin:` fixes literal arguments, and a spec whose arguments are all pinned needs `as:`.

## 2. What a facade wraps, and the target

- A generated service wraps whichever selector its spec names. The generator does not choose: a `td…` sender and a hand-written category method are equally valid targets.
- At HEAD, 14 of the 358 quoted selectors in `services/*.lua` start with `td` (generated sender). The other 344 (96%) name hand-written TGClient methods. The count is a grep over the quoted strings.
- Target: the generated sender for every request that is one TDLib call. The spec names `tdXxx…` and `as:` gives the Objective-C name. The completion receives the TD object (`TDChat`, `TDError`), not the legacy shape (`BOOL ok, NSString *error`, `NSDictionary`). Mapping the TD object for the screen is the controller's job and is the only code the controller keeps.
- A category method is a wrapper that a facade makes redundant when its body is one `sendFunction:` with a legacy-shape reply, and no caller is left. Its callers move to the facade over the sender; then the method is deleted.
- Wave 3 deleted eight such methods (section 5). `deleteMessages:inChat:forEveryone:completion:` is not among them: four Chat call sites still use it. Its replacement, `TGMessageService deleteMessagesWithChatId:messageIds:revoke:completion:`, exists; the Chat screens move in a later wave.

## 3. Classification of direct TGClient calls

- **a**: one TDLib request, possibly with argument and result mapping. Belongs in a facade over the generated sender.
- **b**: client state or observer (`me`, `usersById`, chat title cache, cached star balance, premium flag). Stays on TGClient.
- **other**: chained (two or more requests, or a request then a state change), fan-out or paging, static table, local rule with no request, or a fallback value.

Counts are call sites at HEAD, matched by `[[TGClient shared] sel`, `[client sel` and `[TGClient shared].me`. The classes come from reading each definition's first lines and first request; the long bodies were not all read to the end (section 7).

### Stars (108 sites at 58f1075b; 55 after the Stars batch, section 8)

- a, 70 sites, 58 selectors: receivedGiftsForUser (3), starBalanceWithCompletion (2), setResalePrice (2), sendGiftWithId (2), giftSettingsWithCompletion (2), giftCollectionsWithCompletion (2), checkGiftCode (2), canSendGiftWithId (2), availableBoostSlotsWithCompletion (2), applyGiftCode (2), addGiftIds (2), and one each: withdrawalUrlForUpgradedGift, upgradedGiftValueInfoForName, upgradedGiftInfoForName, upgradeReceivedGift, transferReceivedGift, suggestedAffiliateProgramsWithCompletion, starTransactionsWithDirection, starPaymentOptionsWithCompletion, starGiftPaymentOptionsForUser, setStarSubscription, setReceivedGift, setProfileColoursFromGiftColoursId, setPinnedGiftIds, setGiftSettings, setChat, sellReceivedGift, reuseStarSubscription, reorderGifts, reorderGiftCollections, renameGiftCollection, removeGiftIds, receivedGiftsForChat, receivedGiftWithId, premiumInfoStickerForMonths, premiumGiftPaymentOptionsWithCompletion, premiumFeaturesWithCompletion, paymentReceiptForMessage, paymentFormForMessage, paymentFormForInvoiceName, paidMessageRevenueFromUser, giftsForResaleWithGiftId, giftUpgradePreviewForGiftId, downloadFile, disconnectAffiliateProgramWithUrl, deleteGiftCollection, createGiftCollectionNamed, connectedAffiliateProgramsWithCompletion, connectAffiliateProgramForBot, collectibleItemInfoForUsername, collectibleItemInfoForPhoneNumber, chatBoostStatusForChat, chatBoostLinkForChat, buyResoldGiftNamed, businessFeaturesWithCompletion, boostFeaturesForChannel, availableGiftsWithCompletion, allowUnpaidMessagesFromUser.
- b, 18 sites: nameForUserId (5), cachedTitleForChatId (4), isPremiumAccount (3), titleForChatId (1), cachedStarBalance (1), and 4 `[TGClient shared].me` reads.
- other, 20 sites, 20 selectors: viewPremiumFeature, unlockPaidMediaInMessage, starTransactionsWithOffset, setNewChatPrivacyStarCount, searchContacts, premiumSubscriptionWithCompletion, premiumOptionsWithCompletion, premiumLimitsWithCompletion, premiumLimit, pinnedGiftIdsForCurrentUserWithCompletion, payStarsPaymentForm, launchPrepaidGiveaway, giveawayInfoForMessage, giftPremiumToUser, giftCollectionCountMaxWithCompletion (returns a fallback of 10 when the option is missing; see section 7), enteredGiveawaysWithLimit, clearSavedPaymentInfoWithCompletion, chatGiftNotificationsEnabledForChat, boostersInChat, accountGiftCodesWithLimit.

### Groups (40 sites at HEAD, 30 after wave 3)

- a, 6 sites left on TGClient after 85712878 and c595c1a0: searchMembersInGroup, memberStatusOfUser, permissionsOfUser (plus one Chat caller in `TGTopicsViewController+Rights.m`), administratorRightsOfUser, createdPublicChatsWithCompletion (reads chat titles from state), sendText (`TGGroupInviteLinkOffer`, the Messages overload). The count before c595c1a0 was 16, not the 15 first written here; c595c1a0 moved 10 of them. Each returns or reads the legacy shape (`NSDictionary`, `NSArray` of dictionaries), so moving it needs the controller to read TD objects; this is the open design point in section 7.
- b, 0 sites.
- other, 15 sites, 10 selectors: myAdministratorRightsInGroup (2), membersInGroup (2), memberPermissionKeys (2, static table), groupInfoForChat (2, chained), defaultPermissionsInGroup (2, chained), administratorRightKeys (1, static table), primaryInviteLinkForGroup (1, chained through groupInfoForChat), promoteMember (1, status then tag), searchContacts (1), addMembers (1, fan-out).
- Migrated in wave 3 (10 sites, removed from the count): member removal, unban, dismiss admin and delete-all-messages-from-user (`TGGroupService`), ban (`TGGroupService banMemberWithChatId:…`), username check (`checkChatUsernameWithChatId:…`), can-transfer-ownership check, upgrade to supergroup (`upgradeBasicGroupWithChatId:…`), and private chat for invite links and members (`TGContactsService`).

### Media (32 sites at HEAD, 9 after wave 3)

- a, 0 sites left. Migrated in wave 3 (23 sites): raw message load and search (`TGMessageService`, `TGFileDownloadService`), delete for everyone, message properties (can forward, save, delete for everyone), attached sticker sets, file extension for MIME type, public and internal links (`TGWebLinkService`), private chat (`TGContactsService`), and secret-chat check (existing service).
- b, 3 sites: nameForUserId (2), titleForChatId (1). In `TGMediaViewController+Items.m`, not touched.
- other, 6 sites: sharedMediaInChat (2, reads forum state of the chat and runs a search), forwardMessages (1, reads forum state), downloadPhoto (1, cache and download), instantViewForUrl (1, chained: local, network, feedback), shouldOpenExternallyForUrl (1, local host rule; `TGWebViewController.m`).

## 4. Wave 3 changes

- Specs: `services/TGContactsService.lua` (`privateChatWithUserId:completion:` sender with `force = NO`); `services/TGFileDownloadService.lua` (cancel, file extension, download search); `services/TGStickerCatalogService.lua` (attached sticker sets); new `services/TGMessageService.lua`, `services/TGGroupService.lua`, `services/TGWebLinkService.lua`, each with a class stub in `src/Services`.
- Generator: `tools/services/facade.lua` emits `#import "TGClient.h"` first in every facade `.m`.
- Media and Groups controllers call the facades and read TD objects (for example `chat.identifier`, `properties.canBeForwarded`, `found.totalCounts`).

## 5. Wrappers deleted (8 in 80779585, 7 more in c595c1a0)

| File | Method | Replaced by |
|---|---|---|
| `TGClient+Search` | `rawMessageWithId:inChat:completion:` | `TGMessageService messageWithChatId:messageId:completion:` |
| `TGClient+Stickers` | `attachedStickerSetsForFileId:completion:` | `TGStickerCatalogService attachedStickerSetsForFileId:completion:` |
| `TGClient+Files` | `fileExtensionForMimeType:completion:` | `TGFileDownloadService fileExtensionForMimeType:completion:` |
| `TGClient+Files` | `searchDownloadsWithQuery:…` | `TGFileDownloadService searchDownloadsWithQuery:…` |
| `TGClient+Groups` | `removeMember:fromGroup:completion:`, `unbanMember:inGroup:completion:` | `TGGroupService setMemberStatusWithChatId:memberId:status:completion:` with `TDChatMemberStatusLeft` |
| `TGClient+Groups` | `dismissAdmin:inGroup:completion:` | the same, with `TDChatMemberStatusMember` |
| `TGClient+Groups` | `deleteAllMessagesFromUser:inGroup:completion:` | `TGGroupService deleteMessagesBySenderWithChatId:senderId:completion:` |
| `TGClient+Groups` | `createBasicGroupWithTitle:userIds:completion:` | `TGGroupService createBasicGroupWithUserIds:title:completion:` |
| `TGClient+Groups` | `restrictMember:inGroup:permissions:untilDate:completion:` | `TGGroupService setMemberStatusWithChatId:memberId:status:completion:` with `TDChatMemberStatusRestricted` |
| `TGClient+Groups` | `transferOwnershipOfGroup:toUser:password:completion:` | `TGGroupService transferOwnershipWithChatId:userId:password:completion:` |
| `TGClient+Groups` | `setDefaultPermissions:inGroup:completion:` | `TGGroupService setChatPermissionsWithChatId:permissions:completion:` |
| `TGClient+Groups` | `setGroupChat:username:completion:`, `setGroupChat:username:active:completion:` | `TGGroupService setUsername:forChatId:completion:`, `setUsername:active:forChatId:completion:` (chat to supergroup id inside the service) |
| `TGClient+Groups` | `reorderUsernames:forGroup:completion:` | `TGGroupService reorderUsernames:forChatId:completion:` |

Kept because callers remain: `deleteMessages:inChat:forEveryone:completion:` (four Chat sites), `grp_setStatus` (helper of `restrictMember` and `promoteMember`), `banMember` (Chat), `privateChatWithUser`, `cancelDownloadOfFile`, `propertiesOfMessage`, `publicLinkForUsername`, `upgradeBasicGroupToSupergroup` (`TGProfileService`).

### Stars batch (`6860c466` → `9ac645ca`): 28 TGClient methods

Deleted from `TGClient+Payments` and `TGClient+Premium`, with their declarations (29 declarations: two `sendGiftWithId` overloads and one `setChat` overload, so 28 selectors): `addGiftIds`, `availableGiftsWithCompletion`, `buyResoldGiftNamed`, `chatGiftNotificationsEnabledForChat`, `clearSavedPaymentInfoWithCompletion`, `connectedAffiliateProgramsWithCompletion`, `createGiftCollectionNamed`, `deleteGiftCollection`, `giftCollectionCountMaxWithCompletion`, `giftCollectionsWithCompletion`, `giftUpgradePreviewForGiftId`, `giftsForResaleWithGiftId`, `paidMessageRevenueFromUser`, `pinnedGiftIdsForCurrentUserWithCompletion`, `receivedGiftWithId`, `receivedGiftsForChat`, `receivedGiftsForUser`, `removeGiftIds`, `renameGiftCollection`, `reorderGiftCollections`, `reorderGifts`, `sendGiftWithId`, `setChat` (the gift-notification overload only), `setPinnedGiftIds`, `suggestedAffiliateProgramsWithCompletion`, `transferReceivedGift`, `upgradeReceivedGift`, `withdrawalUrlForUpgradedGift`. Private helpers and static row helpers that only they used went too: `tg_accumulatePinnedGiftIdsForOwner`, `tg_collectionFunction`, `tg_effectiveUpgradeStarCountForPreview`, `tg_flattenReceivedGift`, `tg_receivedGiftsForOwner`, `tg_sendGiftWithId`, `tg_senderNameForId`, `TGPayAttributeRow`, `TGPayBareGiftRow`, `TGPayCollectionRow`, `TGPayRarityPerMille`, `TGPayRegularGiftRow`, `TGPayStickerFileIdOf`, `TGPayUniqueGiftRow`.

Replacements: gift collections, pins, received gifts, and the transfer, upgrade and withdrawal requests in `TGStarGiftService`; the gift catalogue reads (available gifts, upgrade preview, resale list) in `TGStarGiftService`, as TD objects read by `TGStarsViewController+GiftCatalogue`; the affiliate lists, the saved-payment clear and paid revenue in `TGStarsService`; the upgrade star count in `TGStarsDerivation`.

## 6. Measurements

Hand-written `.h` and `.m` lines (`find`/`wc -l` on the working tree; HEAD via `git show`), generated code and Lua specs excluded.

| Group | Lines, HEAD | Lines, after | Files referencing TGClient | Files with call sites | Call sites |
|---|---|---|---|---|---|
| Stars | 7148 | 7074 | 17 → 15 | 17 → 15 | 108 → 55 |
| Groups | 2830 | 2847 (+17) | 8 → 8 | 8 → 8 | 40 → 30 |
| Media | 7346 | 7356 (+10) | 12 → 9 | 9 → 6 | 32 → 9 |
| All of `src/Screens` | | | 200 → 197 | 192 → 189 | |

Hand-written `.h`/`.m` lines over `src/Screens` plus `src/TDLibClient` (`git show`/`wc -l`, generated code and specs excluded): 153875 at `1f5360da`, 153776 at `c595c1a0`, a change of −99. The first commit of the second group (`85712878`) adds `src/Services/TGGroupService.{h,m}`, which is outside that measure.

The hand-written line count rose in Groups and Media. Each migrated call became a block with explicit TD construction and error handling, so the call-site count fell while the code grew. Lines are not the success measure of this wave; call sites and direct TGClient references are.

Stars batch (`6860c466` → `9ac645ca`, six commits): Stars call sites 90 → 55; Stars files with call sites 17 → 15; `src/Screens` files referencing TGClient 195 → 193; `src/Screens` call sites 1191 → 1156; hand-written lines over `src/Screens` plus `src/TDLibClient` 153570 → 152786 (−784). Per-commit figures are in the commit bodies.

## 7. Not done and open

- Stars: 55 call sites left in 15 files (section 8). Decided: the controller reads TD objects in place; there is no DTO layer and no generated mapper.
- Groups: 6 a-sites left (section 3). Their design point is decided (rule 1, section 8): the controller reads TD objects in place. Not moved yet.
- Silent defaults removed in c595c1a0: the `?: @[]` and `?: @""` fallbacks in the seven deleted wrappers, the `failedUserIds` isKindOfClass fallback in `TGNewGroupMembersViewController`, and the password text fallback in `TGGroupMembersDataSource+Actions`. Left in files touched but not migrated: `self.rankTitle ?: @""` in `TGMemberRightsViewController` (promote path), and `TGGroupMembersDataSource` display-name fallbacks. `groupInfoForChat` and `defaultPermissionsInGroup` read a chat and build a dictionary; they stay as "other" until that mapping is decided.
- `giftCollectionCountMaxWithCompletion`: resolved in 42656978. A missing or non-positive option completes with a `TDError` (`GIFT_COLLECTION_COUNT_MAX_UNAVAILABLE`); the controller shows it and creates nothing. Before, a missing option meant a limit of 10.
- Behaviour changes in migrated code, not run: `cancelDownloadOfFile` now sends the sender without the old `fileId <= 0` guard; `privateChat`, public-link and properties paths report errors explicitly instead of the old silent defaults.

## 8. Stars batch: decisions and behaviour

Coordinator rules, as applied in the Stars batch (`5c3e9d4b` → `9ac645ca`):

- **Rule 1, dictionary-result reads.** The service returns the generated TD object (`TDReceivedGift`, `TDReceivedGifts`, `TDGiftCollection`, `TDGiftCollections`, `TDGiftsForResale`, `TDGiftResaleResult`, `TDOptionValueInteger`, `TDUpgradeGiftResult`, `TDHttpUrl`); the controller reads its properties in place. No generated mapper. The flattened received-gift dictionary and its wrappers are deleted.
- **Rule 2, current user.** `TGStarGiftService` supplies the current user (`TGStarGiftCurrentUserSender()`, id from `[TGClient shared].me`). Controllers pass no user id: `loadCollectionGiftsPage` and `TGStarsGiftCollectionTabsController` lost their `userId`.
- **Rule 3, chains.** `setGiftPinned:receivedGiftId:completion:` reads every page of pinned gifts, then writes the new pinned list, as one facade method. A failed read stops the write.
- **Rule 4, state reads.** Stay on TGClient: `nameForUserId`, `cachedTitleForChatId`, `titleForChatId`, `isPremiumAccount`, `cachedStarBalance` and `[TGClient shared].me`.
- **Rule 5, count-max.** `giftCollectionCountMaxWithCompletion:` completes with a `TDError` (code 404, message `GIFT_COLLECTION_COUNT_MAX_UNAVAILABLE`) when the option is missing or not a positive integer (commit `42656978`).

Other decisions:

- **Pins and TD-class arguments.** Pins are emitted into the generated `.m`, which imports only `TGClient.h`, so a pin cannot name a TD class. A pin supplies literal arguments only (`@""` for the business connection id, `"NO"` for `sortByPrice`). TD-class arguments (message senders, formatted text) go through hand-written class methods in `src/Services/*.m` that import `TDLib.h`.
- **Peer senders are built in the service.** The current user: `TGStarGiftCurrentUserSender()`. Recipients: `sendGiftWithId:toUserWithId:` and `transferReceivedGiftWithId:toUserWithId:` build a `TDMessageSenderUser`; `sendGiftWithId:toChatWithId:` and `receivedGiftsForChatWithId:` build a `TDMessageSenderChat`. Controllers pass ids and values only.
- **Error text.** Controllers pass `error.message` to `TGFriendlyErrorText(message, fallback)`. The helper returns the fallback, a localized user-facing message, when the message is nil, empty or a machine code. Every error path added in the batch uses it.
- **Derivations.** `src/TDLibClient/TGStarsDerivation.{h,m}` holds the pure functions over TD objects that TGClient held before: `TGStarsUpgradeStarCountForPreview` (the old `tg_effectiveUpgradeStarCountForPreview`, moved unchanged), `TGStarsReceivedUpgradedGift`, `TGStarsReceivedRegularGift`. They make no request.

Behaviour changes (not run on a device; checked by build and harness only):

- Pinned gifts: a read failure during the pinned-id scan stops the write. Before, the write could drop other pins.
- Resale: the price is read from `resaleParameters.starCount`. The old flattened dictionary never carried it, so the price showed 0 and the remove-from-sale action could not appear.
- A regular gift without a title shows the localized default.
- Detail refresh: a failed refresh now shows the error text.
- Channel gifts: the notification state comes from the page response (`areNotificationsEnabled`); the separate `chatGiftNotificationsEnabledForChat` request is gone.
- Collection limit: a failed count-max read shows the error and creates nothing. Before, a missing option meant a limit of 10.
- Transfer, upgrade and withdrawal: failures show the error text. Upgrade success is `error == nil`. An empty withdrawal URL shows `TGStr_Stars_WithdrawLinkFailed()`.

Remaining Stars call sites: 55 in 15 files (`[[TGClient shared] sel`, `[client sel`, `[TGClient shared].me`, counted at `9ac645ca`):

| Sites | File |
|---|---|
| 11 | `TGPremiumViewController.m` |
| 9 | `TGPremiumListViewController.m` |
| 8 | `TGStarsViewController+Invoices.m` |
| 6 | `TGStarsViewController.m` |
| 3 | `TGStarsViewController+PaidMessages.m` |
| 3 | `TGStarsViewController+GiftSettings.m` |
| 3 | `TGGiftPremiumViewController.m` |
| 2 | `TGUpgradedGiftInfoViewController.m` |
| 2 | `TGStarsViewController+StarPacks.m` |
| 2 | `TGStarsViewController+SharedHelpers.m` |
| 2 | `TGCollectibleInfoDataSource.m` |
| 1 | `TGStarsViewController+GiftCatalogue.m` |
| 1 | `TGStarsViewController+FilteredTransactions.m` |
| 1 | `TGStarsViewController+ChannelGifts.m` |
| 1 | `TGPrepaidGiveawayViewController.m` |

The next batch takes these in order, reclassifying each site. State reads stay on TGClient (rule 4). Two items come first:

- `setNewChatPrivacyStarCount:stars completion:nil` in `TGStarsViewController+PaidMessages.m` is another class, and its completion is suppressed, so a failure is silent. It needs an explicit error path in the facade, not a nil completion.
- `searchContacts` in `TGStarsViewController+SharedHelpers.m` is another class (contact search); it is not moved in this batch.

Fixed in this batch: the gift-code message builder and the applied block that `TGPremiumListViewController.m` and `TGPremiumViewController.m` each carried are one function, `TGPremiumPresentGiftCode` (`TGPremiumGiftCode.{h,m}`).

## 9. Stars and premium batch, and the wave cleanup

Commits: the premium, gift and star-pack commits (`f45473cf` to `bbd69345`), the Stars commits (`cde45a96`, `fb119bf0`, `e6abcb4e`, `9e2a1e42`, `586306b9`, `6fccd49b`), and the cleanup `5fcd9d56`.

Decisions:

- **(a) Balance.** Reads stay on `cachedStarBalance` (rule 4). Writes from the balance, transaction and subscription responses go through the explicit state setter `setCachedStarBalance:` (`TGClient+Payments`), called from `TGStarsService`. Controllers do not write the cache.
- **(b) Gift settings.** `TGStarsService` holds the requests (`giftSettingsWithCompletion:`, `setGiftSettings:completion:`). The toggle is `TGStarsGiftSettingsByChanging` in `TGStarsDerivation`, a pure function over the TD object that makes no request.
- **(c) Giveaway chain.** `TGPremiumService enteredGiveawaysWithLimit:completion:` returns parallel arrays (messages and infos), not a merged dictionary. The controller reads both in place.
- **(d) Display filter.** The filter over the gift payment options stays in the controller; it makes no request.
- **(e) Payment-form primitives.** `paymentFormWithInputInvoice:theme:`, `sendPaymentFormWithInputInvoice:…` and `paymentReceiptWithChatId:messageId:` are facade methods on `TGStarsService`. Chains are service methods.
- **(f) Subscriptions and transactions** are typed `TDStarSubscription` and `TDStarTransaction` rows, read in place. The derivations (`TGStarsSubscriptionIsBot`, `TGStarsTransactionPartner`, `TGStarsTransactionProduct`, `TGStarsTransactionUpgradedGift`, `TGStarsTransactionWithdrawalState`) live in `TGStarsDerivation`.
- **(g) Invoice and unlock chains.** `TGStarsService payStarsPaymentFormWithInputInvoice:formId:completion:` fails when the result is neither a success nor a verification URL. `unlockPaidMediaInMessage:inChat:starCount:completion:` fetches the form and pays only when it is a Stars form at the confirmed star count; a price change between dialog and payment is an error and nothing is paid.
- **(h) Hosted payment URLs.** `TGPayHostedPageURL` offers the pay action only for an https URL with a host.

Wave cleanup (`5fcd9d56`): 49 TGClient method names deleted, with the statics and `tg_` helpers only they used. The two categories that became empty (`TGClient+Collectibles`, `TGClient+UpgradedGifts`) are removed. Candidates were found by reachability over `src/TDLibClient` from every reference outside it. Same-named methods of `TGStarsService`, `TGPremiumService` and `TGLoginService` are other classes and do not count as callers of a TGClient method.

Measurements: hand-written lines over `src/Screens` plus `src/TDLibClient` 152786 at `48bee585` (batch start), 151568 after the cleanup. Stars: 24 TGClient references are left in seven files. All are state reads under rule 4 (chat title cache, user names, `me`, premium flag, cached balance, speech-trial state), except `titleForChatId:completion:` in `TGPremiumListViewController.m`. That is the chat title cache, but on a miss it sends `TDGetChat` inside TGClient (`TGClient+ChatList`). Rule 4 keeps the cache on TGClient; whether the fetch belongs in a facade is open. Files in `src/Screens` referencing TGClient: 185.

## 10. Exception: story close failures while leaving

A failed story close is the one story request whose failure is not a modal alert. While the viewer is still on screen it is shown as a non-modal snackbar (`TGStoriesViewController+Paging.m`, `closeCurrent`); once the viewer is gone it is dropped on purpose. Reason: a closed-story notice gives the user nothing to act on, and a modal alert would interrupt the page change. Story open failures and every other story write failure stay modal alerts.

## 11. Exception: background sweep reads that fail

Two reads run without a user action and return without changing the table when they fail: the folder new-chat list (`refreshFolderNewChats`) and the unconfirmed-session banner (`fetchUnconfirmedSession`, `TGChatListViewController.m`). The table keeps its last known state and the next sweep retries the read. Reason: nothing the user asked for failed, and an alert or snackbar on every background refresh would interrupt the list. Every read that a user action starts shows its error. The active-stories load behind the story posters is not in this list: a failed load resets the sweep timer, so the next refresh retries it.

The chat action strip is a third read of this kind, and it is not a sweep: `loadChatActionBar` (`TGChatViewController+ChatActionBar.m`) runs when a chat opens, with no user action. When the chat read fails the strip is hidden and the screen enters the named state `chatActionBarUnavailable`; the cleared strip is that state, not a missing value. No message is shown. Reason: the strip is decoration (the report, add-contact, share-number and join-request buttons), the chat works without it, and an alert on every chat open would be worse than a missing strip. The next chat open retries the read. A successful read, or an update for the chat, clears the state.

The link preview fetch for a message bubble (`TGChatViewController+Data.m`, `linkPreviewWithText:linkPreviewOptions:completion:` on `TGWebLinkService`) is a third read of this kind: it runs when a message is laid out, with no user action. A failed fetch leaves the bubble without a preview, and the message is not requested again until its cache entry is invalidated, as before. Reason: a bubble without a preview is what a link without one looks like, and an alert on every bubble would be worse. The menu's link preview (`TGChatViewController+TextTools.m`) is a user action and shows its error.

## 12. Mapper step: dictionary-returning TGClient methods (listed before removal)

Rule 1: a read that returns a dictionary becomes the generated TD object, returned in place by the service. The controller builds its own presentation, and the mapper and its `@{@"…"}` literals are deleted with the declaration. A read that chains two or more requests becomes one service method with explicit errors (rule 3).

Counted at this commit: 57 TGClient declarations whose completion or return value is an `NSDictionary` (or an `NSArray` of them). Excluded: the four `sendText:` overloads (`TGClient+Messages.h` three, `TGClient+DirectMessages.h` one), which take an `options:` dictionary as an input. The builders (53 `@{@"…"}` literal sites in `src/TDLibClient`, most in the `TG*Derivation.m` files) go with their callers.

| Group | Count | Methods (selector, without the completion label) |
|---|---|---|
| Stories | 12 | activeStoriesForChat:, storyWithId:inChat:, postPhotoStoryAtPath… (two overloads), postVideoStoryAtPath…, repostStory:fromChat:…, createStoryAlbumInChat:…, renameStoryAlbum:…, addStories:toAlbum:…, removeStories:fromAlbum:…, reorderStories:inAlbum:…, reportStory:inChat:… |
| Groups | 8 | groupInfoForChat:, memberStatusOfUser:inGroup:, administratorRightsOfUser:inGroup:, permissionsOfUser:inGroup:, myAdministratorRightsInGroup:, defaultPermissionsInGroup:, primaryInviteLinkForGroup:, replacePrimaryInviteLinkForGroup: |
| Bots | 8 | replyKeyboardForMessage:, pressCallbackButton:inChat:message:… (two overloads), botInfoForUser:, botStartLinkInfo:, inlineQueryToBot:…, botVerificationParametersForBotUserId:, resolveBotVerificationTargetForUsername: |
| Messages | 4 | propertiesOfMessage:inChat:, threadForMessage:inChat:, reportMessages:inChat:…, fetchMessageId:inChat: |
| Channels | 4 | channelSignaturesForChat:, statisticsForChat:isDark:, boostStatusForChat:, boostLevelFeatureTableForChannel: |
| ChatManagement | 3 | managementInfoForChat:, chatProfile:, pinnedMessageForChat: |
| ChatList | 3 | unreadSummaryForList:, primaryFolderTagForChatId:, titlesForChatIds: |
| Search | 3 | publicPostSearchLimitsForQuery:, searchPublicPostsWithQuery:…, sharedMediaInChat:… (a nil array with no error becomes an error) |
| SecretChats | 2 | createSecretChatWithUser:, secretChatInfoForChat: |
| MessageContent | 2 | resolveMessageLink:, storyForMessage:inChat: |
| Premium | 1 | giveawayInfoForMessage:inChat: |
| Privacy | 1 | actionBarForChat: |
| Contacts | 1 | contactFlagsForUser: |
| Notifications | 1 | alertForNotification:chatName: (return value) |
| Network | 1 | pingAllProxies: (dictionaries keyed by proxy id) |
| Translation | 1 | languagePackStrings:keys: |
| WebLinks | 1 | linkPreviewForText:withOptions: |
| AppSettings | 1 | cachedWebBrowserSettings (return value) |
| **Total** | **57** | |

Flagged to fix inside this step (coordinator, 2026-11-04): the `profileAudiosForUser` caller in `TGProfileViewController+Header.m` drops its error; `sharedMediaInChat` maps a nil array with no error to an empty page (it becomes an error); the GIF bot lookup's failure reaches the picker with the server text; the GIF save and unsave completions carry the server text.

## 13. Leftovers sweep: counts and classes

Measured with `git grep` over `src/Screens`. Before is `76b5c0ed`; after is the last commit of the sweep.

| Measure | Before | After |
|---|---|---|
| Lines containing `TGClient` | 1017 | 1007 |
| Files containing `TGClient` | 153 | 153 |
| `TGClient shared` sites | 513 | 503 |
| `[client <selector>` sites | 63 | 63 |
| Direct generated-sender calls (`td...` on the client) | 26 | 19 |
| TGClient declarations in `src/TDLibClient/TGClient+*.h` (lines starting `- (`) | 758 | 754 |

Requests migrated in this sweep:

- `userIdForUsername` (2 Chat sites), `userForUsername` (TGContactsService chain) and `userForToken` (App link handler, QR path): implemented in `TGContactsService` over the `searchPublicChat`, `getUser` and `searchUserByToken` senders; the TGClient methods are deleted (`9cb9215b`).
- `chatWithUsername` (1 Search site, plus the QR, age verification and search callers that already used the service): implemented in `TGSettingsService` and returns the TDError; the TGClient method is deleted (`ca7bf620`).
- Seven direct sender calls from the search screens (recents add and remove, clear recents, clear searched tags, removing a hashtag or a searched tag): `TGSearchService`; clearing searched tags is one chain (`d7065e07`).

Explicit error paths added where the user had acted and the error was dropped: QR scan, age verification, search row, recents add and remove, clear recents, clear recent tags, hashtag and searched-tag removal. Each shows `TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())`.

Direct sender calls left in `src/Screens` (19 sites, not migrated):

- `Chat/TGChatViewController+ActionHandlers.m`: 6 (unpin, pin, approve and decline suggested post, get option, recognize speech).
- `Chat/TGChatViewController+Bots.m`: 2 (menu button, open similar bot).
- `Login/`: 11 (country list, country code, phone number info, log out, reset authentication email, report code missing, request password recovery, delete account, register user, check recovery code, recover password).

Selectors not yet classified per selector: 205 distinct selectors are called on the client in `src/Screens`. A first pass over their TGClient bodies (30 lines, grep) found a TDLib call in 166 of them. That pass cannot tell a request from a chain or a cached read, and it misses requests reached through helper methods (`editCaptionOfMessage` is one), so the split must be confirmed by reading each body before its migration. The state reads that section 8 and 9 name stay on TGClient (rule 4): `savedMessagesChatId`, `nameForUserId`, `cachedTitleForChatId`, `photoFileIdForChat`, `isSecretChat`, `isPremiumAccount` (its body sends `getPremiumLimit`, so confirm before keeping it), `cachedStarBalance` and `me`.

Exceptions kept: none of the TGClient references in this sweep is an exception under sections 10 and 11. Those sections govern how existing error paths are presented, and nothing here changed them.

Lint: `dead-client-api`, `service-facade`, `bare-ui-strings`, `dead-declarations`, `duplicate-selectors`, `source-comments` and `layer-imports` pass. There is no `nofallback` check in `tools/lint`; the diff was checked by hand for `?: @""` and comments.
