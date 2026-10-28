#import "TGClient+Messages.h"
#import "TGStickersViewController.h"
#import "TGStickersViewControllerInternal.h"
#import "TGClient+Stickers.h"
#import "TGStrings.h"
#import "TGActionSheet.h"
#import "TGAlertView.h"
#import "TGSnackbar.h"
#import "TGOwnedStickerSetsViewController.h"
#import "TGStickerSetEditorViewController.h"
#import "TGStickerEmojiKeywordsViewController.h"
#import "TGStickerFavouriteAction.h"
#import "TGForwardPicker.h"
#import "TGFriendlyError.h"
#import "TDError.h"

static NSInteger TGStickersIndexOfSet(NSArray *sets, long long identifier) {
	NSInteger index = 0;
	for (NSDictionary *set in sets) {
		if ([set[@"id"] longLongValue] == identifier)
			return index;
		index++;
	}
	return NSNotFound;
}

@implementation TGStickersViewController (Actions)

#pragma mark - action sheets

- (void)presentSheetWithTitle:(NSString *)title actions:(NSArray *)actions {
	__weak typeof(self) weakSelf = self;
	void (^actionBlock)(id, NSString *) = ^(__unused id target, NSString *action) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.currentActionSheet = nil;
		[strongSelf performAction:action];
	};
	self.currentActionSheet = [[TGActionSheet alloc] initWithTitle:title actions:actions actionBlock:actionBlock target:self];

	UIView *host = self.navigationController.view ?: self.view;
	[self.currentActionSheet tg_showFromRect:CGRectMake(CGRectGetMidX(host.bounds), CGRectGetMidY(host.bounds), 1, 1)
									  inView:host];
}

- (void)performAction:(NSString *)action {
	NSDictionary *set = self.actionSheetSet;
	self.actionSheetSet = nil;

	if ([action isEqualToString:@"archiveSet"] && set)
		[self archiveSet:set];
	else if ([action isEqualToString:@"restoreSet"] && set)
		[self restoreArchivedSet:set];
	else if ([action isEqualToString:@"removeSet"] && set)
		[self uninstallSet:set];
	else if ([action isEqualToString:@"clearRecent"])
		[self clearRecent];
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
		[self copyLinkForSet:set];
	else if ([action isEqualToString:@"shareSet"] && set)
		[self shareLinkForSet:set];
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

- (void)copyLinkForSet:(NSDictionary *)set {
	int64_t identifier = [set[@"id"] longLongValue];
	if (identifier == 0)
		return;
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] stickerSetNameForId:identifier completion:^(NSString *name, TDError *error) {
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

- (void)shareLinkForSet:(NSDictionary *)set {
	int64_t identifier = [set[@"id"] longLongValue];
	if (identifier == 0)
		return;
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] stickerSetNameForId:identifier completion:^(NSString *name, TDError *error) {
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
			for (NSNumber *chatId in chatIds) {
				if ([chatId longLongValue] != 0)
					[[TGClient shared] sendText:link toChat:[chatId longLongValue]];
			}
			[innerSelf dismissViewControllerAnimated:YES completion:nil];
		};
		UINavigationController *navigation =
			[[UINavigationController alloc] initWithRootViewController:picker];
		[strongSelf presentViewController:navigation animated:YES completion:nil];
	}];
}

