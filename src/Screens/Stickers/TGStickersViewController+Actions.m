#import "TGClient.h"
#import "TGSearchDebounce.h"
#import "TGPreferences.h"
#import "TGStickersViewController.h"
#import "TGStickersViewControllerInternal.h"
#import "TGStickerCatalogService.h"
#import "TGReactionService.h"
#import "TGMessageService.h"
#import "TDLib.h"
#import "TGStrings.h"
#import "TGActionSheet.h"
#import "TGAlertView.h"
#import "TGOwnedStickerSetsViewController.h"
#import "TGStickerSetEditorViewController.h"
#import "TGStickerEmojiKeywordsViewController.h"
#import "TGStickerFavouriteAction.h"
#import "TGForwardPicker.h"
#import "TGFriendlyError.h"
#import "TGStickerDerivation.h"
#import "TDError.h"
#import "TDLib.h"
#import "TGSettingsService.h"
#import "UIViewController+TGListPopover.h"

static NSInteger TGStickersIndexOfSet(NSArray *sets, long long identifier) {
	NSInteger index = 0;
	for (TDStickerSetInfo *set in sets) {
		if (set.identifier == identifier)
			return index;
		index++;
	}
	return NSNotFound;
}

@implementation TGStickersViewController (Actions)

#pragma mark - action sheets

- (void)presentSheetWithTitle:(NSString *)title actions:(NSArray *)actions anchor:(CGRect)anchor {
	__weak typeof(self) weakSelf = self;
	void (^actionBlock)(id, NSString *) = ^(__unused id target, NSString *action) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.currentActionSheet = nil;
		[strongSelf performAction:action];
	};
	self.currentActionSheet = [[TGActionSheet alloc] initWithTitle:title actions:actions actionBlock:actionBlock target:self];
	self.actionSheetAnchor = anchor;

	UIView *host = self.navigationController.view ?: self.view;
	[self.currentActionSheet tg_showFromRect:[host convertRect:anchor fromView:nil] inView:host];
}

- (CGRect)sheetAnchorForRowWithIdentifier:(NSString *)identifier {
	return [self.tableView convertRect:[self rectForRowWithIdentifier:identifier] toView:nil];
}

- (CGRect)sheetAnchorForSetRow:(TDStickerSetInfo *)set {
	NSString *section = (self.page == TGStickersPageRoot && self.searching) ? @"searchSets"
		: [self isArchivePage] ? @"archive"
		: [self isTwoSectionListPage] ? @"twoSectionSets" : @"sets";
	return [self sheetAnchorForRowWithIdentifier:[NSString stringWithFormat:@"%@_set.%lld", section, set.identifier]];
}

- (void)performAction:(NSString *)action {
	TDStickerSetInfo *set = self.actionSheetSet;
	self.actionSheetSet = nil;

	if ([action isEqualToString:@"archiveSet"] && set)
		[self archiveSet:set];
	else if ([action isEqualToString:@"restoreSet"] && set)
		[self restoreArchivedSet:set];
	else if ([action isEqualToString:@"removeSet"] && set)
		[self uninstallSet:set];
	else if ([action isEqualToString:@"clearRecent"])
		[self clearRecent];
		else if ([action isEqualToString:@"clearRecentReactions"])
			[self clearRecentReactions];
	else if ([action isEqualToString:@"removeFavourite"])
		[self removeCurrentFavourite];
	else if ([action isEqualToString:@"openArchive"])
		[self openPage:[self archivedPageForStickerType:[self archiveCheckStickerType]]];
	else if ([action isEqualToString:@"suggestAll"])
		[self applySuggestMode:TGStickerSuggestModeAll];
	else if ([action isEqualToString:@"suggestInstalled"])
		[self applySuggestMode:TGStickerSuggestModeInstalled];
	else if ([action isEqualToString:@"suggestNone"])
		[self applySuggestMode:TGStickerSuggestModeNone];
	else if ([action isEqualToString:@"copyLink"] && set)
		[self copyLinkForSetWithId:set.identifier];
	else if ([action isEqualToString:@"shareSet"] && set)
		[self shareLinkForSetWithId:set.identifier anchor:self.actionSheetAnchor];
	else if ([action isEqualToString:@"favouriteSticker"])
		[self setCurrentStickerFavourite:YES];
	else if ([action isEqualToString:@"unfavouriteSticker"])
		[self setCurrentStickerFavourite:NO];
	else if ([action isEqualToString:@"removeRecent"])
		[self removeCurrentRecent];
}

