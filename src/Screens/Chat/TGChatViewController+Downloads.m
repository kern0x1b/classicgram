#import "TGClient+UpdateHandling.h"
#import "TGMessageLayoutBuilder+Private.h"
#import "TGChatViewController.h"
#import "TGChatViewControllerInternal.h"
#import "TGClient.h"
#import "TGClient+Private.h"
#import "TGMessageModel.h"
#import "TGMessageMedia.h"
#import "TGClient+Files.h"
#import "TGFileDownloadService.h"
#import "TGMessageRowCell.h"
#import "TGMosaicTileView.h"
#import "TGImageDecode.h"
#import "TDLib.h"
#import "TGImageRender.h"
#import "TGStickerCatalogService.h"
#import "TGStickerDerivation.h"
#import "TGStrings.h"
#import "AppDelegate.h"
#import "TGMusicPlayer.h"
#import "UIImage+WebP.h"
#import "TGAutoDownloadDecision.h"
#import "TGReachabilityMonitor.h"
#import "TGSettingsService.h"
#import "TGAutoDownloadSettings.h"

static TDAutoDownloadSettings *TGChatCurrentAutoDownloadSettings(void) {
	NSString *liveKind = [TGReachabilityMonitor shared].currentNetworkTypeKind;
	if (!liveKind.length)
		liveKind = @"other";
	if ([liveKind isEqualToString:@"mobile"]) {
		TDAutoDownloadSettings *mobile = [TGSettingsService autoDownloadSettingsForNetwork:TGAutoDownloadNetworkTypeNamed(@"mobile")];
		TDAutoDownloadSettings *roaming = [TGSettingsService autoDownloadSettingsForNetwork:TGAutoDownloadNetworkTypeNamed(@"roaming")];
		return TGAutoDownloadSettingsMergedForMobile(mobile, roaming);
	}
	if ([liveKind isEqualToString:@"none"])
		return [TGSettingsService autoDownloadSettingsForNetwork:TGAutoDownloadNetworkTypeNamed(@"other")];
	return [TGSettingsService autoDownloadSettingsForNetwork:TGAutoDownloadNetworkTypeNamed(liveKind)];
}

static const NSUInteger kPictureMemoryBudget = 5 * 1024 * 1024;
static const NSUInteger kMaxLivePictures = 12;

@implementation TGChatViewController (Downloads)

- (void)beginDownloadHUDForFile:(long long)fileId {
	[self endDownloadHUD];
	self.downloadingFileId = fileId;

	if (!self.downloadHUD) {
		const CGFloat side = 100.0f;
		self.downloadHUD = [[UIView alloc] initWithFrame:CGRectMake(0, 0, side, side)];
		self.downloadHUD.backgroundColor = [UIColor colorWithWhite:0 alpha:0.7f];
		self.downloadHUD.layer.cornerRadius = 12;
		self.downloadHUD.userInteractionEnabled = NO;
		self.downloadHUD.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin |
			UIViewAutoresizingFlexibleRightMargin |
			UIViewAutoresizingFlexibleTopMargin |
			UIViewAutoresizingFlexibleBottomMargin;

		self.downloadSpinner = [[UIActivityIndicatorView alloc]
			initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleWhiteLarge];
		self.downloadSpinner.center = CGPointMake(side / 2, side / 2 - 8);
		[self.downloadHUD addSubview:self.downloadSpinner];

		self.downloadPercent = [[UILabel alloc] initWithFrame:
				CGRectMake(0, side - 30, side, 20)];
		self.downloadPercent.textAlignment = NSTextAlignmentCenter;
		self.downloadPercent.font = [UIFont boldSystemFontOfSize:15];
		self.downloadPercent.textColor = [UIColor whiteColor];
		self.downloadPercent.backgroundColor = [UIColor clearColor];
		[self.downloadHUD addSubview:self.downloadPercent];
	}
	self.downloadPercent.text = @"0%";
	self.downloadHUD.center = CGPointMake(floor(self.view.bounds.size.width / 2),
		floor(self.view.bounds.size.height / 2));
	self.downloadHUD.alpha = 0.0f;
	self.downloadHUD.hidden = NO;
	[self.downloadSpinner startAnimating];
	[self.view addSubview:self.downloadHUD];
	[UIView animateWithDuration:0.3 delay:0.0
						options:UIViewAnimationOptionBeginFromCurrentState
					 animations:^{ self.downloadHUD.alpha = 1.0f; }
					 completion:nil];

	__weak typeof(self) weakSelf = self;
	self.fileProgressObserverToken = [TGFileProgressDidChange
		observeOnMainQueue:^(TGFileProgressDidChangePayload *payload) {
			TGChatViewController *strongSelf = weakSelf;
			if (!strongSelf || payload.fileId != strongSelf.downloadingFileId)
				return;
			strongSelf.downloadPercent.text = [NSString stringWithFormat:@"%d%%",
				(int)(payload.progress * 100)];
		}];
}

