#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (AnimatedEmoji)
- (void)presentAnimatedEmojiLottieEffectAtPath:(NSString *)path;
- (void)presentAnimatedEmojiStaticEffectAtPath:(NSString *)path;
- (void)playAnimatedEmojiSticker:(long long)stickerFileId animated:(BOOL)isAnimated;
- (void)installAnimatedEmojiHandler;
- (void)playAnimatedEmojiEffectFor:(int64_t)messageId;

@end
