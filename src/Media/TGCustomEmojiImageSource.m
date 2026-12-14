#import "TGCustomEmojiImageSource.h"
#import "TGCustomEmojiCache.h"

@implementation TGCustomEmojiImageSource

- (UIImage *)imageForCustomEmojiId:(long long)customEmojiId {
	return TGCustomEmojiCachedImage(customEmojiId);
}

- (void)requestImageForCustomEmojiId:(long long)customEmojiId {
	TGCustomEmojiRequestImage(customEmojiId);
}

@end
