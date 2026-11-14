#import "TGClient+Gifs.h"

static NSNumber *TGGifCachedSearchBotUserId = nil;

@implementation TGClient (Gifs)

- (nullable NSNumber *)cachedGifSearchBotUserId {
	return TGGifCachedSearchBotUserId;
}

- (void)setCachedGifSearchBotUserId:(int64_t)userId {
	TGGifCachedSearchBotUserId = @(userId);
}

- (void)resetGifSearchBotCacheForAccountSwitch {
	TGGifCachedSearchBotUserId = nil;
}

@end
