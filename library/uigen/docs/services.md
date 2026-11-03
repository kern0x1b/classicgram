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

### Stars (108 sites, untouched in wave 3)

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

## 6. Measurements

Hand-written `.h` and `.m` lines (`find`/`wc -l` on the working tree; HEAD via `git show`), generated code and Lua specs excluded.

| Group | Lines, HEAD | Lines, after | Files referencing TGClient | Files with call sites | Call sites |
|---|---|---|---|---|---|
| Stars | 7148 | 7148 | 17 → 17 | 17 → 17 | 108 → 108 |
| Groups | 2830 | 2847 (+17) | 8 → 8 | 8 → 8 | 40 → 30 |
| Media | 7346 | 7356 (+10) | 12 → 9 | 9 → 6 | 32 → 9 |
| All of `src/Screens` | | | 200 → 197 | 192 → 189 | |

Hand-written `.h`/`.m` lines over `src/Screens` plus `src/TDLibClient` (`git show`/`wc -l`, generated code and specs excluded): 153875 at `1f5360da`, 153776 at `c595c1a0`, a change of −99. The first commit of the second group (`85712878`) adds `src/Services/TGGroupService.{h,m}`, which is outside that measure.

The hand-written line count rose in Groups and Media. Each migrated call became a block with explicit TD construction and error handling, so the call-site count fell while the code grew. Lines are not the success measure of this wave; call sites and direct TGClient references are.

## 7. Not done and open

- Stars: no call site moved. 70 a-sites need the controller to read TD objects in place of the legacy dictionaries. Owner decision: keep that mapping in the controller, or add a generated DTO layer (the generator does not produce one today).
- Groups: 6 a-sites left (section 3), for the same reason (legacy shapes and chat state).
- Silent defaults removed in c595c1a0: the `?: @[]` and `?: @""` fallbacks in the seven deleted wrappers, the `failedUserIds` isKindOfClass fallback in `TGNewGroupMembersViewController`, and the password text fallback in `TGGroupMembersDataSource+Actions`. Left in files touched but not migrated: `self.rankTitle ?: @""` in `TGMemberRightsViewController` (promote path), and `TGGroupMembersDataSource` display-name fallbacks. `groupInfoForChat` and `defaultPermissionsInGroup` read a chat and build a dictionary; they stay as "other" until that mapping is decided.
- `giftCollectionCountMaxWithCompletion` returns 10 when the option is missing. That is a fallback and breaks the no-fallback rule; it is not changed here.
- Behaviour changes in migrated code, not run: `cancelDownloadOfFile` now sends the sender without the old `fileId <= 0` guard; `privateChat`, public-link and properties paths report errors explicitly instead of the old silent defaults.
