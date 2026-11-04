#import "TDLib.h"
#import "TGClient.h"
#import "TGClient+ChatList.h"
#import "TGChatService.h"

@implementation TGChatService

+ (void)titleForChatId:(int64_t)chatId completion:(void (^)(NSString *_Nullable title, TDError *_Nullable error))completion {
	NSString *known = [[TGClient shared] cachedTitleForChatId:chatId];
	if (known.length > 0) {
		completion(known, nil);
		return;
	}
	[self chatWithChatId:chatId completion:^(TDChat *chat, TDError *error) {
		if (error != nil) {
			completion(nil, error);
			return;
		}
		if (chat.title.length > 0)
			[[TGClient shared] setCachedTitle:chat.title forChatId:chatId];
		completion(chat.title, nil);
	}];
}

@end
