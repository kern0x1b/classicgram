#import "TGInviteLinkService.h"
#import "TDLib.h"
#import "TGMessageService.h"

@implementation TGInviteLinkService

+ (void)sendInviteLinkText:(NSString *)text
					toChat:(int64_t)chatId
				completion:(void (^)(BOOL ok))completion {
	[TGMessageService sendText:text
						toChat:chatId
					clearDraft:YES
					completion:^(TDMessage *message, TDError *error) {
		if (completion)
			completion(error == nil && message != nil);
	}];
}

@end
