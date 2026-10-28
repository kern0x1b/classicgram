#import "TGArchivedCount.h"
#import "TGStickersViewController.h"
#import "TGClient+Files.h"
#import "TGStickersViewControllerInternal.h"
#import "TGClient+Stickers.h"
#import "TDError.h"
#import "TGHexColour.h"
#import "TGIcons.h"
#import "TGStrings.h"
#import "TGStringTruncation.h"
#import "UIImage+WebP.h"
#import "TGStickerThumbnailCache.h"
#import "TGStickerCoverSource.h"

@implementation TGStickersViewController (Loading)

#pragma mark - loading

- (void)reload {
	if (self.searching)
		return;
	if ([self isMaskPage]) {
		[self reloadMasks];
		return;
	}
	if ([self isEmojiListPage]) {
		[self reloadEmojiSets];
		return;
	}
	if ([self isTrendingPage]) {
		[self reloadTrending];
		return;
	}
	if ([self isArchivePage]) {
		[self reloadArchived];
		return;
	}
	if ((NSInteger)self.page == kStickersPageRecent) {
		[self reloadRecent];
		return;
	}
	if ((NSInteger)self.page == kStickersPagePremium) {
		[self reloadPremium];
		return;
	}
	if ((NSInteger)self.page == kStickersPageGreeting) {
		[self reloadGreeting];
		return;
	}
	switch (self.page) {
		case TGStickersPageFavourites:
			[self reloadFavourites];
			break;
		case TGStickersPageSet:
			[self reloadSet];
			break;
		default:
			[self reloadRoot];
			break;
	}
}

- (void)fetchArchivedFromSetId:(int64_t)offsetSetId
					completion:(void (^)(NSArray *sets, NSInteger totalCount, TDError *error))completion {
	TGClient *client = [TGClient shared];
	if ((NSInteger)self.page == kStickersPageEmojiArchived)
		[client archivedEmojiStickerSetsFromSetId:offsetSetId limit:kArchivedPageSize completion:completion];
	else if ((NSInteger)self.page == kStickersPageMasksArchived)
		[client archivedMaskStickerSetsFromSetId:offsetSetId limit:kArchivedPageSize completion:completion];
	else
		[client archivedStickerSetsFromSetId:offsetSetId limit:kArchivedPageSize completion:completion];
}

- (void)fetchTrendingFromOffset:(NSInteger)offset
					 completion:(void (^)(NSArray *sets, NSInteger totalCount, TDError *error))completion {
	TGClient *client = [TGClient shared];
	if ((NSInteger)self.page == kStickersPageEmojiTrending)
		[client trendingEmojiStickerSetsWithOffset:offset limit:kTrendingPageSize completion:completion];
	else
		[client trendingStickerSetsWithOffset:offset limit:kTrendingPageSize completion:completion];
}

- (void)reloadEmojiSets {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] installedEmojiStickerSetsWithCompletion:^(NSArray *sets) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		if (sets)
			strongSelf.sets = [NSMutableArray arrayWithArray:sets];
		strongSelf.emojiSetCount = (NSInteger)strongSelf.sets.count;
		[strongSelf refreshScreen];
	}];

	[[TGClient shared] archivedEmojiStickerSetsFromSetId:0 limit:kArchivedPageSize completion:^(NSArray *sets, NSInteger total, __unused TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf || !sets)
			return;
		strongSelf.archivedCount = TGArchivedCount(total, sets.count, kArchivedPageSize);
		[strongSelf refreshScreen];
	}];

	[[TGClient shared] trendingEmojiStickerSetsWithOffset:0 limit:kTrendingPageSize completion:^(NSArray *sets, NSInteger total, __unused TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf || !sets)
			return;
		strongSelf.subpageTrendingCount = total > 0 ? total : (NSInteger)sets.count;
		[strongSelf refreshScreen];
	}];
}

- (void)reloadRecent {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] recentStickersAttached:NO completion:^(NSArray *stickers) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		if (stickers) {
			strongSelf.stickers = stickers;
			strongSelf.recentCount = (NSInteger)stickers.count;
		}
		[strongSelf refreshScreen];
	}];
}

- (void)reloadPremium {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] premiumStickersWithLimit:kPremiumLimit completion:^(NSArray *stickers) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		if (stickers)
			strongSelf.stickers = stickers;
		[strongSelf refreshScreen];
	}];
}

