#import "TDLib.h"
#import "TGChatManagementService.h"
#import "TGChatService.h"
#import "TGContactsService.h"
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
	[TGChatManagementService membersJoinedViaPrimaryInviteLinkInChat:chatId limit:limit completion:completion];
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

+ (void)reportUserWithId:(int64_t)userId
				optionId:(NSData *)optionId
					text:(NSString *)text
		  chatCompletion:(void (^)(int64_t chatId))chatCompletion
		reportCompletion:(void (^)(TDReportChatResult *result, TDError *error))reportCompletion {
	[TGContactsService privateChatWithUser:userId completion:^(int64_t chatId, __unused TDError *error) {
		chatCompletion(chatId);
		if (chatId)
			[self reportGroup:chatId optionId:optionId text:text completion:reportCompletion];
	}];
}

+ (void)userDetailsForUser:(int64_t)userId
			userCompletion:(void (^)(TDUser *user, TDError *error))userCompletion
		 profileCompletion:(void (^)(TDUserFullInfo *info, TDError *error))profileCompletion
		   noteCompletion:(void (^)(NSString *note, TDError *error))noteCompletion
   commonGroupsCompletion:(void (^)(NSArray *chats, TDError *error))commonGroupsCompletion
		   requestsIssued:(void (^)(void))requestsIssued {
	[self userInfo:userId completion:^(TDUser *user, TDError *error) {
		userCompletion(user, error);
		if (error)
			return;
		[self userProfile:userId completion:profileCompletion];
		[TGContactsService noteForUser:userId completion:noteCompletion];
		[TGContactsService groupsInCommonWithUser:userId completion:commonGroupsCompletion];
		requestsIssued();
	}];
}

+ (void)contactStateOfUser:(int64_t)userId completion:(void (^)(TDUser *user, TDError *error))completion {
	[TGContactsService userWithUserId:userId completion:completion];
}

+ (void)membersAndProfileOfChat:(int64_t)chatId
			  membersCompletion:(void (^)(NSArray *members, TDError *error))membersCompletion
			  profileCompletion:(void (^)(TGGroupInfo *info, TDError *error))profileCompletion {
	[TGChatManagementService membersOfChat:chatId completion:membersCompletion];
	[self chatProfile:chatId completion:profileCompletion];
}

+ (void)giftsAndBlockedStateForUser:(int64_t)userId
					giftsCompletion:(void (^)(NSArray<TDReceivedGift *> *gifts, TDError *error))giftsCompletion
				  blockedCompletion:(void (^)(BOOL blocked, TDError *error))blockedCompletion {
	[self giftsForUser:userId completion:giftsCompletion];
	[TGContactsService isUserBlocked:userId completion:blockedCompletion];
}

+ (void)photoAndFileCountsInChat:(int64_t)chatId
			photoCountCompletion:(void (^)(NSInteger count))photoCountCompletion
			 fileCountCompletion:(void (^)(NSInteger count))fileCountCompletion {
	[self messageCountInChat:chatId filter:[[TDSearchMessagesFilterPhotoAndVideo alloc] init] completion:photoCountCompletion];
	[self messageCountInChat:chatId filter:[[TDSearchMessagesFilterDocument alloc] init] completion:fileCountCompletion];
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

+ (void)setChat:(int64_t)chatId
 allHistoryAvailable:(BOOL)available
			changed:(void (^)(void))changed
			 actual:(void (^)(BOOL actual, TDError *_Nullable error))actual
		   finished:(void (^)(TDError *_Nullable error))finished {
	[TGChatManagementService setChat:chatId allHistoryAvailable:available completion:^(TDError *error) {
		if (!error) {
			changed();
			[self isAllHistoryAvailableForChat:chatId completion:actual];
		}
		finished(error);
	}];
}

+ (void)discussionGroupForChannel:(int64_t)chatId
						   linked:(int64_t (^)(NSNumber *_Nullable linkedChatId, TDError *_Nullable error))linked
							title:(void (^)(int64_t chatId, NSString *_Nullable title, TDError *_Nullable error))title {
	[self discussionGroupForChannel:chatId completion:^(NSNumber *linkedChatId, TDError *error) {
		int64_t resolve = linked(linkedChatId, error);
		if (!resolve)
			return;
		[TGChatService titleForChatId:resolve completion:^(NSString *_Nullable chatTitle, TDError *_Nullable titleError) {
			title(resolve, chatTitle, titleError);
		}];
	}];
}

+ (void)setDiscussionGroup:(int64_t)discussionChatId
				forChannel:(int64_t)chatId
					changed:(void (^)(void))changed
					  title:(void (^)(int64_t chatId, NSString *_Nullable title, TDError *_Nullable error))title
				   finished:(void (^)(TDError *_Nullable error))finished {
	[self setDiscussionGroup:discussionChatId forChannel:chatId completion:^(TDError *error) {
		if (!error) {
			changed();
			if (discussionChatId)
				[TGChatService titleForChatId:discussionChatId completion:^(NSString *_Nullable chatTitle, TDError *_Nullable titleError) {
					title(discussionChatId, chatTitle, titleError);
				}];
		}
		finished(error);
	}];
}

+ (void)setForumMode:(BOOL)isForum
			 forChat:(int64_t)chatId
		lookupFailed:(void (^)(TDError *_Nullable error))lookupFailed
	   notSupergroup:(void (^)(void))notSupergroup
			changed:(void (^)(void))changed
		  topicRows:(void (^)(NSArray *_Nullable topics, TDError *_Nullable error))topicRows
		   finished:(void (^)(TDError *_Nullable error))finished {
	[self managementInfoForChat:chatId completion:^(TGGroupInfo *info, TDError *error) {
		if (error) {
			lookupFailed(error);
			return;
		}
		if (!info.supergroup) {
			notSupergroup();
			return;
		}
		[self setSupergroup:info.supergroup.identifier isForum:isForum hasTabs:NO completion:^(TDError *setError) {
			if (!setError) {
				changed();
				if (isForum)
					[self forumTopicRowsForChat:chatId completion:topicRows];
			}
			finished(setError);
		}];
	}];
}

+ (void)openSimilarChatFromChatId:(int64_t)chatId openedChatId:(int64_t)openedChatId {
	[[TGClient shared] send:[[TDOpenChatSimilarChat alloc] initWithChatId:chatId openedChatId:openedChatId]];
}

@end
