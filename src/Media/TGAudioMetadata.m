#import "TGAudioMetadata.h"
#import "TGNotificationCatalog.h"
#import "TGLazyFramework.h"
#import "TGFileDownloadService.h"
#import <AVFoundation/AVFoundation.h>
#import "TGImageRender.h"

NSString *const TGAudioMetadataChangedNotification = @"TGAudioMetadataChangedNotification";
NSString *const TGAudioMetadataFileIdKey = @"fileId";

static NSMutableDictionary *sCache = nil;
static NSMutableSet *sPending = nil;
static NSMutableSet *sRequested = nil;
static NSMutableDictionary *sTiles = nil;
static NSUInteger sGeneration = 0;

static NSString *TGAudioMetadataTrim(id value) {
	if (![value isKindOfClass:NSString.class])
		return nil;
	NSString *trimmed = [value stringByTrimmingCharactersInSet:
			[NSCharacterSet whitespaceAndNewlineCharacterSet]];
	return trimmed.length ? trimmed : nil;
}

static NSData *TGAudioMetadataImageData(id value) {
	if ([value isKindOfClass:NSData.class])
		return value;
	if ([value isKindOfClass:NSDictionary.class]) {
		id data = value[@"data"];
		return [data isKindOfClass:NSData.class] ? data : nil;
	}
	return nil;
}

static NSString *TGAudioMetadataCommonKey(const char *symbol, NSString *fallback) {
	NSString *value = TGAVString(symbol);
	return value.length ? value : fallback;
}

@implementation TGAudioMetadata

+ (void)initialize {
	if (self != TGAudioMetadata.class)
		return;
	sCache = [NSMutableDictionary dictionary];
	sPending = [NSMutableSet set];
	sRequested = [NSMutableSet set];
	sTiles = [NSMutableDictionary dictionary];
}

+ (TGAudioMetadata *)cachedForUniqueId:(NSString *)uniqueId {
	if (!uniqueId.length)
		return nil;
	@synchronized(sCache) {
		return sCache[uniqueId];
	}
}

+ (void)readForFileId:(int64_t)fileId uniqueId:(NSString *)uniqueId path:(NSString *)path {
	if (!uniqueId.length || !path.length)
		return;
	NSUInteger generation;
	@synchronized(sCache) {
		if (sCache[uniqueId] || [sPending containsObject:uniqueId])
			return;
		[sPending addObject:uniqueId];
		generation = sGeneration;
	}

	dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_LOW, 0), ^{
		TGAudioMetadata *parsed = [self parseFileAtPath:path];
		dispatch_async(dispatch_get_main_queue(), ^{
			@synchronized(sCache) {
				if (generation != sGeneration)
					return;
				[sPending removeObject:uniqueId];
				if (!parsed)
					return;
				parsed.uniqueId = uniqueId;
				sCache[uniqueId] = parsed;
			}
			[TGAudioMetadataChanged postObject:nil fileId:fileId];
		});
	});
}

+ (void)requestForFileId:(int64_t)fileId uniqueId:(NSString *)uniqueId {
	if (fileId == 0 || !uniqueId.length)
		return;
	@synchronized(sCache) {
		if (sCache[uniqueId] || [sRequested containsObject:uniqueId])
			return;
		[sRequested addObject:uniqueId];
	}
	NSUInteger generation;
	@synchronized(sCache) {
		generation = sGeneration;
	}
	[TGFileDownloadService downloadFile:fileId completion:^(NSString *path) {
		@synchronized(sCache) {
			if (generation != sGeneration)
				return;
		}
		if (path.length)
			[self readForFileId:fileId uniqueId:uniqueId path:path];
	}];
}

