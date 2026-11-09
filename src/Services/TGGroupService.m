#import "TDLib.h"
#import "TGChatService.h"
#import "TGGroupService.h"

static TDError *TGGroupsFailure(NSString *message) {
	return [[TDError alloc] initWithCode:400 message:message];
}

@implementation TGGroupService

+ (void)supergroupIdForChatId:(int64_t)chatId completion:(void (^)(int64_t supergroupId, TDError *error))completion {
	[TGChatService chatWithChatId:chatId completion:^(TDChat *chat, TDError *error) {
		if (error) {
			completion(0, error);
			return;
		}
		if (chat.type.kind != TDChatTypeKindChatTypeSupergroup) {
			completion(0, [[TDError alloc] initWithCode:400 message:@"CHAT_NOT_SUPERGROUP"]);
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

+ (void)defaultPermissionsInGroup:(int64_t)chatId completion:(void (^)(TDChatPermissions *permissions, TDError *error))completion {
	[TGChatService chatWithChatId:chatId completion:^(TDChat *chat, TDError *error) {
		if (error) {
			completion(nil, error);
			return;
		}
		if (!chat.permissions) {
			completion(nil, TGGroupsFailure(@"Chat has no default permissions"));
			return;
		}
		completion(chat.permissions, nil);
	}];
}

+ (void)primaryInviteLinkForGroup:(int64_t)chatId completion:(void (^)(TDChatInviteLink *link, TDError *error))completion {
	[self inviteLinkOfFullInfoForChat:chatId completion:^(TDChatInviteLink *existing, TDError *error) {
		if (error) {
			completion(nil, error);
			return;
		}
		if (existing.inviteLink.length) {
			completion(existing, nil);
			return;
		}
		[self replacePrimaryInviteLinkForGroup:chatId completion:completion];
	}];
}

+ (void)inviteLinkOfFullInfoForChat:(int64_t)chatId completion:(void (^)(TDChatInviteLink *link, TDError *error))completion {
	[TGChatService chatWithChatId:chatId completion:^(TDChat *chat, TDError *error) {
		if (error) {
			completion(nil, error);
			return;
		}
		if (chat.type.kind == TDChatTypeKindChatTypeBasicGroup) {
			int64_t basicGroupId = ((TDChatTypeBasicGroup *)chat.type).basicGroupId;
			[self basicGroupFullInfoWithBasicGroupId:basicGroupId completion:^(TDBasicGroupFullInfo *full, TDError *fullError) {
				if (fullError) {
					completion(nil, fullError);
					return;
				}
				completion(full.inviteLink, nil);
			}];
			return;
		}
		if (chat.type.kind != TDChatTypeKindChatTypeSupergroup) {
			completion(nil, TGGroupsFailure(@"Chat is not a group"));
			return;
		}
		int64_t supergroupId = ((TDChatTypeSupergroup *)chat.type).supergroupId;
		[self supergroupFullInfoWithSupergroupId:supergroupId completion:^(TDSupergroupFullInfo *full, TDError *fullError) {
			if (fullError) {
				completion(nil, fullError);
				return;
			}
			completion(full.inviteLink, nil);
		}];
	}];
}

@end