- (void)endDownloadHUDForFile:(long long)fileId {
	if (fileId != self.downloadingFileId)
		return;
	[self endDownloadHUD];
}

- (void)endDownloadHUD {
	self.downloadingFileId = 0;
	if (self.fileProgressObserverToken) {
		[[NSNotificationCenter defaultCenter] removeObserver:self.fileProgressObserverToken];
		self.fileProgressObserverToken = nil;
	}
	if (!self.downloadHUD || self.downloadHUD.hidden)
		return;
	UIView *hud = self.downloadHUD;
	UIActivityIndicatorView *spinner = self.downloadSpinner;
	[UIView animateWithDuration:0.3 delay:0.0
		options:UIViewAnimationOptionBeginFromCurrentState
		animations:^{ hud.alpha = 0.0f; }
		completion:^(BOOL finished) {
			if (!finished || hud.alpha > 0.01f)
				return;
			[spinner stopAnimating];
			hud.hidden = YES;
			[hud removeFromSuperview];
		}];
}

- (NSRange)visiblePictureWindow {
	NSInteger count = [self displayRowCount];
	if (count <= 0)
		return NSMakeRange(0, 0);

	NSInteger first = NSNotFound;
	NSInteger last = NSNotFound;
	for (NSIndexPath *path in [self.table indexPathsForVisibleRows]) {
		if (path.row < 0 || path.row >= count)
			continue;
		if (first == NSNotFound || path.row < first)
			first = path.row;
		if (last == NSNotFound || path.row > last)
			last = path.row;
	}
	if (first == NSNotFound) {
		first = MAX(0, count - 12);
		last = count - 1;
	}
	first = MAX(0, first - 3);
	last = MIN(count - 1, last + 3);
	if (last < first)
		return NSMakeRange(0, 0);
	return NSMakeRange((NSUInteger)first, (NSUInteger)(last - first + 1));
}

- (void)fetchVisiblePictures {
	if (![self displayRowCount])
		return;
	NSRange window = [self visiblePictureWindow];
	if (window.location == self.photoWindow.location &&
		window.length == self.photoWindow.length)
		return;
	self.photoWindow = window;

	NSMutableSet *wanted = [NSMutableSet set];
	NSMutableArray *byProximity = [NSMutableArray array];
	NSMutableDictionary *limits = [NSMutableDictionary dictionary];
	NSMutableDictionary *kinds = [NSMutableDictionary dictionary];
	NSMutableDictionary *messagesByFileId = [NSMutableDictionary dictionary];
	NSInteger centre = window.location + window.length / 2;
	for (NSInteger step = (NSInteger)window.length; step >= 0; step--) {
		for (NSInteger side = 0; side < 2; side++) {
			NSInteger row = (NSInteger)centre + (side ? step : -step);
			if (row < (NSInteger)window.location ||
				row >= (NSInteger)(window.location + window.length))
				continue;
			for (TGMessagePresentation *m in [self messagesAtRow:row]) {
				NSNumber *fileId = [self pictureFileIdFor:m];
				if (!fileId)
					continue;
				CGFloat limit = [self decodeLimitFor:m];
				if (limit > [limits[fileId] floatValue])
					limits[fileId] = @(limit);
				kinds[fileId] = @(m.kind);
				messagesByFileId[fileId] = m;
				if ([wanted containsObject:fileId])
					continue;
				[wanted addObject:fileId];
				[byProximity addObject:fileId];
			}
			if (!step)
				break;
		}
	}
	for (NSDictionary *original in [self.quotes allValues]) {
		TGMessagePresentation *quoted = [TGMessagePresentation presentationOfFlat:original context:TGCurrentFlattenContext()];
		NSNumber *fileId = [self pictureFileIdFor:quoted];
		if (!fileId)
			continue;
		CGFloat limit = [self decodeLimitFor:quoted];
		if (limit > [limits[fileId] floatValue])
			limits[fileId] = @(limit);
		kinds[fileId] = @(quoted.kind);
		if (![wanted containsObject:fileId]) {
			[wanted addObject:fileId];
			[byProximity insertObject:fileId atIndex:0];
		}
	}

	if (byProximity.count > kMaxLivePictures) {
		NSRange far = NSMakeRange(0, byProximity.count - kMaxLivePictures);
		[wanted minusSet:[NSSet setWithArray:[byProximity subarrayWithRange:far]]];
		[byProximity removeObjectsInRange:far];
	}

	for (NSNumber *fileId in [self.photoFilesInFlight allObjects]) {
		if ([wanted containsObject:fileId])
			continue;
		if ([fileId longLongValue] == self.downloadingFileId)
			continue;
		[TGFileDownloadService cancelDownloadOfFile:[fileId longLongValue] onlyIfPending:NO];
		[self.photoFilesInFlight removeObject:fileId];
		[self.photoFilesCancelled addObject:fileId];
		[self.imagesRequested removeObject:fileId];
	}

	TDAutoDownloadSettings *autoDownloadSettings = TGChatCurrentAutoDownloadSettings();
	for (NSNumber *fileId in wanted) {
		if (self.images[fileId])
			continue;
		if ([self.photoFilesFailed containsObject:fileId])
			continue;
		if ([self.imagesRequested containsObject:fileId])
			continue;
		TDMessageContentKind kind = (TDMessageContentKind)[kinds[fileId] integerValue];
		NSString *category = TGAutoDownloadCategoryForKind(kind);
		long long knownSize = [TGFileDownloadService knownStateOfFile:[fileId longLongValue]].size;
		if (!TGShouldAutoDownloadFile(autoDownloadSettings, category, knownSize)) {
			if (kind == TDMessageContentKindMessagePhoto) {
				[self.photoFilesFailed addObject:fileId];
				[self refreshRowsShowingFile:fileId withImage:nil];
			}
			continue;
		}
		CGFloat limit = [limits[fileId] floatValue];
		[self startPictureDownload:fileId
					   decodeLimit:limit >= 1 ? limit : [self pictureDecodeLimit]];
		if (kind == TDMessageContentKindMessagePhoto) {
			TGMessagePresentation *m = messagesByFileId[fileId];
			if (m)
				[self autosaveMessageIfNeeded:m];
		}
	}

	[self prunePicturesInUseOrder:byProximity];
}

