#import "TDLib.h"
#import "TGClient.h"
#import "TGClient+ChatList.h"
#import "TGClient+ChatStore.h"
#import "TGClient+ChatManagement.h"
#import "TGClient+Contacts.h"
#import "TGClient+Forums.h"
#import "TGClient+TypedAnswer.h"
#import "TGChatManagementDerivation.h"
#import "TGChatManagementService.h"
#import "TGGroupService.h"
#import "TGClient+ChatState.h"
#import "TGChatService.h"
#import "TGContactsService.h"
#import "TGFlattenChatManagement.h"
#import "TGAppSettingsBackground.h"
#import "TGStrings.h"
#import "TGLocalization.h"
#import "TGSecretChatService.h"
#import "TGSecretChatDerivation.h"

static TDError *TGChatServiceUnknownError(void) {
	return [[TDError alloc] initWithCode:500 message:TGStr_Login_UnknownError()];
}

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

+ (void)currentSenderForChatId:(int64_t)chatId completion:(void (^)(int64_t senderId, BOOL isChat, TDError *_Nullable error))completion {
	if (!completion)
		return;
	[self chatWithChatId:chatId completion:^(TDChat *chat, TDError *error) {
		if (error) {
			completion(0, NO, error);
			return;
		}
		BOOL isChat = chat.messageSenderId.kind == TDMessageSenderKindMessageSenderChat;
		int64_t senderId = isChat ? ((TDMessageSenderChat *)chat.messageSenderId).chatId
								  : TGCMSenderUserId(chat.messageSenderId);
		completion(senderId, isChat, nil);
	}];
}

+ (void)setSendAsSenderId:(int64_t)senderId isChat:(BOOL)isChat forChatId:(int64_t)chatId completion:(void (^)(TDError *_Nullable error))completion {
	TDMessageSender *sender = isChat
		? [[TDMessageSenderChat alloc] initWithChatId:senderId]
		: [[TDMessageSenderUser alloc] initWithUserId:senderId];
	[self setMessageSenderOkWithChatId:chatId messageSenderId:sender completion:^(__unused BOOL ok, TDError *error) {
		if (completion)
			completion(error);
	}];
}

+ (void)secretChatStatusForChat:(int64_t)chatId
					 completion:(void (^)(NSString *status, TDError *error))completion {
	[TGSecretChatService secretChatForChatId:chatId completion:^(TDSecretChat *secret, TDError *error) {
		if (!completion)
			return;
		if (error != nil) {
			completion(nil, error);
			return;
		}
		switch (TGSecretChatStatusForState(secret.state.kind, secret.isOutbound)) {
			case TGSecretChatStatusNone:
				completion(nil, nil);
				return;
			case TGSecretChatStatusRejected:
				completion(TGStr_DialogList_EncryptionRejected(), nil);
				return;
			case TGSecretChatStatusAwaitingEncryption: {
				NSString *name = [[TGClient shared] nameForUserId:secret.userId];
				completion(TGStr_DialogList_AwaitingEncryption(name.length ? name : TGStr_Notification_UnknownUserListLowercase()), nil);
				return;
			}
			case TGSecretChatStatusProcessing:
				completion(TGStr_DialogList_EncryptionProcessing(), nil);
				return;
			case TGSecretChatStatusUnknown:
				completion(nil, TGSecretChatFailure());
				return;
		}
	}];
}

+ (void)readAllInChat:(int64_t)chatId completion:(void (^)(TDError *_Nullable error))completion {
	[self readAllChatMentionsWithChatId:chatId completion:^(__unused TDOk *mentions, TDError *mentionsError) {
		if (mentionsError != nil) {
			completion(mentionsError);
			return;
		}
		[self readAllChatReactionsWithChatId:chatId completion:^(__unused TDOk *reactions, TDError *reactionsError) {
			if (reactionsError != nil) {
				completion(reactionsError);
				return;
			}
			[self readAllChatPollVotesWithChatId:chatId completion:^(__unused TDOk *pollVotes, TDError *pollVotesError) {
				if (pollVotesError != nil) {
					completion(pollVotesError);
					return;
				}
				[self markChatAsRead:chatId completion:completion];
			}];
		}];
	}];
}

