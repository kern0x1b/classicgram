#import "TGSimilarBotsScreenBridge.h"
#import "TGStrings.h"

@implementation TGSimilarBotsScreenBridge {
	int64_t _botUserId;
}

- (instancetype)initWithBotUserId:(int64_t)botUserId {
	self = [super init];
	if (self) {
		_botUserId = botUserId;
	}
	return self;
}

- (long long)sessionBotUserId {
	return _botUserId;
}

- (BOOL)beforeLoadWithCompletion {
	return _botUserId != 0;
}

- (NSString *)countText {
	if (!self.content.bots.count)
		return nil;
	NSInteger count = self.total > 0 ? self.total : (NSInteger)self.content.bots.count;
	return TGStr_Chat_SimilarBotsCount(count);
}

@end