- (void)showAlertWithTitle:(NSString *)title message:(NSString *)message {
	TGAlertView *alert = [[TGAlertView alloc] initWithTitle:title message:message
										  cancelButtonTitle:TGStr_Common_OK()
											  okButtonTitle:nil
											completionBlock:nil];
	[alert show];
}

- (void)copyLinkForSetWithId:(int64_t)identifier {
	if (identifier == 0)
		return;
	__weak typeof(self) weakSelf = self;
	[TGStickerCatalogService stickerSetNameForId:identifier completion:^(NSString *name, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[strongSelf showAlertWithTitle:TGFriendlyErrorText(error.message, TGStr_Error_RequestDidNotFinish()) message:nil];
			return;
		}
		if (!name.length)
			return;
		NSString *link = [NSString stringWithFormat:@"https://telegram.me/addstickers/%@", name];
		[UIPasteboard generalPasteboard].string = link;
		[strongSelf showAlertWithTitle:TGStr_Story_ToastLinkCopied() message:link];
	}];
}

- (void)shareLinkForSetWithId:(int64_t)identifier anchor:(CGRect)anchor {
	if (identifier == 0)
		return;
	__weak typeof(self) weakSelf = self;
	[TGStickerCatalogService stickerSetNameForId:identifier completion:^(NSString *name, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[strongSelf showAlertWithTitle:TGFriendlyErrorText(error.message, TGStr_Error_RequestDidNotFinish()) message:nil];
			return;
		}
		if (!name.length)
			return;
		NSString *link = [NSString stringWithFormat:@"https://telegram.me/addstickers/%@", name];
		TGForwardPicker *picker = [[TGForwardPicker alloc] init];
		picker.onPicked = ^(NSArray *chatIds) {
			__strong typeof(weakSelf) innerSelf = weakSelf;
			dispatch_group_t group = dispatch_group_create();
			__block TDError *failure = nil;
			for (NSNumber *chatId in chatIds) {
				if ([chatId longLongValue] == 0)
					continue;
				dispatch_group_enter(group);
				[TGMessageService sendText:link
									toChat:[chatId longLongValue]
								clearDraft:NO
								completion:^(TDMessage *message, TDError *error) {
					if (error != nil)
						failure = error;
					dispatch_group_leave(group);
				}];
			}
			[innerSelf tg_dismissListControllerAnimated:YES completion:nil];
			dispatch_group_notify(group, dispatch_get_main_queue(), ^{
				if (failure != nil)
					[innerSelf showAlertWithTitle:TGFriendlyErrorText(failure.message, TGStr_Error_RequestDidNotFinish()) message:nil];
			});
		};
		UINavigationController *navigation =
			[[UINavigationController alloc] initWithRootViewController:picker];
		UIView *host = strongSelf.navigationController.view ?: strongSelf.view;
		[strongSelf tg_presentListController:navigation fromRect:[host convertRect:anchor fromView:nil] inView:host];
	}];
}

- (void)setCurrentStickerFavourite:(BOOL)favourite {
	TDSticker *sticker = self.actionSheetSticker;
	self.actionSheetSticker = nil;
	long long fileId = TGStickerFileId(sticker);
	if (fileId == 0)
		return;

	if (!favourite) {
		__weak typeof(self) weakSelf = self;
		[TGStickerCatalogService removeFavoriteStickerWithFileId:fileId completion:^(TDError *error) {
			__strong typeof(weakSelf) strongSelf = weakSelf;
			if (!strongSelf)
				return;
			[strongSelf showAlertWithTitle:TGStr_Stickers_Favorites()
									message:!error ? TGStr_Conversation_StickerRemovedFromFavorites()
											   : TGStr_Stickers_CouldNotRemoveFromFavorites()];
		}];
		return;
	}

	__weak typeof(self) weakSelf = self;
	[TGStickerCatalogService addFavoriteStickerWithFileId:fileId completion:^(TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf showAlertWithTitle:TGStr_Stickers_Favorites()
							   message:!error ? TGStr_Conversation_StickerAddedToFavorites()
										  : TGStr_Stickers_CouldNotAddToFavorites()];
	}];
}

