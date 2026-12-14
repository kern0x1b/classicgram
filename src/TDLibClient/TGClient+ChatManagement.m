#import "TGChatDerivation.h"
#import "TGTDLibErrorCodes.h"
#import "TGPreferences.h"
#import "TGMessageModel.h"
#import "TGChatManagementDerivation.h"
#import "TGClient+ChatStore.h"
#import "TDLib.h"
#import "TDRuntime.h"
#import "TGClient+ChatState.h"
#import "TGUserStatusDerivation.h"
#import "TGStrings.h"
#import "TGChatPositions.h"
#import "TGClient+ChatManagement.h"
#import "TGMessageTopic.h"
#import "TGClient+Contacts.h"
#import "TGClient+Groups.h"
#import "TGClient+Forums.h"
#import "TGClient+Private.h"
#import "TGClient+SecretChats.h"
#import "TGClient+TypedAnswer.h"
#import "TGClient+TDSenders.h"
#import "TGDateUtils.h"
#import "TGFlattenChatManagement.h"
#import "TGFlattenContacts.h"
#import "TGFlattenMessages.h"
#import "TGLocalization.h"
#import "TGTDLibInt64.h"

static TDError *TGCMFailure(NSString *message) {
	return [[TDError alloc] initWithCode:400 message:message];
}

static int64_t TGCMSupergroupIdOf(TDChat *chat) {
	if (chat.type.kind != TDChatTypeKindChatTypeSupergroup)
		return 0;
	return ((TDChatTypeSupergroup *)chat.type).supergroupId;
}

static const NSTimeInterval TGCMLoadChatsRetryDelay = 3.0;

static BOOL TGCMChatIsForum(TGClient *client, int64_t chatId) {
	return [client isForumChat:[client chatForId:chatId]];
}

static void TGCMFinishPrimaryInviteLink(TDChatInviteLink *inviteLink, TDError *error, void (^completion)(NSString *link, TDError *error)) {
	if (!completion)
		return;
	if (error) {
		completion(nil, error);
		return;
	}
	NSString *link = inviteLink.inviteLink;
	if (!link.length) {
		completion(nil, [[TDError alloc] initWithCode:500 message:TGStr_Login_UnknownError()]);
		return;
	}
	completion(link, nil);
}

@implementation TGClient (ChatManagement)

#pragma mark - shared plumbing

- (void)cm_runOk:(TDFunction *)function completion:(void (^)(TDError *error))completion {
	[self sendFunction:function typedCompletion:^(TDOk *ok, TDError *error) {
		if (completion)
			completion(error);
	}];
}

- (void)cm_chat:(int64_t)chatId completion:(void (^)(TDChat *chat, TDError *error))completion {
	[self sendFunction:[[TDGetChat alloc] initWithChatId:chatId] typedCompletion:^(TDChat *chat, TDError *error) {
		if (completion)
			completion(chat, error);
	}];
}

- (void)cm_toggleSupergroupForChat:(int64_t)chatId
						  function:(TDFunction * (^)(int64_t supergroupId))function
						completion:(void (^)(TDError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self cm_chat:chatId completion:^(TDChat *chat, TDError *error) {
		if (error) {
			if (completion)
				completion(error);
			return;
		}
		int64_t supergroupId = TGCMSupergroupIdOf(chat);
		if (!supergroupId) {
			if (completion)
				completion(TGCMFailure(@"Chat is not a supergroup"));
			return;
		}
		[weakSelf cm_runOk:function(supergroupId) completion:completion];
	}];
}

#pragma mark - title, description, photo

#pragma mark - permissions

#pragma mark - slow mode

#pragma mark - supergroup switches

#pragma mark - administrators and own rights

#pragma mark - invite links

#pragma mark - joining by link

#pragma mark - join requests

