#import "TDLib.h"
#import "TGChatService.h"
#import "TGClient.h"
#import "TGGroupInfo.h"
#import "TGGroupService.h"
#import "TGProfileService.h"
#import "TGClient+ChatManagement.h"
#import "TGClient+Account.h"
#import "TGClient+TDSenders.h"
#import "TGAccountDerivation.h"
#import "TGStrings.h"

static TDError *TGProfileFailure(void) {
	return [[TDError alloc] initWithCode:500 message:TGStr_Login_UnknownError()];
}

static void TGProfileBasicGroupInfo(TDChat *chat, void (^completion)(TGGroupInfo *_Nullable info, TDError *_Nullable error)) {
	int64_t basicGroupId = ((TDChatTypeBasicGroup *)chat.type).basicGroupId;
	[[TGClient shared] tdGetBasicGroupFullInfoWithBasicGroupId:basicGroupId completion:^(TDBasicGroupFullInfo *full, TDError *fullError) {
		if (fullError) {
			completion(nil, fullError);
			return;
		}
		if (!full) {
			completion(nil, TGProfileFailure());
			return;
		}
		completion([[TGGroupInfo alloc] initWithChat:chat supergroup:nil supergroupFullInfo:nil basicGroupFullInfo:full], nil);
	}];
}

static void TGProfileSupergroupInfo(TDChat *chat, void (^completion)(TGGroupInfo *_Nullable info, TDError *_Nullable error)) {
	int64_t supergroupId = ((TDChatTypeSupergroup *)chat.type).supergroupId;
	[[TGClient shared] tdGetSupergroupWithSupergroupId:supergroupId completion:^(TDSupergroup *supergroup, TDError *groupError) {
		if (groupError) {
			completion(nil, groupError);
			return;
		}
		if (!supergroup) {
			completion(nil, TGProfileFailure());
			return;
		}
		[[TGClient shared] tdGetSupergroupFullInfoWithSupergroupId:supergroupId completion:^(TDSupergroupFullInfo *full, TDError *fullError) {
			if (fullError) {
				completion(nil, fullError);
				return;
			}
			if (!full) {
				completion(nil, TGProfileFailure());
				return;
			}
			completion([[TGGroupInfo alloc] initWithChat:chat supergroup:supergroup supergroupFullInfo:full basicGroupFullInfo:nil], nil);
		}];
	}];
}

@implementation TGProfileService

+ (void)membersJoinedViaPrimaryInviteLinkInChat:(int64_t)chatId
										  limit:(NSInteger)limit
									 completion:(void (^)(NSArray<TDChatInviteLinkMember *> *members, NSInteger total, TDError *error))completion {
	TGClient *client = [TGClient shared];
	[client membersJoinedViaPrimaryInviteLinkInChat:chatId limit:limit completion:completion];
}

+ (void)openSimilarChat:(int64_t)openedChatId fromChat:(int64_t)chatId {
	[[TGClient shared] tdOpenChatSimilarChatWithChatId:chatId openedChatId:openedChatId completion:nil];
}

+ (void)profileAudiosForUser:(int64_t)userId
					  offset:(NSInteger)offset
					   limit:(NSInteger)limit
				  completion:(void (^)(NSArray<TDAudio *> *audios, TDError *error))completion {
	[[TGClient shared] profileAudiosForUser:userId offset:offset limit:limit
								 completion:^(TDAudios *audios, TDError *error) {
									 if (completion)
										 completion(error ? nil : audios.audios, error);
								 }];
}

+ (void)giftsForUser:(int64_t)userId completion:(void (^)(NSArray<TDReceivedGift *> *gifts, TDError *error))completion {
	[[TGClient shared] giftsForUser:userId completion:^(TDReceivedGifts *gifts, TDError *error) {
		if (completion)
			completion(error ? nil : TGAccountGiftsPinnedFirst(gifts), error);
	}];
}

+ (void)channelSignaturesForChat:(int64_t)chatId
					  completion:(void (^)(TDSupergroup *_Nullable group, TDError *_Nullable error))completion {
	[TGGroupService supergroupIdForChatId:chatId completion:^(int64_t supergroupId, TDError *error) {
		if (error) {
			completion(nil, error);
			return;
		}
		[[TGClient shared] tdGetSupergroupWithSupergroupId:supergroupId completion:^(TDSupergroup *group, TDError *groupError) {
			if (groupError) {
				completion(nil, groupError);
				return;
			}
			if (!group) {
				completion(nil, TGProfileFailure());
				return;
			}
			completion(group, nil);
		}];
	}];
}

+ (void)managementInfoForChat:(int64_t)chatId
				   completion:(void (^)(TGGroupInfo *_Nullable info, TDError *_Nullable error))completion {
	[TGChatService chatWithChatId:chatId completion:^(TDChat *chat, TDError *error) {
		if (error) {
			completion(nil, error);
			return;
		}
		if (chat.type.kind == TDChatTypeKindChatTypeBasicGroup) {
			TGProfileBasicGroupInfo(chat, completion);
		} else if (chat.type.kind == TDChatTypeKindChatTypeSupergroup) {
			TGProfileSupergroupInfo(chat, completion);
		} else {
			completion([[TGGroupInfo alloc] initWithChat:chat supergroup:nil supergroupFullInfo:nil basicGroupFullInfo:nil], nil);
		}
	}];
}

+ (void)chatProfile:(int64_t)chatId
		 completion:(void (^)(TGGroupInfo *_Nullable info, TDError *_Nullable error))completion {
	[self managementInfoForChat:chatId completion:^(TGGroupInfo *info, TDError *error) {
		if (error) {
			completion(nil, error);
			return;
		}
		TDChatType *type = info.chat.type;
		if (type.kind != TDChatTypeKindChatTypeBasicGroup && type.kind != TDChatTypeKindChatTypeSupergroup) {
			completion(nil, TGProfileFailure());
			return;
		}
		completion(info, nil);
	}];
}

+ (void)setChat:(int64_t)chatId autoDeleteSeconds:(NSInteger)seconds completion:(void (^)(TDError *error))completion {
	[self setChatMessageAutoDeleteTimeWithChatId:chatId messageAutoDeleteTime:(int32_t)seconds completion:^(__unused TDOk *ok, TDError *error) {
		completion(error);
	}];
}

+ (void)groupMemberCount:(int64_t)chatId completion:(void (^)(NSInteger count, TDError *error))completion {
	[TGGroupService groupInfoForChatId:chatId completion:^(__unused TDChat *chat, __unused TDBasicGroup *basicGroup, __unused TDBasicGroupFullInfo *basicGroupFullInfo, TDSupergroup *supergroup, TDSupergroupFullInfo *supergroupFullInfo, TDError *error) {
		if (!completion)
			return;
		if (error) {
			completion(0, error);
			return;
		}
		completion(supergroup ? supergroupFullInfo.memberCount : basicGroup.memberCount, nil);
	}];
}

@end