- (void)reloadGreeting {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] greetingStickersWithCompletion:^(NSArray *stickers) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		if (stickers)
			strongSelf.stickers = stickers;
		[strongSelf refreshScreen];
	}];
}

- (void)reloadRoot {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] installedStickerSetsWithCompletion:^(NSArray *sets) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		if (sets)
			strongSelf.sets = [NSMutableArray arrayWithArray:sets];
		[strongSelf refreshScreen];
	}];

	[[TGClient shared] favoriteStickersWithCompletion:^(NSArray *stickers) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf || !stickers)
			return;
		strongSelf.favouriteCount = (NSInteger)stickers.count;
		[strongSelf refreshScreen];
	}];

	[[TGClient shared] archivedStickerSetsFromSetId:0 limit:kArchivedPageSize
										 completion:^(NSArray *sets, NSInteger total, __unused TDError *error) {
											 __strong typeof(weakSelf) strongSelf = weakSelf;
											 if (!strongSelf || !sets)
												 return;
											 strongSelf.archivedCount = TGArchivedCount(total, sets.count, kArchivedPageSize);
											 [strongSelf refreshScreen];
										 }];

	[[TGClient shared] trendingStickerSetsWithOffset:0 limit:kTrendingPageSize completion:^(NSArray *sets, NSInteger total, __unused TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf || !sets)
			return;
		NSInteger unseen = 0;
		for (NSDictionary *set in sets)
			if (![set[@"viewed"] boolValue])
				unseen++;
		strongSelf.trendingNewCount = unseen;
		[strongSelf refreshScreen];
	}];

	[[TGClient shared] installedMaskStickerSetsWithCompletion:^(NSArray *sets) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf || !sets)
			return;
		NSInteger count = (NSInteger)sets.count;
		if (count == strongSelf.maskCount)
			return;
		strongSelf.maskCount = count;
		if (!strongSelf.loaded || strongSelf.editing)
			return;
		[strongSelf refreshScreen];
	}];

	[[TGClient shared] recentStickersAttached:NO completion:^(NSArray *stickers) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf || !stickers)
			return;
		strongSelf.recentCount = (NSInteger)stickers.count;
		[strongSelf refreshScreen];
	}];

	[[TGClient shared] installedEmojiStickerSetsWithCompletion:^(NSArray *sets) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf || !sets)
			return;
		strongSelf.emojiSetCount = (NSInteger)sets.count;
		[strongSelf refreshScreen];
	}];

	if (![[NSUserDefaults standardUserDefaults] objectForKey:TGStickerSuggestModeKey]) {
		[[NSUserDefaults standardUserDefaults] setInteger:TGStickerSuggestModeAll
													forKey:TGStickerSuggestModeKey];
		[[NSUserDefaults standardUserDefaults] synchronize];
		[self refreshScreen];
	}
}

- (void)reloadMasks {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] installedMaskStickerSetsWithCompletion:^(NSArray *sets) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		if (sets)
			strongSelf.sets = [NSMutableArray arrayWithArray:sets];
		strongSelf.maskCount = (NSInteger)strongSelf.sets.count;
		[strongSelf refreshScreen];
	}];

	[[TGClient shared] archivedMaskStickerSetsFromSetId:0 limit:kArchivedPageSize completion:^(NSArray *sets, NSInteger total, __unused TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf || !sets)
			return;
		strongSelf.archivedCount = TGArchivedCount(total, sets.count, kArchivedPageSize);
		[strongSelf refreshScreen];
	}];
}

- (void)reloadTrending {
	__weak typeof(self) weakSelf = self;
	[self fetchTrendingFromOffset:0 completion:^(NSArray *sets, NSInteger total, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		if (error) {
			[strongSelf refreshScreen];
			return;
		}
		strongSelf.totalRemote = total;
		strongSelf.sets = [NSMutableArray arrayWithArray:sets];
		strongSelf.trendingOffset = (NSInteger)sets.count;
		strongSelf.exhausted = total > 0 ? (strongSelf.trendingOffset >= total)
										  : (sets.count == 0);
		[strongSelf refreshScreen];
		[strongSelf markShownSetsViewed];
	}];
}

