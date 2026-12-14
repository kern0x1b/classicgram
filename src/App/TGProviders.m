#import "TGProviders.h"
#import "TGCall.h"
#import "TGCapabilities.h"
#import "TGCustomEmojiCache.h"
#import "TGRichText.h"

@implementation TGProviders

+ (void)install {
	TGRichTextSetCustomEmojiImageProvider(^UIImage *(long long customEmojiId) {
		return TGCustomEmojiCachedImage(customEmojiId);
	});
	TGRichTextSetCustomEmojiImageRequester(^(long long customEmojiId) {
		TGCustomEmojiRequestImage(customEmojiId);
	});
	[TGCapabilities setVideoEncoderProbe:^BOOL {
		return [TGCall canSendVideo];
	}];
}

@end