- (void)prunePicturesInUseOrder:(NSArray *)nearestLast {
	for (NSNumber *fileId in nearestLast) {
		[self.imageOrder removeObject:fileId];
		[self.imageOrder addObject:fileId];
	}

	NSInteger budget = 0;
	NSMutableSet *keep = [NSMutableSet set];
	for (NSNumber *fileId in [self.imageOrder reverseObjectEnumerator]) {
		UIImage *image = self.images[fileId];
		if (!image)
			continue;
		NSInteger cost = TGImageBitmapBytes(image);
		if (keep.count && budget + cost > kPictureMemoryBudget)
			continue;
		budget += cost;
		[keep addObject:fileId];
	}

	for (NSNumber *fileId in [self.images allKeys]) {
		if ([keep containsObject:fileId])
			continue;
		[self.images removeObjectForKey:fileId];
		[self.imagesRequested removeObject:fileId];
		[self.imageOrder removeObject:fileId];
	}
	[self dropTileBitmapsOutside:keep];

	if (!TGPerfLogging())
		return;
	NSInteger tiles = 0;
	for (UIImage *image in [self.tileBitmaps allValues])
		tiles += TGImageBitmapBytes(image);
	NSInteger thumbs = 0;
	for (id image in [self.minithumbnails allValues])
		if ([image isKindOfClass:[UIImage class]])
			thumbs += TGImageBitmapBytes(image);
	NSInteger avatars = 0;
	for (UIImage *image in [self.senderAvatars allValues])
		avatars += TGImageBitmapBytes(image);
	NSLog(@"PERF chatmem pictures=%u/%.2f MB tiles=%u/%.2f MB thumbs=%u/%.2f MB avatars=%.2f MB",
		(unsigned)self.images.count, budget / 1048576.0,
		(unsigned)self.tileBitmaps.count, tiles / 1048576.0,
		(unsigned)self.minithumbnails.count, thumbs / 1048576.0,
		avatars / 1048576.0);
}

- (void)dropTileBitmapsOutside:(NSSet *)keep {
	if (!self.tileBitmaps.count)
		return;
	NSMutableSet *live = [NSMutableSet set];
	for (NSNumber *fileId in keep)
		[live addObject:[fileId stringValue]];
	for (NSString *key in [self.tileBitmaps allKeys]) {
		NSRange at = [key rangeOfString:@"@"];
		if (at.location == NSNotFound)
			continue;
		if (![live containsObject:[key substringToIndex:at.location]])
			[self.tileBitmaps removeObjectForKey:key];
	}
}

- (CGFloat)pictureDecodeLimit {
	CGFloat scale = [UIScreen mainScreen].scale;
	if (scale < 1.0f)
		scale = 1.0f;
	return MAX(kMessageLayoutImageMax, TGMessageLayoutBubbleWidthBudget([self tg_buildLayoutContext])) * scale;
}

- (void)pictureFailed:(NSNumber *)fileId {
	[self.imagesRequested removeObject:fileId];
	[self.photoFilesFailed addObject:fileId];
	[self refreshRowsShowingFile:fileId withImage:nil];
}

