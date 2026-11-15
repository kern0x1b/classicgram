#import "TGClient.h"

NS_ASSUME_NONNULL_BEGIN

@interface TGClient (Gifs)

- (nullable NSNumber *)cachedGifSearchBotUserId;
- (void)setCachedGifSearchBotUserId:(int64_t)userId;
- (void)resetGifSearchBotCacheForAccountSwitch;

@end

NS_ASSUME_NONNULL_END
