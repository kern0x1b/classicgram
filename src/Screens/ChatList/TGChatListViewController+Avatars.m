#import "TDLib.h"
#import "TGNotificationCatalog.h"
#import "TGUnreadSummaryKey.h"
#import "TDError.h"
#import "TGStringTruncation.h"
#import "TGDateUtils.h"
#import "TGChatDateKind.h"
#import "TGClient+ChatManagement.h"
#import "TGChatListViewControllerInternal.h"
#import "TGAvatarArrivalCoalescer.h"
#import "TGActionSheetIndexBuilder.h"
#import "TGActionSheet.h"
#import "TGChatFolderLinkPreviewViewController.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "RootViewController.h"
#import "TGChatViewController.h"
#import "TGClient+ChatList.h"
#import "TGClient+Notifications.h"
#import "TGFlattenChatList.h"
#import "TGClient+Stories.h"
#import "TGStoryService.h"
#import "TGChatService.h"
#import "TGFriendlyError.h"
#import "TGClient+Files.h"
#import "TGClient+SecretChats.h"
#import "TGFileDownloadService.h"
#import "TGSettingsService.h"
#import "TGChatDerivation.h"
#import "TGFolderListViewController.h"
#import "TGStoryComposer.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGContactsViewController.h"
#import "TGPopupMenu.h"
#import "TGSnackbar.h"
#import "TGSearchViewController.h"
#import "TGSwipeGestureRecognizer.h"
#import "TGEmoji.h"
#import "TGActionsMenu.h"
#import "TGSavedMessagesViewController.h"
#import "TGPreferenceFlags.h"
#import "TGPreferences.h"
#import "UIView+SafeTint.h"
#import "TGDiskCache.h"
#import "TGImageDecode.h"
#import "AppDelegate.h"
#import <QuartzCore/QuartzCore.h>

#import "TGAlertView.h"
#import "TGChatListHelpers.h"
#import "TGChatCell.h"
#import "TGStoriesViewController.h"
#import "TGImageRender.h"
#import "TGContactsService.h"
@implementation TGChatListViewController (Avatars)

- (void)dropAvatarForKey:(NSString *)avatarKey {
	if (!avatarKey.length)
		return;
	[self.avatarCache.images removeObjectForKey:avatarKey];
	[self.avatarCache.requested removeObject:avatarKey];
	[self.avatarCache.failedOnce removeObject:avatarKey];
	if ([self.avatarCache.inFlight containsObject:avatarKey]) {
		[self.avatarCache.inFlight removeObject:avatarKey];
		NSNumber *fileId = [self avatarFileIdForKey:avatarKey];
		if ([fileId isKindOfClass:[NSNumber class]])
			[TGFileDownloadService cancelDownloadOfFile:[fileId longLongValue] onlyIfPending:NO];
	}
}

- (void)evictAvatarsOutsideRows:(NSInteger)margin {
	if ((!self.avatarCache.images.count && !self.avatarCache.minis.count) || self.searchResults)
		return;
	if (![self.tableView indexPathsForVisibleRows].count)
		return;
	NSSet *keep = [self avatarKeysWithinRows:margin];
	for (NSString *avatarKey in [self.avatarCache.images.allKeys copy]) {
		if ([keep containsObject:avatarKey])
			continue;
		[self dropAvatarForKey:avatarKey];
	}

	NSSet *keepMinis = [self minithumbnailKeysWithinRows:margin];
	for (NSString *encoded in [self.avatarCache.minis.allKeys copy]) {
		if ([keepMinis containsObject:encoded])
			continue;
		[self.avatarCache.minis removeObjectForKey:encoded];
	}
}

- (void)didReceiveMemoryWarning {
	[super didReceiveMemoryWarning];
	[self evictAvatarsOutsideRows:0];
}