- (void)startPictureDownload:(NSNumber *)fileId decodeLimit:(CGFloat)limit {
	if (!fileId)
		return;
	[self.imagesRequested addObject:fileId];
	[self.photoFilesInFlight addObject:fileId];
	[self.photoFilesCancelled removeObject:fileId];

	__weak typeof(self) weakSelf = self;
	[TGFileDownloadService downloadFile:[fileId longLongValue] completion:^(NSString *path) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf.photoFilesInFlight removeObject:fileId];
		if ([strongSelf.photoFilesCancelled containsObject:fileId]) {
			[strongSelf.photoFilesCancelled removeObject:fileId];
			[strongSelf.imagesRequested removeObject:fileId];
			return;
		}
		if (!path.length) {
			[strongSelf pictureFailed:fileId];
			return;
		}

		dispatch_async(TGImageDecodeQueue(), ^{
			UIImage *img = nil;
			@autoreleasepool {
				img = TGDecodeThumbnail(path, limit);
				if (!img && [path.pathExtension.lowercaseString isEqualToString:@"webp"])
					img = TGImageWithinPixelLimit(
						[UIImage convertFromWebP:path compressedData:nil error:nil], limit);
			}
			dispatch_async(dispatch_get_main_queue(), ^{
				TGChatViewController *innerSelf = weakSelf;
				if (!innerSelf)
					return;
				if ([innerSelf.photoFilesCancelled containsObject:fileId]) {
					[innerSelf.photoFilesCancelled removeObject:fileId];
					[innerSelf.imagesRequested removeObject:fileId];
					return;
				}
				if (!img) {
					[innerSelf pictureFailed:fileId];
					return;
				}
				[innerSelf.photoFilesFailed removeObject:fileId];
				[innerSelf storeImage:img forFile:fileId];
				[innerSelf applyArrivedImage:img forFile:fileId];
			});
		});
	}];
}

- (BOOL)heightDependsOnBitmapForFile:(NSNumber *)fileId {
	for (TGMessagePresentation *m in self.messages) {
		NSNumber *pictureId = [self pictureFileIdFor:m];
		if (!pictureId || ![pictureId isEqualToNumber:fileId])
			continue;
		CGSize declared = [self declaredPixelSizeFor:m];
		if (declared.width < 1 || declared.height < 1)
			return YES;
	}
	return NO;
}

- (void)storeImage:(UIImage *)image forFile:(NSNumber *)fileId {
	if (!image || ![fileId isKindOfClass:NSNumber.class])
		return;
	self.images[fileId] = image;
	[self.imageOrder removeObject:fileId];
	[self.imageOrder addObject:fileId];
}

- (void)applyArrivedImage:(UIImage *)img forFile:(NSNumber *)fileId {
	if ([self heightDependsOnBitmapForFile:fileId]) {
		[self setNeedsTableReloadKeepingBottom];
		return;
	}
	[self refreshRowsShowingFile:fileId withImage:img];
	[self refreshQuotesShowingFile:fileId];
}

- (void)refreshQuotesShowingFile:(NSNumber *)fileId {
	BOOL matched = NO;
	for (NSDictionary *original in [self.quotes allValues]) {
		NSNumber *photoId = [TGMessageMedia mediaOf:TGMessageModel(original)].thumbnailFileId;
		if (!photoId || ![photoId isEqualToNumber:fileId])
			continue;
		NSNumber *originalId = [original[@"id"] isKindOfClass:NSNumber.class]
			? original[@"id"]
			: nil;
		if (!originalId)
			continue;
		[self tg_invalidateLayoutForRepliesToMessageId:originalId.longLongValue];
		matched = YES;
	}
	if (matched)
		[self setNeedsTableReload];
}

- (void)refreshRowsShowingFile:(NSNumber *)fileId withImage:(UIImage *)img {
	NSMutableArray *stale = [NSMutableArray array];
	for (NSIndexPath *path in [self.table indexPathsForVisibleRows]) {
		NSArray *album = [self albumAtRow:path.row];
		if (album) {
			for (TGMessagePresentation *member in album) {
				NSNumber *tileId = [self pictureFileIdFor:member];
				if (tileId && [tileId isEqualToNumber:fileId]) {
					[stale addObject:path];
					break;
				}
			}
			continue;
		}
		TGMessagePresentation *m = [self messageAtRow:path.row];
		NSNumber *pictureId = m ? [self pictureFileIdFor:m] : nil;
		if (!pictureId || ![pictureId isEqualToNumber:fileId])
			continue;
		UITableViewCell *raw = [self.table cellForRowAtIndexPath:path];
		if (!img) {
			[stale addObject:path];
			continue;
		}
		if ([raw isKindOfClass:[TGMessageRowCell class]])
			[self configureBitmapsForCell:(TGMessageRowCell *)raw atRow:path.row];
		else
			[stale addObject:path];
	}
	if (stale.count && !self.tableReloadPending)
		[self.table reloadRowsAtIndexPaths:stale
						  withRowAnimation:UITableViewRowAnimationNone];
}