- (void)joinRequestsForChat:(int64_t)chatId
				 inviteLink:(NSString *)inviteLink
					  query:(NSString *)query
			  offsetRequest:(TDChatJoinRequest *)offset
					  limit:(NSInteger)limit
				 completion:(void (^)(NSArray<TDChatJoinRequest *> *requests, NSInteger total, TDChatJoinRequest *nextOffset, TDError *error))completion {
	[self sendFunction:[[TDGetChatJoinRequests alloc] initWithChatId:chatId inviteLink:inviteLink ?: @""
															   query:query ?: @""
													   offsetRequest:offset
															   limit:(int32_t)(limit > 0 ? limit : 50)]
		typedCompletion:^(TDChatJoinRequests *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(@[], 0, nil, error);
				return;
			}
			completion(result.requests, result.totalCount, result.requests.lastObject, nil);
		}];
}

- (void)processJoinRequestFromUser:(int64_t)userId
							inChat:(int64_t)chatId
						   approve:(BOOL)approve
						completion:(void (^)(TDError *error))completion {
	[self cm_runOk:[[TDProcessChatJoinRequest alloc] initWithChatId:chatId userId:userId approve:approve]
		completion:completion];
}

- (void)pendingJoinRequestCountForChat:(int64_t)chatId
							completion:(void (^)(NSInteger count, TDError *error))completion {
	[self cm_chat:chatId completion:^(TDChat *chat, TDError *error) {
		if (!completion)
			return;
		if (error) {
			completion(0, error);
			return;
		}
		completion(chat.pendingJoinRequests.totalCount, nil);
	}];
}

#pragma mark - send as

- (BOOL)parseMessageSender:(TDMessageSender *)sender
				  senderId:(int64_t *)outSenderId
					isChat:(BOOL *)outIsChat {
	int64_t senderId = 0;
	BOOL isChat = NO;
	BOOL known = NO;
	if ([sender isKindOfClass:TDMessageSenderChat.class]) {
		senderId = ((TDMessageSenderChat *)sender).chatId;
		isChat = YES;
		known = YES;
	} else if ([sender isKindOfClass:TDMessageSenderUser.class]) {
		senderId = ((TDMessageSenderUser *)sender).userId;
		known = YES;
	}
	if (outSenderId)
		*outSenderId = senderId;
	if (outIsChat)
		*outIsChat = isChat;
	return known;
}

#pragma mark - event log

static TDChatEventLogFilters *TGCMEventLogFilters(NSArray *enabled) {
	BOOL (^on)(NSString *) = ^BOOL(NSString *key) {
		return !enabled || [enabled containsObject:key];
	};
	return [[TDChatEventLogFilters alloc] initWithMessageEdits:on(@"messageEdits")
											  messageDeletions:on(@"messageDeletions")
												   messagePins:on(@"messagePins")
												   memberJoins:on(@"memberJoins")
												  memberLeaves:on(@"memberLeaves")
												 memberInvites:on(@"memberInvites")
											  memberPromotions:on(@"memberPromotions")
											memberRestrictions:on(@"memberRestrictions")
											  memberTagChanges:on(@"memberTagChanges")
												   infoChanges:on(@"infoChanges")
												settingChanges:on(@"settingChanges")
											 inviteLinkChanges:on(@"inviteLinkChanges")
											  videoChatChanges:on(@"videoChatChanges")
												  forumChanges:on(@"forumChanges")
										subscriptionExtensions:on(@"subscriptionExtensions")];
}