- (void)removeCurrentRecent {
	TDSticker *sticker = self.actionSheetSticker;
	self.actionSheetSticker = nil;
	if (!sticker)
		return;
	[TGStickerCatalogService removeRecentStickerWithFileId:TGStickerFileId(sticker)];

	NSMutableArray *remaining = [NSMutableArray arrayWithArray:self.stickers];
	[remaining removeObject:sticker];
	self.stickers = remaining;
	self.recentCount = (NSInteger)remaining.count;
	if (remaining.count == 0) {
		[self.navigationController popViewControllerAnimated:YES];
		return;
	}
	[self refreshScreen];
}

- (void)applySuggestMode:(TGStickerSuggestMode)mode {
	[TGPreferences setStickersSuggestMode:mode];
	[self refreshScreen];
}

- (void)presentSuggestModeSheet {
	NSArray *actions = @[
		[[TGActionSheetAction alloc] initWithTitle:TGStr_Stickers_SuggestAll() action:@"suggestAll"],
		[[TGActionSheetAction alloc] initWithTitle:TGStr_Stickers_SuggestAdded() action:@"suggestInstalled"],
		[[TGActionSheetAction alloc] initWithTitle:TGStr_Stickers_SuggestNone() action:@"suggestNone"],
		[[TGActionSheetAction alloc] initWithTitle:TGStr_Common_Cancel() action:@"cancel"
											  type:TGActionSheetActionTypeCancel]
	];
	[self presentSheetWithTitle:TGStr_Stickers_SuggestStickers() actions:actions anchor:[self sheetAnchorForRowWithIdentifier:@"settings_settings.suggest"]];
}

- (void)largeEmojiChanged:(BOOL)on {
	[TGPreferences setStickersLargeEmojiEnabled:on];
}

- (void)loopAnimatedChanged:(BOOL)on {
	[TGPreferences setStickersLoopAnimatedEnabled:on];
}

- (void)presentSetSheetAtIndex:(NSInteger)index {
	if (index >= (NSInteger)self.sets.count)
		return;
	TDStickerSetInfo *set = self.sets[index];
	self.actionSheetSet = set;

	TGActionSheetAction *cancelAction = [[TGActionSheetAction alloc] initWithTitle:TGStr_Common_Cancel() action:@"cancel"
																			  type:TGActionSheetActionTypeCancel];
	if ([self isArchivePage]) {
		NSArray *archivedActions = @[
			[[TGActionSheetAction alloc] initWithTitle:TGStr_StickerPacks_ActionUnarchive() action:@"restoreSet"],
			[[TGActionSheetAction alloc] initWithTitle:TGStr_StickerPack_CopyLink() action:@"copyLink"],
			[[TGActionSheetAction alloc] initWithTitle:TGStr_StickerPack_ShareLink() action:@"shareSet"],
			[[TGActionSheetAction alloc] initWithTitle:TGStr_Common_Delete() action:@"removeSet"
												  type:TGActionSheetActionTypeDestructive],
			cancelAction
		];
		[self presentSheetWithTitle:set.title actions:archivedActions anchor:[self sheetAnchorForSetRow:set]];
		return;
	}

	NSArray *actions = @[
		[[TGActionSheetAction alloc] initWithTitle:TGStr_StickerSettings_ContextHide() action:@"archiveSet"],
		[[TGActionSheetAction alloc] initWithTitle:TGStr_StickerPack_CopyLink() action:@"copyLink"],
		[[TGActionSheetAction alloc] initWithTitle:TGStr_StickerPack_ShareLink() action:@"shareSet"],
		[[TGActionSheetAction alloc] initWithTitle:TGStr_Appearance_RemoveTheme() action:@"removeSet"
											  type:TGActionSheetActionTypeDestructive],
		cancelAction
	];
	[self presentSheetWithTitle:set.title actions:actions anchor:[self sheetAnchorForSetRow:set]];
}

