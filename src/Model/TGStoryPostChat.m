#import "TGStoryPostChat.h"

@implementation TGStoryPostChat

- (instancetype)initWithChatId:(int64_t)chatId title:(NSString *)title {
	self = [super init];
	if (self) {
		_chatId = chatId;
		_title = [title copy] ?: @"";
	}
	return self;
}

@end