- (void)setCurrentStickerFavourite:(BOOL)favourite {
	NSDictionary *sticker = self.actionSheetSticker;
	self.actionSheetSticker = nil;
	long long fileId = [sticker[@"fileId"] longLongValue];
	if (fileId == 0)
		return;

	if (!favourite) {
		__weak typeof(self) weakSelf = self;
		[[TGClient shared] removeFavoriteStickerWithFileId:fileId completion:^(TDError *error) {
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
	[[TGClient shared] addFavoriteStickerWithFileId:fileId completion:^(TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf showAlertWithTitle:TGStr_Stickers_Favorites()
							   message:!error ? TGStr_Conversation_StickerAddedToFavorites()
										  : TGStr_Stickers_CouldNotAddToFavorites()];
	}];
}

- (void)removeCurrentRecent {
	NSDictionary *sticker = self.actionSheetSticker;
	self.actionSheetSticker = nil;
	if (!sticker)
		return;
	[[TGClient shared] removeRecentStickerWithFileId:[sticker[@"fileId"] longLongValue]];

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
	[[NSUserDefaults standardUserDefaults] setInteger:mode forKey:TGStickerSuggestModeKey];
	[[NSUserDefaults standardUserDefaults] synchronize];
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
	[self presentSheetWithTitle:TGStr_Stickers_SuggestStickers() actions:actions];
}

- (void)largeEmojiChanged:(BOOL)on {
	[[NSUserDefaults standardUserDefaults] setBool:on forKey:TGStickerLargeEmojiKey];
	[[NSUserDefaults standardUserDefaults] synchronize];
}

- (void)loopAnimatedChanged:(BOOL)on {
	[[NSUserDefaults standardUserDefaults] setBool:on forKey:TGStickerLoopAnimatedKey];
	[[NSUserDefaults standardUserDefaults] synchronize];
}

- (void)presentSetSheetAtIndex:(NSInteger)index {
	if (index >= (NSInteger)self.sets.count)
		return;
	NSDictionary *set = self.sets[index];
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
		[self presentSheetWithTitle:set[@"title"] actions:archivedActions];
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
	[self presentSheetWithTitle:set[@"title"] actions:actions];
}

- (void)presentTileSheetForFileId:(long long)fileId {
	NSDictionary *sticker = nil;
	for (NSDictionary *candidate in self.stickers) {
		if ([candidate[@"fileId"] longLongValue] == fileId) {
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
		[self presentSheetWithTitle:nil actions:@[ unfavourite, cancel ]];
		return;
	}

	BOOL recent = ((NSInteger)self.page == kStickersPageRecent);
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] isStickerFavoriteWithFileId:fileId completion:^(BOOL favourite, TDError *error) {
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
		[strongSelf presentSheetWithTitle:sticker[@"emoji"] actions:actions];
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
	[self presentSheetWithTitle:nil actions:actions];
}

#pragma mark - acts

- (void)archiveSet:(NSDictionary *)set {
	NSInteger index = [self.sets indexOfObject:set];
	if (index == NSNotFound)
		return;
	[self.sets removeObjectAtIndex:index];
	[self refreshScreen];
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] archiveStickerSet:[set[@"id"] longLongValue] completion:^(TDError *error) {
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
		[TGSnackbar showInView:strongSelf.view
						  text:TGStr_Stickers_CouldNotArchiveSet()
					   seconds:2
					  onCommit:nil];
	}];
	self.archivedCount++;
	[self refreshScreen];
}

- (void)uninstallSet:(NSDictionary *)set {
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
	[[TGClient shared] uninstallStickerSet:[set[@"id"] longLongValue] completion:^(TDError *error) {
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
		[TGSnackbar showInView:strongSelf.view
						  text:TGStr_Stickers_CouldNotUninstallSet()
					   seconds:2
					  onCommit:nil];
	}];
}

- (void)installSet:(NSDictionary *)set {
	long long identifier = [set[@"id"] longLongValue];
	if ([self.pendingInstallIds containsObject:@(identifier)])
		return;
	[self.pendingInstallIds addObject:@(identifier)];
	[self refreshScreen];

	__weak typeof(self) weakSelf = self;
	[[TGClient shared] installStickerSet:identifier completion:^(TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf.pendingInstallIds removeObject:@(identifier)];
		if (error) {
			[TGSnackbar showInView:strongSelf.view
							  text:TGStr_Stickers_CouldNotInstallSet()
						   seconds:2
						  onCommit:nil];
			[strongSelf refreshScreen];
			return;
		}
		[strongSelf checkAutoArchivedSets];
		NSInteger row = TGStickersIndexOfSet(strongSelf.sets, identifier);
		if (row == NSNotFound) {
			[strongSelf refreshScreen];
			return;
		}
		if ([strongSelf isArchivePage]) {
			[strongSelf removeArchivedRow:row];
			return;
		}
		NSMutableDictionary *updated = [NSMutableDictionary dictionaryWithDictionary:strongSelf.sets[row]];
		updated[@"installed"] = @YES;
		updated[@"archived"] = @NO;
		strongSelf.sets[row] = updated;
		[strongSelf refreshScreen];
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

- (void)restoreArchivedSet:(NSDictionary *)set {
	[self installSet:set];
}

- (void)applyCurrentSetInstalled:(BOOL)installed {
	self.installedHere = installed;
	NSMutableDictionary *updated = [NSMutableDictionary dictionaryWithDictionary:self.set];
	updated[@"installed"] = installed ? @YES : @NO;
	if (installed)
		updated[@"archived"] = @NO;
	self.set = updated;
	[self refreshScreen];
	if (self.setStateChanged)
		self.setStateChanged(installed);
}

- (void)toggleCurrentSet {
	int64_t identifier = self.setId ?: [self.set[@"id"] longLongValue];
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
			[strongSelf checkAutoArchivedSets];
		[strongSelf refreshScreen];
	};

	if (installed)
		[[TGClient shared] uninstallStickerSet:identifier completion:done];
	else
		[[TGClient shared] installStickerSet:identifier completion:done];
}

- (void)shareCurrentSet {
	if (self.set)
		[self shareLinkForSet:self.set];
}

- (void)editCurrentSet {
	if (!self.set)
		return;
	TGStickerSetEditorViewController *editor = [[TGStickerSetEditorViewController alloc] init];
	editor.userId = [[TGClient shared].me[@"id"] longLongValue];
	editor.set = self.set;
	[self.navigationController pushViewController:editor animated:YES];
}

- (void)clearRecent {
	[[TGClient shared] clearRecentStickers];

	self.stickers = [NSMutableArray array];
	self.recentCount = 0;
	[self refreshScreen];
}

- (void)removeCurrentFavourite {
	NSDictionary *sticker = self.actionSheetSticker;
	self.actionSheetSticker = nil;
	if (!sticker)
		return;
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] removeFavoriteStickerWithFileId:[sticker[@"fileId"] longLongValue] completion:^(TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf || !error)
			return;
		[TGSnackbar showInView:strongSelf.view
						  text:TGStr_Stickers_CouldNotRemoveFromFavorites()
					   seconds:2
					  onCommit:nil];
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
	[self setEditing:!self.editing animated:YES];
}

- (void)moveSetFromIndex:(NSInteger)from toIndex:(NSInteger)to {
	if (from >= (NSInteger)self.sets.count)
		return;
	NSDictionary *moved = self.sets[from];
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
	for (NSDictionary *set in self.sets)
		if (set[@"id"])
			[ids addObject:set[@"id"]];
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
		[[TGClient shared] reorderInstalledMaskStickerSets:ids completion:done];
	else if ([self isEmojiListPage])
		[[TGClient shared] reorderInstalledEmojiStickerSets:ids completion:done];
	else
		[[TGClient shared] reorderInstalledStickerSets:ids completion:done];
}

#pragma mark - search

- (NSString *)trimmedQuery {
	return [self.searchText stringByTrimmingCharactersInSet:
			[NSCharacterSet whitespaceAndNewlineCharacterSet]];
}

- (void)endSearch {
	[NSObject cancelPreviousPerformRequestsWithTarget:self
											 selector:@selector(runSearch)
											   object:nil];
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
	self.searchText = text ?: @"";
	[NSObject cancelPreviousPerformRequestsWithTarget:self
											 selector:@selector(runSearch)
											   object:nil];
	if ([self trimmedQuery].length == 0) {
		[self endSearch];
		return;
	}
	[self performSelector:@selector(runSearch) withObject:nil afterDelay:0.3];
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
		strongSelf.sets = [NSMutableArray arrayWithArray:(sets ?: @[])];
		[strongSelf refreshScreen];
	};

	if ([self isMaskPage])
		[[TGClient shared] searchInstalledMaskStickerSets:query limit:kSearchLimit
											   completion:done];
	else if (self.page == TGStickersPageRoot)
		[[TGClient shared] searchInstalledStickerSets:query limit:kSearchLimit
										   completion:done];
	else if (self.page == TGStickersPageTrending)
		[[TGClient shared] searchStickerSets:query completion:done];
	else
		[[TGClient shared] searchEmojiStickerSets:query completion:done];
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

- (void)openSet:(NSDictionary *)set {
	TGStickersViewController *next = [[TGStickersViewController alloc] initWithPage:TGStickersPageSet];
	next.set = set;
	next.setId = [set[@"id"] longLongValue];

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

- (void)previewedSet:(NSDictionary *)set becameInstalled:(BOOL)installed {
	NSInteger index = [self.sets indexOfObject:set];
	if (index == NSNotFound)
		return;
	if ([self isArchivePage]) {
		if (installed)
			[self removeArchivedRow:index];
		return;
	}
	NSMutableDictionary *updated = [NSMutableDictionary dictionaryWithDictionary:set];
	updated[@"installed"] = installed ? @YES : @NO;
	updated[@"archived"] = @NO;
	self.sets[index] = updated;
	[self refreshScreen];
}

@end