- (void)fileStateChanged:(TGFileStateDidChangePayload *)payload {
	int64_t fileId = payload.fileId;
	if (!fileId)
		return;
	NSNumber *fileIdNum = @(fileId);
	[self refreshFileStatusForFile:fileIdNum];

	for (TGMessagePresentation *m in self.messages) {
		if (m.kind != TDMessageContentKindMessageVoiceNote)
			continue;
		NSNumber *docId = [TGMessageMedia mediaOf:m.message].fileId;
		if (!docId || ![docId isEqualToNumber:fileIdNum])
			continue;
		NSNumber *messageId = [m.messageId isKindOfClass:NSNumber.class] ? m.messageId : nil;
		if (messageId)
			[self tg_invalidateLayoutForMessageId:messageId.longLongValue];
	}
	[self setNeedsTableReload];
}

- (void)refreshFileStatusForFile:(NSNumber *)fileId {
	for (NSIndexPath *path in [self.table indexPathsForVisibleRows]) {
		TGMessagePresentation *m = [self messageAtRow:path.row];
		NSNumber *docId = [TGMessageMedia mediaOf:m.message].fileId;
		if (!docId || ![docId isEqualToNumber:fileId])
			continue;
		UITableViewCell *raw = [self.table cellForRowAtIndexPath:path];
		if ([raw isKindOfClass:[TGMessageRowCell class]])
			[self configureBitmapsForCell:(TGMessageRowCell *)raw atRow:path.row];
	}
}

- (UIImage *)imageFor:(TGMessagePresentation *)m {
	if ([self messageCarriesMapCard:m])
		return [self mapCardFor:m];
	if ([self messageBurnsOnOpening:m])
		return nil;
	NSNumber *fileId = [self pictureFileIdFor:m];
	return fileId ? self.images[fileId] : nil;
}

- (TDMessageContentKind)pictureKindOf:(TGMessagePresentation *)m {
	return m.kind;
}

- (TGMessagePictureInputs)pictureInputsFor:(TGMessagePresentation *)m {
	TGMessagePictureInputs inputs = {
		.mapCard = [self messageCarriesMapCard:m],
		.burnsOnOpening = [self messageBurnsOnOpening:m],
		.sticker = [self messageIsSticker:m],
		.videoNote = [self pictureKindOf:m] == TDMessageContentKindMessageVideoNote,
		.declared = [self declaredPixelSizeFor:m],
	};
	return inputs;
}

- (CGSize)drawnPointSizeFor:(TGMessagePresentation *)m {
	TGMessagePictureInputs inputs = [self pictureInputsFor:m];
	inputs.tile = [self tileSizeForMessage:m];
	return TGMessageLayoutPictureDrawnSize(inputs, [self tg_buildLayoutContext]);
}

- (CGFloat)decodeLimitFor:(TGMessagePresentation *)m {
	CGSize drawn = [self drawnPointSizeFor:m];
	if (drawn.width < 1 || drawn.height < 1)
		return [self pictureDecodeLimit];
	CGFloat screen = [UIScreen mainScreen].scale;
	if (screen < 1.0f)
		screen = 1.0f;
	CGFloat needW = drawn.width * screen;
	CGFloat needH = drawn.height * screen;
	CGFloat side = MAX(needW, needH);
	CGSize source = [self declaredPixelSizeFor:m];
	if (source.width >= 1 && source.height >= 1) {
		CGFloat cover = MIN(1.0f, MAX(needW / source.width, needH / source.height));
		side = MAX(source.width, source.height) * cover;
	}
	return MIN([self pictureDecodeLimit], ceil(side));
}

- (NSNumber *)pictureFileIdFor:(TGMessagePresentation *)m {
	TGMessageMedia *media = [TGMessageMedia mediaOf:m.message];
	NSNumber *fileId = media.thumbnailFileId;
	if (!fileId)
		return nil;

	NSArray<TGMessageMediaSize *> *sizes = media.sizes;
	if (sizes.count < 2)
		return fileId;

	CGSize drawn = [self drawnPointSizeFor:m];
	if (drawn.width < 1 || drawn.height < 1)
		return fileId;

	CGFloat screen = [UIScreen mainScreen].scale;
	CGFloat needW = drawn.width * screen;
	CGFloat needH = drawn.height * screen;
	for (TGMessageMediaSize *size in sizes) {
		if (size.width >= needW && size.height >= needH)
			return @(size.fileId);
	}
	return fileId;
}

- (BOOL)messageCarriesPicture:(TGMessagePresentation *)m {
	if ([self messageBurnsOnOpening:m])
		return NO;
	if (![self pictureFileIdFor:m])
		return NO;
	TDMessageContentKind kind = [self pictureKindOf:m];
	return kind == TDMessageContentKindMessagePhoto ||
		kind == TDMessageContentKindMessageVideo ||
		kind == TDMessageContentKindMessageAnimation ||
		kind == TDMessageContentKindMessageVideoNote ||
		kind == TDMessageContentKindMessageSticker ||
		kind == TDMessageContentKindMessageAnimatedEmoji;
}