- (NSSet *)avatarKeysWithinRows:(NSInteger)margin {
	NSMutableSet *wanted = [NSMutableSet set];
	for (TDChat *chat in [self chatsWithinRows:margin]) {
		NSString *avatarKey = TGAvatarKeyForChat(chat);
		if (avatarKey.length)
			[wanted addObject:avatarKey];
	}
	for (NSDictionary *poster in (self.storyPosters)) {
		NSString *avatarKey = TGAvatarKeyForPoster(poster);
		if (avatarKey.length)
			[wanted addObject:avatarKey];
	}
	return wanted;
}

- (NSSet *)minithumbnailKeysWithinRows:(NSInteger)margin {
	NSMutableSet *wanted = [NSMutableSet set];
	for (TDChat *chat in [self chatsWithinRows:margin]) {
		NSString *encoded = TGChatMinithumbnailBase64(chat);
		if ([encoded isKindOfClass:[NSString class]] && encoded.length)
			[wanted addObject:encoded];
	}
	return wanted;
}

- (NSSet *)avatarKeysWanted {
	return [self avatarKeysWithinRows:kAvatarPrefetchRows];
}

- (TDChat *)chatShownByCell:(TGChatCell *)cell {
	long long chatId = cell.chatId;
	if (!chatId)
		return nil;
	for (TDChat *c in [self visibleChats]) {
		if (c.identifier == chatId)
			return c;
	}
	return nil;
}

- (void)applyArrivedAvatars:(NSSet *)avatarKeys {
	BOOL shownInRows = NO;
	int64_t savedId = [TGSettingsService savedMessagesChatId];
	for (TDChat *c in [self visibleChats]) {
		if ([avatarKeys containsObject:(TGAvatarKeyForChat(c))] &&
			!TGChatIsSavedMessages(c, savedId)) {
			shownInRows = YES;
			break;
		}
	}
	BOOL storyPoster = NO;
	for (NSString *avatarKey in avatarKeys) {
		if ([self storyPostersUseAvatarKey:avatarKey]) {
			storyPoster = YES;
			break;
		}
	}
	if (shownInRows)
		[self refreshScreen];
	if (storyPoster)
		[self rebuildTableHeader];
}

- (void)applyArrivedAvatarForKey:(NSString *)avatarKey {
	if (!self.avatarArrivals) {
		__weak typeof(self) weakSelf = self;
		self.avatarArrivals = [[TGAvatarArrivalCoalescer alloc]
			initWithSchedule:^(dispatch_block_t block) {
				dispatch_async(dispatch_get_main_queue(), block);
			}
			flush:^(NSSet *avatarKeys) {
				[weakSelf applyArrivedAvatars:avatarKeys];
			}];
	}
	[self.avatarArrivals noteArrivalForKey:avatarKey];
}

- (UIImage *)blurredAvatarPlaceholderForChat:(TDChat *)chat {
	NSString *encoded = TGChatMinithumbnailBase64(chat);
	if (![encoded isKindOfClass:[NSString class]] || !encoded.length)
		return nil;
	id cached = self.avatarCache.minis[encoded];
	if (cached)
		return [cached isKindOfClass:[UIImage class]] ? cached : nil;
	[self warmAvatarPlaceholders];
	return nil;
}

- (void)refreshScreenAfterFrame {
	if (self.refreshAfterFrameScheduled)
		return;
	self.refreshAfterFrameScheduled = YES;
	__weak typeof(self) weakSelf = self;
	[CATransaction begin];
	[CATransaction setCompletionBlock:^{
		TGChatListViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.refreshAfterFrameScheduled = NO;
		[strongSelf refreshScreen];
	}];
	[CATransaction commit];
}

- (NSNumber *)avatarFileIdForKey:(NSString *)avatarKey {
	int64_t savedId = [TGSettingsService savedMessagesChatId];
	for (TDChat *c in [self visibleChats]) {
		if ([avatarKey isEqualToString:(TGAvatarKeyForChat(c))])
			return TGChatPhotoFileId(c, savedId);
	}
	for (NSDictionary *poster in (self.storyPosters)) {
		if ([avatarKey isEqualToString:(TGAvatarKeyForPoster(poster))])
			return poster[@"photoFileId"];
	}
	return nil;
}

