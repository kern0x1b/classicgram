#import "TDLib.h"
#import "TGGroupService+Facade.h"
#import "TGGroupService.h"

@implementation TGGroupService

+ (void)supergroupIdForChatId:(int64_t)chatId completion:(void (^)(int64_t supergroupId, TDError *error))completion {
	[self chatWithChatId:chatId completion:^(TDChat *chat, TDError *error) {
		if (error) {
			completion(0, error);
			return;
		}
		if (chat.type.kind != TDChatTypeKindChatTypeSupergroup) {
			completion(0, [[TDError alloc] initWithCode:400 message:@"Chat is not a supergroup"]);
			return;
		}
		completion(((TDChatTypeSupergroup *)chat.type).supergroupId, nil);
	}];
}

+ (void)setUsername:(NSString *)username forChatId:(int64_t)chatId completion:(void (^)(TDOk *result, TDError *error))completion {
	[self supergroupIdForChatId:chatId completion:^(int64_t supergroupId, TDError *error) {
		if (error) {
			completion(nil, error);
			return;
		}
		[self setUsernameWithSupergroupId:supergroupId username:username completion:completion];
	}];
}

+ (void)setUsername:(NSString *)username active:(BOOL)active forChatId:(int64_t)chatId completion:(void (^)(TDOk *result, TDError *error))completion {
	[self supergroupIdForChatId:chatId completion:^(int64_t supergroupId, TDError *error) {
		if (error) {
			completion(nil, error);
			return;
		}
		[self toggleUsernameIsActiveWithSupergroupId:supergroupId username:username isActive:active completion:completion];
	}];
}

+ (void)reorderUsernames:(NSArray<NSString *> *)usernames forChatId:(int64_t)chatId completion:(void (^)(TDOk *result, TDError *error))completion {
	[self supergroupIdForChatId:chatId completion:^(int64_t supergroupId, TDError *error) {
		if (error) {
			completion(nil, error);
			return;
		}
		[self reorderActiveUsernamesWithSupergroupId:supergroupId usernames:usernames completion:completion];
	}];
}

@end