- (void)eventLogForChat:(int64_t)chatId
				  query:(NSString *)query
			fromEventId:(int64_t)fromEventId
				  limit:(NSInteger)limit
				filters:(NSArray *)filters
				userIds:(NSArray *)userIds
			 completion:(void (^)(NSArray *events, TDError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self sendFunction:[[TDGetChatEventLog alloc] initWithChatId:chatId query:query ?: @""
													 fromEventId:fromEventId
														   limit:(int32_t)(limit > 0 ? limit : 50)
														 filters:TGCMEventLogFilters(filters)
														 userIds:userIds ?: @[]]
		typedCompletion:^(TDChatEvents *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			NSMutableArray *out = [NSMutableArray array];
			for (TDChatEvent *event in result.events) {
				int64_t userId = TGCMSenderUserId(event.memberId);
				NSString *name = userId ? [weakSelf nameForUserId:userId] : nil;
				if (!name.length)
					name = TGStr_Premium_GiftedTitle_Someone();

				TDChatEventAction *action = event.action;
				TDMessage *message = TGCMEventMessage(action);
				int64_t messageAuthorId = TGCMSenderUserId(message.senderId);
				NSString *messageAuthorName = messageAuthorId ? [weakSelf nameForUserId:messageAuthorId] : nil;
				int64_t targetUserId = TGCMEventTargetUserId(action);
				NSString *targetName = targetUserId ? [weakSelf nameForUserId:targetUserId] : nil;

				[out addObject:@{
					@"eventId" : @(event.identifier),
					@"date" : @(event.date),
					@"userId" : @(userId),
					@"name" : name,
					@"action" : TGCMEventActionName(action),
					@"text" : TGCMEventText(action, name, targetName),
					@"messageId" : @(message.identifier),
					@"messageAuthorId" : @(messageAuthorId),
					@"messageAuthorName" : messageAuthorName ?: @"",
					@"canReportNotSpam" : @(TGCMEventCanReportNotSpam(action)),
				}];
			}
			completion(out, nil);
		}];
}

#pragma mark - slow mode

#pragma mark - chat membership and history

- (void)pinnedMessagesForChat:(int64_t)chatId
					   thread:(int64_t)threadId
				   savedTopic:(int64_t)savedTopicId
				   completion:(void (^)(NSArray *messages, TDError *error))completion {
	if (!completion)
		return;
	TDMessageTopic *topic = TGTopicMessageTopic(threadId, 0, savedTopicId, [self isForumChat:[self chatForId:chatId]]);
	[self sendFunction:[[TDSearchChatMessages alloc] initWithChatId:chatId topicId:topic query:@""
														   senderId:nil
													  fromMessageId:0
															 offset:0
															  limit:100
															 filter:[[TDSearchMessagesFilterPinned alloc] init]]
		typedCompletion:^(TDFoundChatMessages *result, TDError *error) {
			if (error) {
				completion(@[], error);
				return;
			}
			NSMutableArray *out = [NSMutableArray array];
			for (TDMessage *message in result.messages) {
				TGMessagePresentation *presentation = [TGMessagePresentation presentationOfMessage:message context:TGCurrentFlattenContext()];
				if (presentation)
					[out insertObject:presentation atIndex:0];
			}
			completion(out, nil);
		}];
}

- (BOOL)isChatMuted:(int64_t)chatId {
	return [self effectiveMutedForChat:[self chatForId:chatId]];
}

- (BOOL)isPrivateChat:(int64_t)chatId {
	return TGChatIsPrivate([self chatForId:chatId]);
}

- (NSInteger)autoDeleteSecondsForChat:(int64_t)chatId {
	return [self chatForId:chatId].messageAutoDeleteTime;
}

- (void)membersOfChat:(int64_t)chatId completion:(void (^)(NSArray *members, TDError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self cm_chat:chatId completion:^(TDChat *chat, TDError *error) {
		if (!completion)
			return;
		if (error) {
			completion(@[], error);
			return;
		}
		void (^collect)(NSArray *) = ^(NSArray *members) {
			TGClient *strongSelf = weakSelf;
			NSMutableArray *out = [NSMutableArray array];
			for (TDChatMember *member in members) {
				int64_t userId = TGCMSenderUserId(member.memberId);
				if (!userId)
					continue;
				[out addObject:@{
					@"id" : @(userId),
					@"name" : [strongSelf nameForUserId:userId] ?: TGStr_Contacts_UnknownName(),
					@"status" : @(TGCMStatusKind(member.status)),
				}];
			}
			completion(out, nil);
		};

		if (chat.type.kind == TDChatTypeKindChatTypeBasicGroup) {
			[weakSelf sendFunction:[[TDGetBasicGroupFullInfo alloc]
									   initWithBasicGroupId:((TDChatTypeBasicGroup *)chat.type).basicGroupId]
				   typedCompletion:^(TDBasicGroupFullInfo *full, TDError *fullError) {
					   if (fullError) {
						   completion(@[], fullError);
						   return;
					   }
					   collect(full.members);
				   }];
			return;
		}
		if (chat.type.kind == TDChatTypeKindChatTypeSupergroup) {
			[weakSelf sendFunction:[[TDGetSupergroupMembers alloc]
									   initWithSupergroupId:((TDChatTypeSupergroup *)chat.type).supergroupId
													 filter:[[TDSupergroupMembersFilterRecent alloc] init]
													 offset:0
													  limit:50]
				   typedCompletion:^(TDChatMembers *result, TDError *membersError) {
					   if (membersError) {
						   completion(@[], membersError);
						   return;
					   }
					   collect(result.members);
				   }];
			return;
		}
		completion(@[], TGCMFailure(@"Chat has no member list"));
	}];
}