- (CGSize)declaredPixelSizeFor:(TGMessagePresentation *)m {
	TGMessageMedia *media = [TGMessageMedia mediaOf:m.message];
	if (media.width.floatValue < 1 || media.height.floatValue < 1)
		return CGSizeZero;
	return CGSizeMake(media.width.floatValue, media.height.floatValue);
}

- (BOOL)animatedEmojiWithoutSticker:(TGMessagePresentation *)m {
	if (m.kind != TDMessageContentKindMessageAnimatedEmoji)
		return NO;
	TGMessageMedia *media = [TGMessageMedia mediaOf:m.message];
	if (media.thumbnailFileId || media.fileId)
		return NO;
	return [self textOf:m].length > 0;
}

- (BOOL)messageDiceHasFinalArtwork:(TGMessagePresentation *)m {
	if (m.kind != TDMessageContentKindMessageDice)
		return NO;
	TGMessageMedia *media = [TGMessageMedia mediaOf:m.message];
	return media.thumbnailFileId != nil || media.fileId != nil;
}

- (BOOL)messageIsSticker:(TGMessagePresentation *)m {
	if ([self animatedEmojiWithoutSticker:m])
		return NO;
	TDMessageContentKind kind = [self pictureKindOf:m];
	if (kind == TDMessageContentKindMessageSticker ||
		kind == TDMessageContentKindMessageAnimatedEmoji)
		return YES;
	return [self messageDiceHasFinalArtwork:m];
}

- (CGSize)imageSizeFor:(TGMessagePresentation *)m {
	TGMessagePictureInputs inputs = [self pictureInputsFor:m];
	if (!inputs.mapCard && !inputs.burnsOnOpening) {
		UIImage *img = [self imageFor:m];
		inputs.loaded = img ? img.size : CGSizeZero;
	}
	inputs.carriesPicture = [self messageCarriesPicture:m];
	return TGMessageLayoutPictureSize(inputs, [self tg_buildLayoutContext]);
}

- (UIImage *)minithumbnailImageFor:(TGMessagePresentation *)m {
	NSNumber *key = [m.messageId isKindOfClass:NSNumber.class] ? m.messageId : nil;
	if (!key)
		return nil;
	id cached = self.minithumbnails[key];
	return [cached isKindOfClass:[UIImage class]] ? cached : nil;
}

- (void)warmMinithumbnailsFor:(NSArray *)messages {
	NSMutableArray *pending = [NSMutableArray array];
	for (TGMessagePresentation *m in messages) {
		NSNumber *key = [m.messageId isKindOfClass:NSNumber.class] ? m.messageId : nil;
		id raw = m.minithumbnail;
		if (!key || !raw || self.minithumbnails[key])
			continue;
		self.minithumbnails[key] = [NSNull null];
		[pending addObject:@[ key, raw ]];
	}
	if (!pending.count)
		return;

	if (pending.count <= 4) {
		for (NSArray *entry in pending) {
			id raw = entry[1];
			NSData *data = [raw isKindOfClass:NSData.class]
				? raw
				: [TGFileDownloadService minithumbnailData:raw];
			UIImage *image = data.length ? [UIImage imageWithData:data] : nil;
			if (image)
				self.minithumbnails[entry[0]] = image;
		}
		return;
	}

	__weak typeof(self) weakSelf = self;
	dispatch_async(TGImageDecodeQueue(), ^{
		NSMutableDictionary *decoded = [NSMutableDictionary dictionary];
		@autoreleasepool {
			for (NSArray *entry in pending) {
				id raw = entry[1];
				NSData *data = [raw isKindOfClass:NSData.class]
					? raw
					: [TGFileDownloadService minithumbnailData:raw];
				UIImage *image = data.length ? [UIImage imageWithData:data] : nil;
				if (image)
					decoded[entry[0]] = image;
			}
		}
		if (!decoded.count)
			return;
		dispatch_async(dispatch_get_main_queue(), ^{
			TGChatViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			[strongSelf.minithumbnails addEntriesFromDictionary:decoded];
			[strongSelf setNeedsTableReload];
		});
	});
}

- (BOOL)pictureFailedFor:(TGMessagePresentation *)m {
	NSNumber *fileId = [self pictureFileIdFor:m];
	return fileId && [self.photoFilesFailed containsObject:fileId];
}