- (void)loadMoreTrending {
	if (self.searching)
		return;
	if (self.loadingMore || self.exhausted || self.sets.count == 0)
		return;
	self.loadingMore = YES;

	__weak typeof(self) weakSelf = self;
	[self fetchTrendingFromOffset:self.trendingOffset
					   completion:^(NSArray *sets, NSInteger total, TDError *error) {
						   __strong typeof(weakSelf) strongSelf = weakSelf;
						   if (!strongSelf)
							   return;
						   strongSelf.loadingMore = NO;
						   if (error) {
							   [strongSelf refreshScreen];
							   return;
						   }
						   if (total > 0)
							   strongSelf.totalRemote = total;
						   if (sets.count == 0) {
							   strongSelf.exhausted = YES;
							   [strongSelf refreshScreen];
							   return;
						   }

						   NSMutableSet *known = [NSMutableSet set];
						   for (NSDictionary *existing in strongSelf.sets)
							   if (existing[@"id"])
								   [known addObject:existing[@"id"]];
						   NSMutableArray *fresh = [NSMutableArray array];
						   for (NSDictionary *set in sets)
							   if (!set[@"id"] || ![known containsObject:set[@"id"]])
								   [fresh addObject:set];

						   strongSelf.trendingOffset += (NSInteger)sets.count;
						   strongSelf.exhausted = total > 0 ? (strongSelf.trendingOffset >= total) : NO;
						   if (fresh.count == 0) {
							   [strongSelf loadMoreTrending];
							   return;
						   }
						   [strongSelf.sets addObjectsFromArray:fresh];
						   [strongSelf refreshScreen];
						   [strongSelf markSetsViewed:fresh];
					   }];
}

- (void)markShownSetsViewed {
	[self markSetsViewed:self.sets];
}

- (void)markSetsViewed:(NSArray *)sets {
	NSMutableArray *ids = [NSMutableArray array];
	for (NSDictionary *set in sets)
		if (![set[@"viewed"] boolValue] && set[@"id"])
			[ids addObject:set[@"id"]];
	if (ids.count)
		[[TGClient shared] markTrendingStickerSetsViewed:ids];
}

- (void)reloadArchived {
	__weak typeof(self) weakSelf = self;
	[self fetchArchivedFromSetId:0 completion:^(NSArray *sets, NSInteger total, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		if (error) {
			[strongSelf refreshScreen];
			return;
		}
		strongSelf.totalRemote = total;
		strongSelf.sets = [NSMutableArray arrayWithArray:sets];
		strongSelf.exhausted = ((NSInteger)sets.count < kArchivedPageSize);
		if (strongSelf.sets.count == 0) {
			[strongSelf.navigationController popViewControllerAnimated:YES];
			return;
		}
		[strongSelf refreshScreen];
	}];
}

- (void)loadMoreArchived {
	if (self.searching)
		return;
	if (self.loadingMore || self.exhausted || self.sets.count == 0)
		return;
	self.loadingMore = YES;
	int64_t last = [[self.sets lastObject][@"id"] longLongValue];

	__weak typeof(self) weakSelf = self;
	[self fetchArchivedFromSetId:last completion:^(NSArray *sets, NSInteger total, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loadingMore = NO;
		if (error) {
			[strongSelf refreshScreen];
			return;
		}
		strongSelf.totalRemote = total;
		if (sets.count == 0) {
			strongSelf.exhausted = YES;
			[strongSelf refreshScreen];
			return;
		}
		strongSelf.exhausted = ((NSInteger)sets.count < kArchivedPageSize);
		[strongSelf.sets addObjectsFromArray:sets];
		[strongSelf refreshScreen];
	}];
}

- (void)reloadFavourites {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] favoriteStickersWithCompletion:^(NSArray *stickers) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		if (stickers)
			strongSelf.stickers = stickers;
		[strongSelf refreshScreen];
	}];
}

- (void)reloadSet {
	int64_t identifier = self.setId ?: [self.set[@"id"] longLongValue];
	if (identifier == 0) {
		self.loaded = YES;
		[self refreshScreen];
		return;
	}

	__weak typeof(self) weakSelf = self;
	[[TGClient shared] stickerSetWithId:identifier completion:^(NSDictionary *set) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		if (!set) {
			[strongSelf refreshScreen];
			return;
		}
		NSMutableDictionary *merged = [NSMutableDictionary dictionaryWithDictionary:set];
		if (strongSelf.installedHere)
			merged[@"installed"] = @YES;
		strongSelf.set = merged;
		strongSelf.stickers = set[@"stickers"];
		[strongSelf refreshScreen];
	}];
}

#pragma mark - images

- (void)flushCovers {
	[self.covers removeAllObjects];
	[self.coverOrder removeAllObjects];
	self.coverBytes = 0;
}