- (void)presentTileSheetForFileId:(long long)fileId anchor:(CGRect)anchor {
	TDSticker *sticker = nil;
	for (TDSticker *candidate in self.stickers) {
		if (TGStickerFileId(candidate) == fileId) {
			sticker = candidate;
			break;
		}
	}
	if (!sticker)
		return;
	self.actionSheetSticker = sticker;

	if (self.page == TGStickersPageFavourites) {
		TGActionSheetAction *unfavourite = [[TGActionSheetAction alloc] initWithTitle:TGStr_Stickers_RemoveFromFavorites()
																			   action:@"removeFavourite"
																				 type:TGActionSheetActionTypeDestructive];
		TGActionSheetAction *cancel = [[TGActionSheetAction alloc] initWithTitle:TGStr_Common_Cancel() action:@"cancel"
																			type:TGActionSheetActionTypeCancel];
		[self presentSheetWithTitle:nil actions:@[ unfavourite, cancel ] anchor:anchor];
		return;
	}

	BOOL recent = ((NSInteger)self.page == kStickersPageRecent);
	__weak typeof(self) weakSelf = self;
	[TGStickerCatalogService isStickerFavoriteWithFileId:fileId completion:^(BOOL favourite, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf || strongSelf.actionSheetSticker != sticker)
			return;
		NSMutableArray *actions = [NSMutableArray array];
		switch (TGStickerFavouriteActionFor(favourite, error != nil)) {
			case TGStickerFavouriteActionRemove:
				[actions addObject:[[TGActionSheetAction alloc]
									   initWithTitle:TGStr_Stickers_RemoveFromFavorites()
											  action:@"unfavouriteSticker"]];
				break;
			case TGStickerFavouriteActionAdd:
				[actions addObject:[[TGActionSheetAction alloc]
									   initWithTitle:TGStr_Stickers_AddToFavorites()
											  action:@"favouriteSticker"]];
				break;
			case TGStickerFavouriteActionUnknown:
				break;
		}
		if (recent)
			[actions addObject:[[TGActionSheetAction alloc]
								   initWithTitle:TGStr_Stickers_RemoveFromRecent()
										  action:@"removeRecent"
											type:TGActionSheetActionTypeDestructive]];
		[actions addObject:[[TGActionSheetAction alloc] initWithTitle:TGStr_Common_Cancel() action:@"cancel"
																 type:TGActionSheetActionTypeCancel]];
		[strongSelf presentSheetWithTitle:sticker.emoji actions:actions anchor:anchor];
	}];
}

- (void)clearRecentTapped {
	NSArray *actions = @[
		[[TGActionSheetAction alloc] initWithTitle:TGStr_Stickers_ClearRecent()
											action:@"clearRecent"
											  type:TGActionSheetActionTypeDestructive],
		[[TGActionSheetAction alloc] initWithTitle:TGStr_Common_Cancel() action:@"cancel"
											  type:TGActionSheetActionTypeCancel]
	];
	[self presentSheetWithTitle:nil actions:actions anchor:[self sheetAnchorForRowWithIdentifier:@"recent.clear_recent"]];
}

#pragma mark - acts

- (void)archiveSet:(TDStickerSetInfo *)set {
	NSInteger index = [self.sets indexOfObject:set];
	if (index == NSNotFound)
		return;
	[self.sets removeObjectAtIndex:index];
	[self refreshScreen];
	__weak typeof(self) weakSelf = self;
	[TGStickerCatalogService archiveStickerSet:set.identifier completion:^(TDError *error) {
		if (!error)
			return;
		TGStickersViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		NSInteger insertAt = MIN(index, (NSInteger)strongSelf.sets.count);
		[strongSelf.sets insertObject:set atIndex:insertAt];
		if (strongSelf.archivedCount > 0)
			strongSelf.archivedCount--;
		[strongSelf refreshScreen];
		[[[TGAlertView alloc] initWithTitle:TGStr_Alert_Title_CouldNotArchiveSet() message:nil cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil completionBlock:nil] show];
	}];
	self.archivedCount++;
	[self refreshScreen];
}

