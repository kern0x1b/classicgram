#import "TGBlockedSender.h"

@implementation TGBlockedSender

- (instancetype)initWithSenderId:(int64_t)senderId
						  isChat:(BOOL)isChat
							name:(NSString *)name
						username:(NSString *)username {
	self = [super init];
	if (self) {
		_senderId = senderId;
		_isChat = isChat;
		_name = [name copy];
		_username = [username copy];
	}
	return self;
}

@end