+ (TGAudioMetadata *)parseFileAtPath:(NSString *)path {
	Class assetClass = TGAVClass(AVURLAsset);
	if (!assetClass)
		return nil;
	if (![[NSFileManager defaultManager] fileExistsAtPath:path])
		return nil;

	AVURLAsset *asset = nil;
	@try {
		asset = [assetClass URLAssetWithURL:[NSURL fileURLWithPath:path] options:nil];
	} @catch (NSException *exception) {
		NSLog(@"audio metadata: cannot open %@: %@", path, exception.reason);
		return nil;
	}
	if (!asset)
		return nil;

	NSString *titleKey = TGAudioMetadataCommonKey("AVMetadataCommonKeyTitle", @"title");
	NSString *artistKey = TGAudioMetadataCommonKey("AVMetadataCommonKeyArtist", @"artist");
	NSString *albumKey = TGAudioMetadataCommonKey("AVMetadataCommonKeyAlbumName", @"albumName");
	NSString *artworkKey = TGAudioMetadataCommonKey("AVMetadataCommonKeyArtwork", @"artwork");

	TGAudioMetadata *parsed = [[TGAudioMetadata alloc] init];
	NSData *artworkData = nil;

	NSArray *items = nil;
	@try {
		items = asset.commonMetadata;
	} @catch (NSException *exception) {
		NSLog(@"audio metadata: cannot read the metadata of %@: %@", path, exception.reason);
		return nil;
	}

	for (AVMetadataItem *item in items) {
		NSString *common = item.commonKey;
		if (!common.length)
			continue;
		if ([common isEqualToString:titleKey])
			parsed.title = TGAudioMetadataTrim(item.value);
		else if ([common isEqualToString:artistKey])
			parsed.performer = TGAudioMetadataTrim(item.value);
		else if ([common isEqualToString:albumKey])
			parsed.album = TGAudioMetadataTrim(item.value);
		else if ([common isEqualToString:artworkKey] && !artworkData)
			artworkData = TGAudioMetadataImageData(item.value);
	}

	if (artworkData.length)
		parsed.artwork = [UIImage imageWithData:artworkData];

	if (!parsed.title && !parsed.performer && !parsed.artwork)
		return nil;
	return parsed;
}

+ (UIImage *)artworkTileOfSide:(CGFloat)side forMetadata:(TGAudioMetadata *)metadata {
	return [self artworkTileOfSide:side cornerRadius:side / 2 scrim:YES forMetadata:metadata];
}

+ (UIImage *)artworkTileOfSide:(CGFloat)side
				  cornerRadius:(CGFloat)cornerRadius
						 scrim:(BOOL)scrim
				   forMetadata:(TGAudioMetadata *)metadata {
	UIImage *source = metadata.artwork;
	if (!source || side <= 0)
		return nil;

	NSString *identity = metadata.uniqueId;
	NSString *key = identity.length
		? [NSString stringWithFormat:@"%@-%.0f-%.0f-%d", identity, side, cornerRadius, scrim ? 1 : 0]
		: nil;
	UIImage *cached = key ? sTiles[key] : nil;
	if (cached)
		return cached;

	UIImage *tile = TGRenderImage(CGSizeMake(side, side), NO, 0, ^{
		[[UIBezierPath bezierPathWithRoundedRect:CGRectMake(0, 0, side, side)
									cornerRadius:cornerRadius] addClip];

		CGSize pixels = source.size;
		CGFloat scale = MAX(side / MAX(pixels.width, (CGFloat)1),
			side / MAX(pixels.height, (CGFloat)1));
		CGSize drawn = CGSizeMake(pixels.width * scale, pixels.height * scale);
		[source drawInRect:CGRectMake((side - drawn.width) / 2, (side - drawn.height) / 2,
							   drawn.width, drawn.height)];

		if (scrim) {
			[[UIColor colorWithWhite:0 alpha:0.3f] set];
			UIRectFillUsingBlendMode(CGRectMake(0, 0, side, side), kCGBlendModeNormal);
		}
	});

	if (tile && key && sTiles.count < 48)
		sTiles[key] = tile;
	return tile;
}

+ (void)flush {
	@synchronized(sCache) {
		sGeneration++;
		[sCache removeAllObjects];
		[sPending removeAllObjects];
		[sRequested removeAllObjects];
		[sTiles removeAllObjects];
	}
}

@end
