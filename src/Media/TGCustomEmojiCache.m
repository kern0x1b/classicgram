#import "TGCustomEmojiCache.h"
#import "TGStickerCatalogService.h"
#import "TGStickerDerivation.h"
#import "TGStickerThumbnailCache.h"
#import "TDLib.h"

NSString *const TGCustomEmojiImagesDidChangeNotification = @"TGCustomEmojiImagesDidChangeNotification";

static const CGFloat kTGCustomEmojiSide = 24.0f;

static NSCache *TGCustomEmojiImageMemory(void) {
	static NSCache *cache = nil;
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		cache = [[NSCache alloc] init];
		[cache setCountLimit:256];
	});
	return cache;
}

static NSMutableSet *TGCustomEmojiPending(void) {
	static NSMutableSet *set = nil;
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		set = [[NSMutableSet alloc] init];
	});
	return set;
}

UIImage *TGCustomEmojiCachedImage(long long customEmojiId) {
	if (!customEmojiId)
		return nil;
	return [TGCustomEmojiImageMemory() objectForKey:@(customEmojiId)];
}

static void TGCustomEmojiNotifyChanged(void) {
	[[NSNotificationCenter defaultCenter]
		postNotificationName:TGCustomEmojiImagesDidChangeNotification
					  object:nil];
}

void TGCustomEmojiRequestImage(long long customEmojiId) {
	if (!customEmojiId)
		return;
	NSNumber *key = @(customEmojiId);
	NSMutableSet *pending = TGCustomEmojiPending();
	if (TGCustomEmojiCachedImage(customEmojiId) || [pending containsObject:key])
		return;
	[pending addObject:key];

	[TGStickerCatalogService customEmojiStickersWithIds:@[ key ] completion:^(NSArray *stickers) {
		TDSticker *sticker = [stickers isKindOfClass:[NSArray class]] && stickers.count
			? stickers[0]
			: nil;
		long long thumbId = TGStickerThumbId(sticker);
		long long fileId = thumbId > 0 ? thumbId : TGStickerFileId(sticker);
		NSString *uniqueId = thumbId > 0 ? TGStickerThumbUniqueId(sticker) : TGStickerUniqueId(sticker);

		if (fileId <= 0) {
			[pending removeObject:key];
			return;
		}

		[TGStickerThumbnailCache thumbnailForFileId:fileId uniqueId:uniqueId
											   side:kTGCustomEmojiSide
										 completion:^(UIImage *image) {
											 [pending removeObject:key];
											 if (!image)
												 return;
											 [TGCustomEmojiImageMemory() setObject:image forKey:key];
											 TGCustomEmojiNotifyChanged();
										 }];
	}];
}