- (void)avatarFailed:(NSString *)avatarKey {
	if (![self.avatarCache.requested containsObject:avatarKey])
		return;
	if ([self.avatarCache.failedOnce containsObject:avatarKey])
		return;
	[self.avatarCache.failedOnce addObject:avatarKey];
	[self.avatarCache.requested removeObject:avatarKey];
}

- (void)fetchMissingAvatars {
	self.lastAvatarSweep = [NSDate timeIntervalSinceReferenceDate];
	NSSet *wanted = [self avatarKeysWanted];

	for (NSString *avatarKey in [self.avatarCache.inFlight allObjects]) {
		if ([wanted containsObject:avatarKey])
			continue;
		[self.avatarCache.inFlight removeObject:avatarKey];
		[self.avatarCache.requested removeObject:avatarKey];
		NSNumber *fileId = [self avatarFileIdForKey:avatarKey];
		if ([fileId isKindOfClass:[NSNumber class]])
			[TGFileDownloadService cancelDownloadOfFile:[fileId longLongValue] onlyIfPending:NO];
	}

	for (NSString *avatarKey in wanted) {
		if (self.avatarCache.images[avatarKey] || [self.avatarCache.requested containsObject:avatarKey])
			continue;
		[self startAvatarLoadForKey:avatarKey];
	}

	[self evictAvatarsOutsideRows:kAvatarRetainRows];
}

- (void)fetchMissingAvatarsThrottled {
	NSTimeInterval now = [NSDate timeIntervalSinceReferenceDate];
	if (now - self.lastAvatarSweep < 0.15)
		return;
	[self fetchMissingAvatars];
}

- (void)warmAvatarPlaceholders {
	NSMutableArray *pending = [NSMutableArray array];
	for (TDChat *c in [self visibleChats]) {
		NSString *encoded = TGChatMinithumbnailBase64(c);
		if (![encoded isKindOfClass:[NSString class]] || !encoded.length)
			continue;
		if (self.avatarCache.minis[encoded])
			continue;
		self.avatarCache.minis[encoded] = [NSNull null];
		[pending addObject:encoded];
	}
	if (!pending.count)
		return;

	__weak typeof(self) weakSelf = self;
	dispatch_async(TGImageDecodeQueue(), ^{
		NSMutableDictionary *decoded = [NSMutableDictionary dictionary];
		@autoreleasepool {
			for (NSString *encoded in pending) {
				NSData *bytes = [TGFileDownloadService minithumbnailData:@{@"data" : encoded}];
				UIImage *image = bytes.length
					? [TGChatListAvatarCache roundedMiniAvatarImage:[UIImage imageWithData:bytes]]
					: nil;
				if (image)
					decoded[encoded] = image;
			}
		}
		if (!decoded.count)
			return;
		dispatch_async(dispatch_get_main_queue(), ^{
			TGChatListViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			[strongSelf.avatarCache.minis addEntriesFromDictionary:decoded];
			[strongSelf refreshScreenAfterFrame];
		});
	});
}

- (void)startAvatarLoadForKey:(NSString *)avatarKey {
	[self.avatarCache.requested addObject:avatarKey];
	[self.avatarCache.inFlight addObject:avatarKey];

	NSString *key = [TGChatListAvatarCache diskKeyForAvatarKey:avatarKey];
	__weak typeof(self) weakSelf = self;
	dispatch_async(TGImageDecodeQueue(), ^{
		UIImage *cached = [TGChatListAvatarCache roundedAvatarImage:
			[TGDiskCache imageForKey:key scale:[TGChatListAvatarCache displayScale]]];
		dispatch_async(dispatch_get_main_queue(), ^{
			TGChatListViewController *strongSelf = weakSelf;
			if (!strongSelf || ![strongSelf.avatarCache.requested containsObject:avatarKey])
				return;
			if (!cached) {
				[strongSelf downloadAvatarForKey:avatarKey];
				return;
			}
			[strongSelf.avatarCache.inFlight removeObject:avatarKey];
			[strongSelf.avatarCache.failedOnce removeObject:avatarKey];
			strongSelf.avatarCache.images[avatarKey] = cached;
			[strongSelf applyArrivedAvatarForKey:avatarKey];
		});
	});
}