- (NSUInteger)byteCostOfImage:(UIImage *)image {
	CGImageRef bitmap = image.CGImage;
	if (!bitmap)
		return 4096;
	return CGImageGetWidth(bitmap) * CGImageGetHeight(bitmap) * 4;
}

- (void)storeCover:(UIImage *)image forKey:(NSString *)key {
	if (!image || !key)
		return;

	UIImage *existing = self.covers[key];
	if (existing) {
		self.coverBytes -= MIN(self.coverBytes, [self byteCostOfImage:existing]);
		[self.coverOrder removeObject:key];
	}

	self.covers[key] = image;
	[self.coverOrder addObject:key];
	self.coverBytes += [self byteCostOfImage:image];

	while (self.coverOrder.count > 1 &&
		(self.coverBytes > kCoverCacheByteLimit ||
			self.covers.count > kCoverCacheLimit)) {
		NSString *oldest = self.coverOrder[0];
		UIImage *evicted = self.covers[oldest];
		self.coverBytes -= MIN(self.coverBytes, [self byteCostOfImage:evicted]);
		[self.covers removeObjectForKey:oldest];
		[self.coverOrder removeObjectAtIndex:0];
	}
}

- (UIImage *)scale:(UIImage *)image toSide:(CGFloat)side {
	if (!image)
		return nil;
	CGFloat scale = [UIScreen mainScreen].scale;
	CGFloat width = image.size.width;
	CGFloat height = image.size.height;
	if (width <= 0 || height <= 0)
		return nil;
	CGFloat factor = MIN(side / width, side / height);
	CGSize target = CGSizeMake(floor(width * factor), floor(height * factor));
	if (target.width < 1 || target.height < 1)
		return nil;

	UIGraphicsBeginImageContextWithOptions(target, NO, scale);
	[image drawInRect:CGRectMake(0, 0, target.width, target.height)];
	UIImage *result = UIGraphicsGetImageFromCurrentImageContext();
	UIGraphicsEndImageContext();
	return result;
}

- (void)coverLoaded {
	if (self.coverRedrawScheduled)
		return;
	self.coverRedrawScheduled = YES;
	__weak typeof(self) weakSelf = self;
	dispatch_async(dispatch_get_main_queue(), ^{
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.coverRedrawScheduled = NO;
		[strongSelf refreshScreen];
	});
}

- (UIImage *)imageForFileId:(long long)fileId side:(CGFloat)side {
	if (fileId == 0)
		return nil;
	NSString *key = TGStickersCacheKey(fileId, side);
	UIImage *cached = self.covers[key];
	if (cached)
		return cached;
	if ([self.coversInFlight containsObject:key])
		return nil;
	[self.coversInFlight addObject:key];

	__weak typeof(self) weakSelf = self;
	[[TGClient shared] downloadFile:fileId completion:^(NSString *path) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf.coversInFlight removeObject:key];
		if (!path)
			return;
		UIImage *small = nil;
		@autoreleasepool {
			UIImage *decoded = [UIImage convertFromWebP:path compressedData:nil error:nil];
			small = [strongSelf scale:decoded toSide:side];
		}
		if (!small)
			return;
		[strongSelf storeCover:small forKey:key];
		[strongSelf coverLoaded];
	}];
	return nil;
}

- (UIImage *)thumbnailForFileId:(long long)thumbId uniqueId:(NSString *)uniqueId side:(CGFloat)side {
	UIImage *cached = [TGStickerThumbnailCache cachedThumbnailForUniqueId:uniqueId side:side];
	if (cached)
		return cached;

	NSString *key = [@"t" stringByAppendingString:TGStickersCacheKey(thumbId, side)];
	if ([self.coversInFlight containsObject:key])
		return nil;
	[self.coversInFlight addObject:key];

	__weak typeof(self) weakSelf = self;
	[TGStickerThumbnailCache thumbnailForFileId:thumbId
									   uniqueId:uniqueId
										   side:side
									 completion:^(UIImage *image) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf.coversInFlight removeObject:key];
		if (!image)
			return;
		[strongSelf coverLoaded];
	}];
	return nil;
}

- (UIImage *)imageForSource:(TGStickerCoverSource *)source side:(CGFloat)side {
	if (source.kind == TGStickerCoverKindSticker)
		return [self imageForFileId:source.fileId side:side];
	if (source.kind == TGStickerCoverKindThumbnail)
		return [self thumbnailForFileId:source.fileId uniqueId:source.uniqueId side:side];
	return nil;
}