+ (void)supportChatWithCompletion:(void (^)(int64_t chatId, NSString *_Nullable title, TDError *_Nullable error))completion {
	[self supportUserWithCompletion:^(TDUser *user, TDError *error) {
		if (error != nil) {
			completion(0, nil, error);
			return;
		}
		NSString *title = [[NSString stringWithFormat:@"%@ %@", user.firstName, user.lastName]
			stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
		[TGContactsService privateChatWithUserId:user.identifier completion:^(TDChat *chat, TDError *chatError) {
			if (chatError != nil) {
				completion(0, nil, chatError);
				return;
			}
			completion(chat.identifier, title, nil);
		}];
	}];
}

+ (void)setChatBackground:(TDBackground *)background blurred:(BOOL)blurred forChat:(int64_t)chatId onlyForSelf:(BOOL)onlyForSelf completion:(void (^)(TDOk *_Nullable ok, TDError *_Nullable error))completion {
	BOOL isFill = TGASIsFillBackground(background);
	if (!isFill && !background.identifier) {
		completion(nil, TGChatServiceUnknownError());
		return;
	}
	TDInputBackgroundRemote *input = isFill ? nil : [[TDInputBackgroundRemote alloc] initWithBackgroundId:background.identifier];
	[self setChatBackgroundWithChatId:chatId background:input type:TGASTypeForBackground(background, blurred) onlyForSelf:onlyForSelf completion:completion];
}

+ (void)setChatBackgroundAtPath:(NSString *)path blurred:(BOOL)blurred forChat:(int64_t)chatId onlyForSelf:(BOOL)onlyForSelf completion:(void (^)(TDOk *_Nullable ok, TDError *_Nullable error))completion {
	if (path.length == 0) {
		completion(nil, TGChatServiceUnknownError());
		return;
	}
	TDInputBackgroundLocal *background = [[TDInputBackgroundLocal alloc] initWithBackground:[[TDInputFileLocal alloc] initWithPath:path]];
	[self setChatBackgroundWithChatId:chatId background:background type:[[TDBackgroundTypeWallpaper alloc] initWithIsBlurred:blurred isMoving:NO] onlyForSelf:onlyForSelf completion:completion];
}

#pragma mark - send gate

static TDError *TGSendGateFailure(NSString *message) {
	return [[TDError alloc] initWithCode:400 message:message];
}

static int64_t TGSendGateSupergroupId(TDChat *chat) {
	if (chat.type.kind != TDChatTypeKindChatTypeSupergroup)
		return 0;
	return ((TDChatTypeSupergroup *)chat.type).supergroupId;
}

+ (void)canSendInChat:(int64_t)chatId
		   completion:(void (^)(BOOL canSend, BOOL isChannel, TDChatPermissions *permissions, NSInteger slowModeSecondsRemaining, BOOL isMember, BOOL topicClosed, TDError *error))completion {
	TGClient *client = [TGClient shared];
	[client sendFunction:[[TDGetChat alloc] initWithChatId:chatId] typedCompletion:^(TDChat *chat, TDError *error) {
		if (!completion)
			return;
		if (error) {
			completion(NO, NO, nil, 0, YES, NO, error);
			return;
		}
		TDChatType *type = chat.type;
		BOOL isChannel = type.kind == TDChatTypeKindChatTypeSupergroup && ((TDChatTypeSupergroup *)type).isChannel;

		if (type.kind == TDChatTypeKindChatTypePrivate) {
			int64_t peerUserId = ((TDChatTypePrivate *)type).userId;
			[client isUserBlocked:peerUserId completion:^(BOOL blocked, TDError *blockError) {
				if (blockError) {
					completion(NO, NO, nil, 0, YES, NO, blockError);
					return;
				}
				completion(!blocked, NO, !blocked ? TGChatAllPermissions() : nil, 0, YES, NO, nil);
			}];
			return;
		}

		if (type.kind == TDChatTypeKindChatTypeSecret) {
			[TGSecretChatService secretChatForChatId:chatId completion:^(TDSecretChat *secret, TDError *secretError) {
				if (secretError) {
					completion(NO, NO, nil, 0, YES, NO, secretError);
					return;
				}
				BOOL canSend = secret.state.kind == TDSecretChatStateKindSecretChatStateReady;
				completion(canSend, NO, canSend ? TGChatAllPermissions() : nil, 0, YES, NO, nil);
			}];
			return;
		}

		[TGChatManagementService myRightsInChat:chatId completion:^(TDChatMemberStatus *status, TDError *rightsError) {
			if (rightsError) {
				completion(NO, isChannel, nil, 0, YES, NO, rightsError);
				return;
			}
			if (TGChatMemberIsOwner(status)) {
				completion(YES, isChannel, TGChatAllPermissions(), 0, YES, NO, nil);
				return;
			}
			if (TGChatMemberIsAdministrator(status)) {
				BOOL canSend = isChannel ? TGChatMemberRights(status).canPostMessages : YES;
				completion(canSend, isChannel, canSend ? TGChatAllPermissions() : nil, 0, YES, NO, nil);
				return;
			}

			BOOL isMember = TGChatMemberIsMember(status);
			int64_t myId = [client.me[@"id"] longLongValue];
			[TGGroupService permissionsOfUser:myId
								 inGroup:chatId
							  completion:^(TDChatPermissions *permissions, BOOL isRestricted, NSInteger untilDate, TDError *permissionsError) {
								  if (permissionsError) {
									  completion(NO, isChannel, nil, 0, isMember, NO, permissionsError);
									  return;
								  }
								  BOOL canSend = permissions.canSendBasicMessages;
								  int64_t supergroupId = TGSendGateSupergroupId(chat);
								  if (!isChannel && supergroupId) {
									  [client sendFunction:[[TDGetSupergroupFullInfo alloc]
																  initWithSupergroupId:supergroupId]
											  typedCompletion:^(TDSupergroupFullInfo *full, TDError *fullError) {
												  if (fullError) {
													  completion(NO, isChannel, nil, 0, isMember, NO, fullError);
													  return;
												  }
												  [client recordSlowModeDelay:full.slowModeDelay forChat:chatId];
												  completion(canSend, isChannel, nil,
													  TGChatSlowModeSecondsLeft(full.slowModeDelayExpiresIn), isMember, NO, nil);
											  }];
									  return;
								  }
								  [client recordSlowModeDelay:0 forChat:chatId];
								  completion(canSend, isChannel, nil, 0, isMember, NO, nil);
							  }];
		}];
	}];
}

+ (void)canSendInChat:(int64_t)chatId
				topic:(int64_t)topicId
		   completion:(void (^)(BOOL canSend, BOOL isChannel, TDChatPermissions *permissions, NSInteger slowModeSecondsRemaining, BOOL isMember, BOOL topicClosed, TDError *error))completion {
	TGClient *client = [TGClient shared];
	BOOL isForum = [client isForumChat:[client chatForId:chatId]];
	if (topicId == 0 || !isForum) {
		[self canSendInChat:chatId completion:completion];
		return;
	}

	[client forumTopic:(int32_t)topicId inChat:chatId completion:^(TDForumTopic *topic, TDError *error) {
		if (error) {
			if (completion)
				completion(NO, NO, nil, 0, YES, NO, error);
			return;
		}
		BOOL topicClosed = topic.info.isClosed;
		BOOL topicIsOutgoing = topic.info.isOutgoing;
		[TGChatManagementService myRightsInChat:chatId completion:^(TDChatMemberStatus *status, TDError *rightsError) {
			if (rightsError) {
				if (completion)
					completion(NO, NO, nil, 0, YES, NO, rightsError);
				return;
			}
			BOOL canManageTopics = TGChatMemberIsOwner(status) || TGChatMemberRights(status).canManageTopics;
			[self canSendInChat:chatId completion:^(BOOL canSend, BOOL isChannel, TDChatPermissions *permissions, NSInteger slowModeSecondsRemaining, BOOL isMember, BOOL unusedTopicClosed, TDError *sendError) {
				if (sendError) {
					if (completion)
						completion(NO, isChannel, permissions, slowModeSecondsRemaining, isMember, NO, sendError);
					return;
				}
				BOOL canSendDespiteClosed = !topicClosed || topicIsOutgoing || canManageTopics;
				if (completion)
					completion(canSend && canSendDespiteClosed, isChannel, permissions, slowModeSecondsRemaining, isMember, topicClosed, nil);
			}];
		}];
	}];
}

@end
