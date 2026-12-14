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
static uint64_t sIdentitySequence = 0;
static NSUInteger sGeneration = 0;

@interface TGAudioMetadata () {
	uint64_t _identity;
}
@end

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

- (instancetype)init {
	if (!(self = [super init]))
		return nil;
	@synchronized(sCache) {
		_identity = ++sIdentitySequence;
	}
	return self;
}

+ (TGAudioMetadata *)cachedForFileId:(int64_t)fileId {
	if (fileId == 0)
		return nil;
	@synchronized(sCache) {
		return sCache[[NSNumber numberWithLongLong:fileId]];
	}
}

+ (void)readForFileId:(int64_t)fileId path:(NSString *)path {
	if (fileId == 0 || !path.length)
		return;
	NSNumber *key = [NSNumber numberWithLongLong:fileId];
	NSUInteger generation;
	@synchronized(sCache) {
		if (sCache[key] || [sPending containsObject:key])
			return;
		[sPending addObject:key];
		generation = sGeneration;
	}

	dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_LOW, 0), ^{
		TGAudioMetadata *parsed = [self parseFileAtPath:path];
		dispatch_async(dispatch_get_main_queue(), ^{
			@synchronized(sCache) {
				if (generation != sGeneration)
					return;
				[sPending removeObject:key];
				if (!parsed)
					return;
				sCache[key] = parsed;
			}
			[TGAudioMetadataChanged postObject:nil fileId:fileId];
		});
	});
}

+ (void)requestForFileId:(int64_t)fileId {
	if (fileId == 0)
		return;
	NSNumber *key = [NSNumber numberWithLongLong:fileId];
	@synchronized(sCache) {
		if (sCache[key] || [sRequested containsObject:key])
			return;
		[sRequested addObject:key];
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
			[self readForFileId:fileId path:path];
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

	NSString *key = [NSString stringWithFormat:@"%llu-%.0f-%.0f-%d",
		metadata->_identity, side, cornerRadius, scrim ? 1 : 0];
	UIImage *cached = sTiles[key];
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

	if (tile && sTiles.count < 48)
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
