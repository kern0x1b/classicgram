#import "TGInviteLinkService.h"
#import "TGClient+Messages.h"

@implementation TGInviteLinkService

+ (void)sendInviteLinkText:(NSString *)text
					toChat:(int64_t)chatId
				completion:(void (^)(BOOL ok))completion {
	[[TGClient shared] sendText:text
						 toChat:chatId
						 thread:0
					 savedTopic:0
						replyTo:0
						options:nil
					 completion:^(NSDictionary *message) {
		if (completion)
			completion(message.count > 0);
	}];
}

@end