- (void)uninstallSet:(TDStickerSetInfo *)set {
	NSInteger index = [self.sets indexOfObject:set];
	if (index == NSNotFound)
		return;
	BOOL wasArchivePage = [self isArchivePage];
	if (wasArchivePage) {
		[self removeArchivedRow:index];
	} else {
		[self.sets removeObjectAtIndex:index];
		[self refreshScreen];
	}
	__weak typeof(self) weakSelf = self;
	[TGStickerCatalogService uninstallStickerSet:set.identifier completion:^(TDError *error) {
		if (!error)
			return;
		TGStickersViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		NSInteger insertAt = MIN(index, (NSInteger)strongSelf.sets.count);
		[strongSelf.sets insertObject:set atIndex:insertAt];
		if (wasArchivePage)
			strongSelf.archivedCount++;
		[strongSelf refreshScreen];
		[[[TGAlertView alloc] initWithTitle:TGStr_Alert_Title_CouldNotRemoveSet() message:nil cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil completionBlock:nil] show];
	}];
}

- (void)installSet:(TDStickerSetInfo *)set anchor:(CGRect)anchor {
	long long identifier = set.identifier;
	if ([self.pendingInstallIds containsObject:@(identifier)])
		return;
	[self.pendingInstallIds addObject:@(identifier)];
	[self refreshScreen];

	__weak typeof(self) weakSelf = self;
	[TGStickerCatalogService installStickerSet:identifier completion:^(TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf.pendingInstallIds removeObject:@(identifier)];
		if (error) {
			[[[TGAlertView alloc] initWithTitle:TGStr_Alert_Title_CouldNotAddSet() message:nil cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil completionBlock:nil] show];
			[strongSelf refreshScreen];
			return;
		}
		[strongSelf checkAutoArchivedSetsWithAnchor:anchor];
		NSInteger row = TGStickersIndexOfSet(strongSelf.sets, identifier);
		if (row == NSNotFound) {
			[strongSelf refreshScreen];
			return;
		}
		if ([strongSelf isArchivePage]) {
			[strongSelf removeArchivedRow:row];
			return;
		}
		[strongSelf reload];
	}];
}

- (void)removeArchivedRow:(NSInteger)row {
	if (row >= (NSInteger)self.sets.count)
		return;
	[self.sets removeObjectAtIndex:row];
	if (self.archivedCount > 0)
		self.archivedCount--;
	if (self.sets.count == 0) {
		[self.navigationController popViewControllerAnimated:YES];
		return;
	}
	[self refreshScreen];
}

- (void)restoreArchivedSet:(TDStickerSetInfo *)set {
	[self installSet:set anchor:[self sheetAnchorForSetRow:set]];
}

- (void)applyCurrentSetInstalled:(BOOL)installed {
	self.installedOverride = @(installed);
	[self refreshScreen];
	if (self.setStateChanged)
		self.setStateChanged(installed);
}

- (void)toggleCurrentSetWithAnchor:(CGRect)anchor {
	int64_t identifier = self.setId ?: (self.set ? self.set.identifier : self.setInfo.identifier);
	if (identifier == 0 || self.setRequestPending)
		return;
	BOOL installed = [self currentSetInstalled];
	self.setRequestPending = YES;
	[self applyCurrentSetInstalled:!installed];

	__weak typeof(self) weakSelf = self;
	void (^done)(TDError *) = ^(TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.setRequestPending = NO;
		if (error) {
			[strongSelf applyCurrentSetInstalled:installed];
			return;
		}
		if (!installed)
			[strongSelf checkAutoArchivedSetsWithAnchor:anchor];
		[strongSelf refreshScreen];
	};

	if (installed)
		[TGStickerCatalogService uninstallStickerSet:identifier completion:done];
	else
		[TGStickerCatalogService installStickerSet:identifier completion:done];
}

