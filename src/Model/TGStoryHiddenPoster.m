#import "TGStoryHiddenPoster.h"
#import "TGStrings.h"

@implementation TGStoryHiddenPoster

- (instancetype)initWithSenderId:(int64_t)senderId isChat:(BOOL)isChat name:(NSString *)name {
	self = [super init];
	if (self) {
		_senderId = senderId;
		_isChat = isChat;
		_name = name ?: TGStr_User_DeletedAccount();
	}
	return self;
}

@end