- (UIImage *)renderOutlinePaths:(NSArray *)paths
						  width:(CGFloat)width
						 height:(CGFloat)height
						   side:(CGFloat)side {
	if (paths.count == 0 || width <= 0 || height <= 0)
		return nil;

	CGFloat factor = MIN(side / width, side / height);
	CGSize target = CGSizeMake(floor(width * factor), floor(height * factor));
	if (target.width < 1 || target.height < 1)
		return nil;

	UIBezierPath *bezier = [UIBezierPath bezierPath];
	for (NSArray *path in paths) {
		if (![path isKindOfClass:[NSArray class]] || path.count == 0)
			continue;
		NSInteger index = 0;
		for (NSDictionary *command in path) {
			if (![command isKindOfClass:[NSDictionary class]])
				continue;
			CGPoint point = CGPointMake([command[@"x"] doubleValue] * factor,
				[command[@"y"] doubleValue] * factor);
			if (index == 0) {
				[bezier moveToPoint:point];
			} else if ([command[@"type"] isEqualToString:@"curve"]) {
				CGPoint control1 = CGPointMake([command[@"c1x"] doubleValue] * factor,
					[command[@"c1y"] doubleValue] * factor);
				CGPoint control2 = CGPointMake([command[@"c2x"] doubleValue] * factor,
					[command[@"c2y"] doubleValue] * factor);
				[bezier addCurveToPoint:point controlPoint1:control1 controlPoint2:control2];
			} else {
				[bezier addLineToPoint:point];
			}
			index++;
		}
		[bezier closePath];
	}
	if (bezier.isEmpty)
		return nil;

	UIImage *result = nil;
	@autoreleasepool {
		UIGraphicsBeginImageContextWithOptions(target, NO, [UIScreen mainScreen].scale);
		UIColor *fill = TGColourFromHex(0xd8dde2);
		[fill setFill];
		[bezier fill];
		result = UIGraphicsGetImageFromCurrentImageContext();
		UIGraphicsEndImageContext();
	}
	return result;
}

- (UIImage *)outlineForSticker:(NSDictionary *)sticker side:(CGFloat)side {
	long long fileId = [sticker[@"fileId"] longLongValue];
	if (fileId == 0)
		return nil;

	NSString *key = [@"o" stringByAppendingString:TGStickersCacheKey(fileId, side)];
	UIImage *cached = self.covers[key];
	if (cached)
		return cached;
	if ([self.coversInFlight containsObject:key])
		return nil;
	[self.coversInFlight addObject:key];

	CGFloat width = [sticker[@"width"] doubleValue];
	CGFloat height = [sticker[@"height"] doubleValue];
	if (width <= 0 || height <= 0) {
		width = 512;
		height = 512;
	}

	__weak typeof(self) weakSelf = self;
	[[TGClient shared] stickerOutlineForFileId:fileId completion:^(NSArray *paths) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf.coversInFlight removeObject:key];
		UIImage *outline = [strongSelf renderOutlinePaths:paths width:width height:height side:side];
		if (!outline)
			return;
		[strongSelf storeCover:outline forKey:key];
		[strongSelf coverLoaded];
	}];
	return nil;
}

- (UIImage *)coverForSet:(NSDictionary *)set {
	return [self imageForSource:[TGStickerCoverSource sourceForSet:set] side:kCoverSide];
}

- (UIImage *)initialsCoverForSet:(NSDictionary *)set {
	NSString *key = [NSString stringWithFormat:@"avatar-%@", set[@"id"]];
	UIImage *cached = self.covers[key];
	if (cached)
		return cached;
	NSString *title = set[@"title"];
	NSString *initials = title.length ? [TGSafeFirstCharacter(title) uppercaseString] : @"?";
	UIImage *image = [TGIcons avatarWithInitials:initials size:kCoverSide colourId:[set[@"id"] longLongValue]];
	[self storeCover:image forKey:key];
	return image;
}

#pragma mark - grid

- (NSInteger)gridColumns {
	CGFloat width = self.tableView.bounds.size.width;
	if (width <= 0)
		width = self.view.bounds.size.width;
	NSInteger columns = (NSInteger)floor((width - kTileInset * 2 + kTileGap) /
		(kTileSide + kTileGap));
	if (columns < 3)
		columns = 3;
	return columns;
}

@end
