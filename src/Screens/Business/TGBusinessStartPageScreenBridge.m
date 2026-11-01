#import "TGBusinessStartPageScreenBridge.h"
#import "TGClient.h"
#import "TGStrings.h"
#import "TDLib.h"

@implementation TGBusinessStartPageScreenBridge

- (long long)sessionUserId {
	return [[TGClient shared].me[@"id"] longLongValue];
}

- (BOOL)hasSticker:(id)sticker {
	return sticker != nil;
}

- (NSString *)stickerText:(id)sticker {
	NSString *emoji = ((TDSticker *)sticker).emoji;
	return emoji.length ? emoji : TGStr_GroupInfo_SharedMediaNone();
}

- (void)removeSticker {
	self.content.sticker = nil;
}

@end