- (void)shareCurrentSetWithAnchor:(CGRect)anchor {
	if (self.set)
		[self shareLinkForSetWithId:self.set.identifier anchor:anchor];
}

- (void)editCurrentSet {
	if (!self.set)
		return;
	TGStickerSetEditorViewController *editor = [[TGStickerSetEditorViewController alloc] init];
	editor.userId = [TGSettingsService me].identifier;
	editor.set = self.set;
	[self.navigationController pushViewController:editor animated:YES];
}

- (void)clearRecent {
	[TGStickerCatalogService clearRecentStickers];

	self.stickers = [NSMutableArray array];
	self.recentCount = 0;
	[self refreshScreen];
}

- (void)clearRecentReactionsTapped {
	NSArray *actions = @[
		[[TGActionSheetAction alloc] initWithTitle:TGStr_Stickers_ClearRecentReactions() action:@"clearRecentReactions"
											  type:TGActionSheetActionTypeDestructive],
		[[TGActionSheetAction alloc] initWithTitle:TGStr_Common_Cancel() action:@"cancel"
											  type:TGActionSheetActionTypeCancel]
	];
	[self presentSheetWithTitle:nil actions:actions anchor:[self sheetAnchorForRowWithIdentifier:@"recent.clear_reactions"]];
}

- (void)clearRecentReactions {
	__weak typeof(self) weakSelf = self;
	[TGReactionService clearRecentReactionsWithCompletion:^(TDOk *result, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error)
			[strongSelf showAlertWithTitle:TGFriendlyErrorText(error.message, TGStr_Error_RequestDidNotFinish()) message:nil];
	}];
}

- (void)removeCurrentFavourite {
	TDSticker *sticker = self.actionSheetSticker;
	self.actionSheetSticker = nil;
	if (!sticker)
		return;
	__weak typeof(self) weakSelf = self;
	[TGStickerCatalogService removeFavoriteStickerWithFileId:TGStickerFileId(sticker) completion:^(TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf || !error)
			return;
		[[[TGAlertView alloc] initWithTitle:TGStr_Alert_Title_CouldNotRemoveFavorite() message:nil cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil completionBlock:nil] show];
	}];

	NSMutableArray *remaining = [NSMutableArray arrayWithArray:self.stickers];
	[remaining removeObject:sticker];
	self.stickers = remaining;
	self.favouriteCount = (NSInteger)remaining.count;
	if (remaining.count == 0) {
		[self.navigationController popViewControllerAnimated:YES];
		return;
	}
	[self refreshScreen];
}

#pragma mark - reordering

- (void)toggleEditing {
	if (!self.editing)
		self.orderBeforeEdit = [NSArray arrayWithArray:self.sets];
	[self setEditing:!self.editing animated:YES];
}

- (void)editingEnded {
	[self commitOrder];
}

- (void)moveSetFromIndex:(NSInteger)from toIndex:(NSInteger)to {
	if (from >= (NSInteger)self.sets.count)
		return;
	TDStickerSetInfo *moved = self.sets[from];
	[self.sets removeObjectAtIndex:from];
	NSInteger target = MIN(to, (NSInteger)self.sets.count);
	[self.sets insertObject:moved atIndex:target];
}

- (void)commitOrder {
	NSArray *previous = self.orderBeforeEdit;
	self.orderBeforeEdit = nil;
	if (self.sets.count == 0)
		return;
	if (previous && [previous isEqualToArray:self.sets])
		return;

	NSMutableArray *ids = [NSMutableArray array];
	for (TDStickerSetInfo *set in self.sets)
		[ids addObject:@(set.identifier)];
	if (ids.count == 0)
		return;

	__weak typeof(self) weakSelf = self;
	void (^done)(TDError *) = ^(TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf || !error || !previous)
			return;
		strongSelf.sets = [NSMutableArray arrayWithArray:previous];
		[strongSelf refreshScreen];
	};
	if ([self isMaskPage])
		[TGStickerCatalogService reorderInstalledMaskStickerSets:ids completion:done];
	else if ([self isEmojiListPage])
		[TGStickerCatalogService reorderInstalledEmojiStickerSets:ids completion:done];
	else
		[TGStickerCatalogService reorderInstalledStickerSets:ids completion:done];
}