#pragma mark - chats

- (void)loadChats {
	if (self.chatListComplete)
		return;
	self.chatsAtLastLoad = self.chatsById.count;
	NSLog(@"TGClient: loadChats attempt %lu (have %lu)",
		(unsigned long)self.loadChatsAttempts + 1,
		(unsigned long)self.chatsById.count);
	__weak typeof(self) weakLoader = self;
	[self sendFunction:[[TDLoadChats alloc] initWithChatList:[[TDChatListMain alloc] init] limit:50]
		typedCompletion:^(TDOk *ok, TDError *error) {
			TGClient *loader = weakLoader;
			if (!loader)
				return;
			if (error.code == TGTDLibErrorCodeNotFound) {
				loader.chatListComplete = YES;
				NSLog(@"TGClient: chat list complete (%lu)",
					(unsigned long)loader.chatsById.count);
				[loader dropChatsMissingFromServerList];
				return;
			}
			if (loader.loadChatsAttempts > 12)
				return;
			if (!error) {
				[loader loadChats];
				return;
			}
			NSLog(@"TGClient: loadChats main list failed: %@", error.message);
			dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(TGCMLoadChatsRetryDelay * NSEC_PER_SEC)),
				dispatch_get_main_queue(), ^{
					if (!loader.chatListComplete)
						[loader loadChats];
				});
		}];
	[self sendFunction:[[TDLoadChats alloc] initWithChatList:[[TDChatListArchive alloc] init] limit:50]
		typedCompletion:^(TDOk *ok, TDError *error) {
			if (error)
				NSLog(@"TGClient: loadChats archive list failed: %@", error.message);
		}];

	self.loadChatsAttempts++;
}

- (void)cacheProfilePhoto:(TDUser *)user {
	if (self.userPhotosById.count > 2000 || self.userPhotoKeysById.count > 2000) {
		[self.userPhotosById removeAllObjects];
		[self.userPhotoKeysById removeAllObjects];
	}

	TDFile *small = user.profilePhoto.small;
	if (small.identifier)
		self.userPhotosById[@(user.identifier)] = @(small.identifier);
	if (small.remote.uniqueId.length)
		self.userPhotoKeysById[@(user.identifier)] = small.remote.uniqueId;
}

- (int64_t)savedMessagesChatId {
	int64_t ownId = self.me.identifier;
	if (ownId != 0)
		return ownId;
	return [TGPreferences savedMessagesChatId];
}

- (void)statusForUser:(int64_t)userId completion:(void (^)(NSString *status, TDError *error))completion {
	[self sendFunction:[[TDGetUser alloc] initWithUserId:userId]
		typedCompletion:^(TDUser *user, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			completion([TGUserPresence presenceForStatus:user.status].text, nil);
		}];
}

- (NSNumber *)photoFileIdForUserId:(int64_t)userId {
	return self.userPhotosById[@(userId)];
}

- (NSString *)photoKeyForUserId:(int64_t)userId {
	return self.userPhotoKeysById[@(userId)];
}

@end