- (UIImage *)retryGlyphOfSide:(CGFloat)side {
	static NSMutableDictionary *cache = nil;
	if (!cache)
		cache = [NSMutableDictionary dictionary];
	NSNumber *key = @(side);
	UIImage *cached = cache[key];
	if (cached)
		return cached;

	UIImage *glyph = TGRenderImage(CGSizeMake(side, side), NO, 0.0f, ^{
		CGContextRef ctx = UIGraphicsGetCurrentContext();
		CGContextSetFillColorWithColor(ctx, [UIColor colorWithWhite:0 alpha:0.45f].CGColor);
		CGContextFillEllipseInRect(ctx, CGRectMake(0, 0, side, side));
		CGContextSetStrokeColorWithColor(ctx, [UIColor whiteColor].CGColor);
		CGContextSetLineWidth(ctx, 2.0f);
		CGFloat inset = side * 0.28f;
		CGRect arc = CGRectMake(inset, inset, side - 2 * inset, side - 2 * inset);
		CGContextAddArc(ctx, CGRectGetMidX(arc), CGRectGetMidY(arc),
			arc.size.width / 2, (CGFloat)(-M_PI_2), (CGFloat)(M_PI), 0);
		CGContextStrokePath(ctx);
		CGFloat tip = CGRectGetMidX(arc);
		CGFloat top = CGRectGetMinY(arc);
		CGContextMoveToPoint(ctx, tip - 4, top);
		CGContextAddLineToPoint(ctx, tip + 4, top);
		CGContextAddLineToPoint(ctx, tip, top + 5);
		CGContextClosePath(ctx);
		CGContextSetFillColorWithColor(ctx, [UIColor whiteColor].CGColor);
		CGContextFillPath(ctx);
	});
	if (glyph)
		cache[key] = glyph;
	return glyph;
}

- (UIColor *)picturePlaceholderColour {
	return [UIColor colorWithWhite:0 alpha:0.10f];
}

- (UIImage *)picture:(UIImage *)image forMessage:(TGMessagePresentation *)m
			  atSize:(CGSize)points {
	if (!image || points.width < 1 || points.height < 1)
		return image;

	CGFloat screen = [UIScreen mainScreen].scale;
	CGFloat sourceW = image.size.width * image.scale;
	CGFloat sourceH = image.size.height * image.scale;
	if (sourceW < 1 || sourceH < 1)
		return image;

	CGFloat cover = MAX(points.width * screen / sourceW,
		points.height * screen / sourceH);
	if (cover >= 1.0f)
		return image;
	CGSize target = CGSizeMake(MAX(1.0f, floor(sourceW * cover / screen)),
		MAX(1.0f, floor(sourceH * cover / screen)));

	NSNumber *fileId = [self pictureFileIdFor:m];
	if (!fileId)
		return TGImageDrawnAtPointSize(image, target);

	NSString *key = [NSString stringWithFormat:@"%@@%dx%d", fileId,
		(int)round(points.width), (int)round(points.height)];
	UIImage *cached = self.tileBitmaps[key];
	if (cached)
		return cached;

	if (![self.tileBitmapsRequested containsObject:key]) {
		[self.tileBitmapsRequested addObject:key];
		__weak typeof(self) weakSelf = self;
		dispatch_async(TGImageDecodeQueue(), ^{
			UIImage *drawn = nil;
			@autoreleasepool {
				drawn = TGImageDrawnAtPointSize(image, target);
			}
			dispatch_async(dispatch_get_main_queue(), ^{
				TGChatViewController *strongSelf = weakSelf;
				if (!strongSelf)
					return;
				[strongSelf.tileBitmapsRequested removeObject:key];
				if (!drawn)
					return;
				if (strongSelf.tileBitmaps.count > 80) {
					[strongSelf.tileBitmaps removeAllObjects];
					[strongSelf.tileBitmapsRequested removeAllObjects];
				}
				strongSelf.tileBitmaps[key] = drawn;
			});
		});
	}
	return image;
}

- (void)applyPictureTo:(UIImageView *)view message:(TGMessagePresentation *)m {
	[self applyPictureTo:view message:m atSize:CGSizeZero];
}

- (BOOL)mediaSpoilerActiveForMessage:(TGMessagePresentation *)m {
	if (!m.hasSpoiler)
		return NO;
	NSNumber *messageId = [m.messageId isKindOfClass:NSNumber.class] ? m.messageId : nil;
	return !messageId || ![self.revealedMediaSpoilers containsObject:messageId];
}

- (void)applyPictureTo:(UIImageView *)view
			   message:(TGMessagePresentation *)m
				atSize:(CGSize)points {
	BOOL spoilerActive = [self mediaSpoilerActiveForMessage:m];

	UIImage *shown = spoilerActive ? nil : [self imageFor:m];
	if (shown && !spoilerActive && points.width >= 1 && points.height >= 1)
		shown = [self picture:shown forMessage:m atSize:points];
	if (!shown)
		shown = [self minithumbnailImageFor:m];
	if (!shown && !spoilerActive && points.width >= 1 && points.height >= 1)
		shown = [self stickerOutlineImageForMessage:m atSize:points];
	view.image = shown;
	view.backgroundColor = shown ? [UIColor clearColor] : [self picturePlaceholderColour];
	[self setMediaSpoilerCoverVisible:spoilerActive onView:view];
}