#pragma mark - search

- (NSString *)trimmedQuery {
	return [self.searchText stringByTrimmingCharactersInSet:
			[NSCharacterSet whitespaceAndNewlineCharacterSet]];
}

- (void)endSearch {
	[self tg_cancelSearch:@selector(runSearch)];
	if (!self.searching)
		return;
	self.searching = NO;
	if (self.setsBeforeSearch)
		self.sets = self.setsBeforeSearch;
	self.setsBeforeSearch = nil;
	[self refreshScreen];
	[self reload];
}

- (void)searchTextChanged:(NSString *)text {
	self.searchText = text;
	[self tg_cancelSearch:@selector(runSearch)];
	if ([self trimmedQuery].length == 0) {
		[self endSearch];
		return;
	}
	[self tg_scheduleSearch:@selector(runSearch)];
}

- (void)runSearch {
	NSString *query = [self trimmedQuery];
	if (query.length == 0) {
		[self endSearch];
		return;
	}
	if (!self.searching) {
		self.searching = YES;
		self.searchFailed = NO;
		self.setsBeforeSearch = self.sets;
		[self refreshScreen];
	}

	__weak typeof(self) weakSelf = self;
	void (^done)(NSArray *) = ^(NSArray *sets) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf || !strongSelf.searching)
			return;
		if (![[strongSelf trimmedQuery] isEqualToString:query])
			return;
		strongSelf.searchFailed = (sets == nil);
		strongSelf.sets = [NSMutableArray arrayWithArray:(sets)];
		[strongSelf refreshScreen];
	};

	if ([self isMaskPage])
		[TGStickerCatalogService searchInstalledMaskStickerSets:query limit:kSearchLimit
											   completion:done];
	else if (self.page == TGStickersPageRoot)
		[TGStickerCatalogService searchInstalledStickerSets:query limit:kSearchLimit
										   completion:done];
	else if (self.page == TGStickersPageTrending)
		[TGStickerCatalogService searchStickerSets:query completion:done];
	else
		[TGStickerCatalogService searchEmojiStickerSets:query completion:done];
}

#pragma mark - navigation

- (void)openPage:(TGStickersPage)page {
	TGStickersViewController *next = [[TGStickersViewController alloc] initWithPage:page];
	[self.navigationController pushViewController:next animated:YES];
}

- (void)openOwnedSets {
	[self.navigationController pushViewController:[[TGOwnedStickerSetsViewController alloc] init] animated:YES];
}

- (void)openEmojiKeywords {
	[self.navigationController pushViewController:[[TGStickerEmojiKeywordsViewController alloc] init] animated:YES];
}

- (void)openSet:(TDStickerSetInfo *)set {
	TGStickersViewController *next = [[TGStickersViewController alloc] initWithPage:TGStickersPageSet];
	next.setInfo = set;
	next.setId = set.identifier;

	if ([self isTrendingPage] || [self isArchivePage]) {
		__weak typeof(self) weakSelf = self;
		next.setStateChanged = ^(BOOL installed) {
			__strong typeof(weakSelf) strongSelf = weakSelf;
			if (!strongSelf)
				return;
			[strongSelf previewedSet:set becameInstalled:installed];
		};
	}
	[self.navigationController pushViewController:next animated:YES];
}

- (void)previewedSet:(TDStickerSetInfo *)set becameInstalled:(BOOL)installed {
	NSInteger index = [self.sets indexOfObject:set];
	if (index == NSNotFound)
		return;
	if ([self isArchivePage]) {
		if (installed)
			[self removeArchivedRow:index];
		return;
	}
	[self reload];
}

@end