- (void)loadCachedAvatarsForFirstFrame {
	if (self.avatarCache.warmedFirstFrame)
		return;
	self.avatarCache.warmedFirstFrame = YES;
	NSArray *rows = [self visibleChats];
	NSInteger limit = MIN(rows.count, (NSUInteger)(kAvatarPrefetchRows + 4));
	NSMutableSet *pending = [NSMutableSet set];
	for (NSInteger i = 0; i < limit; i++) {
		NSString *avatarKey = TGAvatarKeyForChat(rows[i]);
		if (!avatarKey.length || self.avatarCache.images[avatarKey])
			continue;
		UIImage *prepared = nil;
		TGChatListFirstAvatarLookup result = [TGChatListAvatarCache firstFrameImage:&prepared forAvatarKey:avatarKey];
		if (result == TGChatListFirstAvatarLookupNone)
			continue;
		[self.avatarCache.requested addObject:avatarKey];
		if (result == TGChatListFirstAvatarLookupPending) {
			[pending addObject:avatarKey];
			continue;
		}
		self.avatarCache.images[avatarKey] = prepared;
	}
	if (!pending.count)
		return;
	__weak typeof(self) weakSelf = self;
	[TGChatListAvatarCache runWhenFirstFramePrefetched:^{
		[weakSelf applyPrefetchedAvatars:pending];
	}];
}

- (void)applyPrefetchedAvatars:(NSSet *)avatarKeys {
	BOOL missed = NO;
	for (NSString *avatarKey in avatarKeys) {
		UIImage *prepared = nil;
		if ([TGChatListAvatarCache firstFrameImage:&prepared forAvatarKey:avatarKey] == TGChatListFirstAvatarLookupReady) {
			if (self.avatarCache.images[avatarKey])
				continue;
			self.avatarCache.images[avatarKey] = prepared;
			[self applyArrivedAvatarForKey:avatarKey];
		} else if ([self.avatarCache.requested containsObject:avatarKey]) {
			[self.avatarCache.requested removeObject:avatarKey];
			missed = YES;
		}
	}
	if (missed)
		[self fetchMissingAvatars];
}

- (void)downloadAvatarForKey:(NSString *)avatarKey {
	NSNumber *fileId = [self avatarFileIdForKey:avatarKey];
	if (![fileId isKindOfClass:[NSNumber class]]) {
		[self.avatarCache.inFlight removeObject:avatarKey];
		[self.avatarCache.requested removeObject:avatarKey];
		return;
	}

	NSString *key = [TGChatListAvatarCache diskKeyForAvatarKey:avatarKey];
	__weak typeof(self) weakSelf = self;
	[TGFileDownloadService downloadFile:[fileId longLongValue] completion:^(NSString *reply) {
		TGChatListViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf.avatarCache.inFlight removeObject:avatarKey];

		NSString *path = TGReplyString(reply);
		if (!path.length) {
			[strongSelf avatarFailed:avatarKey];
			return;
		}

		dispatch_async(TGImageDecodeQueue(), ^{
			UIImage *img = nil;
			@autoreleasepool {
				img = TGDecodeSquareThumbnail(path, kAvatar);
			}
			if (img && key.length)
				[TGDiskCache storeImage:img forKey:key];
			img = [TGChatListAvatarCache roundedAvatarImage:img];
			dispatch_async(dispatch_get_main_queue(), ^{
				TGChatListViewController *innerSelf = weakSelf;
				if (!innerSelf)
					return;
				if (!img) {
					[innerSelf avatarFailed:avatarKey];
					return;
				}
				[innerSelf.avatarCache.failedOnce removeObject:avatarKey];
				innerSelf.avatarCache.images[avatarKey] = img;
				[innerSelf applyArrivedAvatarForKey:avatarKey];
			});
		});
	}];
}
@end
