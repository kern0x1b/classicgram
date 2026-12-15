#import "TGPublicForward.h"

@implementation TGPublicForward

+ (instancetype)forwardWithChatId:(int64_t)chatId date:(int32_t)date views:(int32_t)views title:(NSString *)title {
	TGPublicForward *forward = [[TGPublicForward alloc] init];
	forward->_chatId = chatId;
	forward->_date = date;
	forward->_views = views;
	forward->_title = title;
	return forward;
}

@end