- (void)setMediaSpoilerCoverVisible:(BOOL)visible onView:(UIImageView *)view {
	if (!visible) {
		[[self.spoilerCoversByView objectForKey:view] removeFromSuperview];
		[self.spoilerCoversByView removeObjectForKey:view];
		return;
	}
	if (!self.spoilerCoversByView)
		self.spoilerCoversByView = [NSMapTable weakToStrongObjectsMapTable];
	UIView *cover = [self.spoilerCoversByView objectForKey:view];
	if (!cover) {
		cover = [[UIView alloc] initWithFrame:view.bounds];
		[self.spoilerCoversByView setObject:cover forKey:view];
		cover.userInteractionEnabled = NO;
		cover.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
		cover.backgroundColor = [UIColor colorWithWhite:0 alpha:0.35f];

		UILabel *label = [[UILabel alloc] init];
		label.text = TGStr_Message_TapToView();
		label.font = [UIFont boldSystemFontOfSize:13];
		label.textColor = [UIColor whiteColor];
		label.backgroundColor = [UIColor colorWithWhite:0 alpha:0.45f];
		label.textAlignment = NSTextAlignmentCenter;
		label.layer.cornerRadius = 4;
		label.clipsToBounds = YES;
		[label sizeToFit];
		CGRect frame = label.frame;
		frame.size.width += 16;
		frame.size.height += 8;
		label.frame = frame;
		label.autoresizingMask = UIViewAutoresizingFlexibleTopMargin |
			UIViewAutoresizingFlexibleBottomMargin | UIViewAutoresizingFlexibleLeftMargin |
			UIViewAutoresizingFlexibleRightMargin;
		[cover addSubview:label];
		[view addSubview:cover];
	}
	cover.frame = view.bounds;
	for (UIView *sub in cover.subviews)
		sub.center = CGPointMake(CGRectGetMidX(cover.bounds), CGRectGetMidY(cover.bounds));
}

- (UIImage *)stickerOutlineImageForMessage:(TGMessagePresentation *)m atSize:(CGSize)points {
	TDMessageContentKind kind = m.kind;
	BOOL isSticker = kind == TDMessageContentKindMessageSticker ||
		kind == TDMessageContentKindMessageAnimatedEmoji;
	if (!isSticker)
		return nil;
	TGMessageMedia *media = [TGMessageMedia mediaOf:m.message];
	NSNumber *fileId = media.thumbnailFileId;
	if (!fileId)
		return nil;

	NSString *key = [NSString stringWithFormat:@"%lld:%dx%d", fileId.longLongValue,
		(int)points.width, (int)points.height];
	UIImage *cached = self.stickerOutlineImages[key];
	if (cached)
		return cached;
	if ([self.stickerOutlinesRequested containsObject:key])
		return nil;
	[self.stickerOutlinesRequested addObject:key];

	CGFloat width = media.width.doubleValue;
	CGFloat height = media.height.doubleValue;
	if (width <= 0 || height <= 0) {
		width = 512;
		height = 512;
	}

	__weak typeof(self) weakSelf = self;
	[TGStickerCatalogService stickerOutlineWithStickerFileId:(int32_t)fileId.longLongValue completion:^(TDOutline *result, TDError *error) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error)
			return;
		UIImage *outline = [strongSelf renderStickerOutlinePaths:TGStickerOutlinePaths(result) width:width height:height fitSize:points];
		if (!outline)
			return;
		strongSelf.stickerOutlineImages[key] = outline;
		[strongSelf setNeedsTableReloadKeepingBottom];
	}];
	return nil;
}

- (UIImage *)renderStickerOutlinePaths:(NSArray *)paths
								 width:(CGFloat)width
								height:(CGFloat)height
							   fitSize:(CGSize)fitSize {
	if (!paths.count || width <= 0 || height <= 0)
		return nil;

	CGFloat factor = MIN(fitSize.width / width, fitSize.height / height);
	CGSize target = CGSizeMake(floor(width * factor), floor(height * factor));
	if (target.width < 1 || target.height < 1)
		return nil;

	UIBezierPath *bezier = [UIBezierPath bezierPath];
	for (NSArray<TDVectorPathCommand *> *path in paths) {
		NSInteger index = 0;
		for (TDVectorPathCommand *command in path) {
			TDPoint *end = TGStickerOutlineEndPoint(command);
			CGPoint point = CGPointMake(end.x * factor, end.y * factor);
			if (index == 0) {
				[bezier moveToPoint:point];
			} else if (command.kind == TDVectorPathCommandKindVectorPathCommandCubicBezierCurve) {
				TDVectorPathCommandCubicBezierCurve *curve = (TDVectorPathCommandCubicBezierCurve *)command;
				CGPoint control1 = CGPointMake(curve.startControlPoint.x * factor, curve.startControlPoint.y * factor);
				CGPoint control2 = CGPointMake(curve.endControlPoint.x * factor, curve.endControlPoint.y * factor);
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
		result = TGRenderImage(target, NO, [UIScreen mainScreen].scale, ^{
			[[self picturePlaceholderColour] setFill];
			[bezier fill];
		});
	}
	return result;
}

@end
