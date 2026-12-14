#import "TGStoryPostTarget.h"

@implementation TGStoryPostTarget

+ (instancetype)targetWithChatId:(int64_t)chatId title:(NSString *)title {
	TGStoryPostTarget *target = [[TGStoryPostTarget alloc] init];
	target->_chatId = chatId;
	target->_title = title ?: @"";
	return target;
}

@end
