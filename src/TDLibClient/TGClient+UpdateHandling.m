#import "TGChatDerivation.h"
#import "TGNotificationCatalog.h"
#import "TDObject+Decode.h"
#import "TGClient+SavedMessages.h"
#import "TGDecodeFault.h"
#import "TGPreferences.h"
#import "TGClient+ChatStore.h"
#import "TGFloodWaitNotice.h"
#import "TGClient+MessageContent.h"
#import "TGCacheTrim.h"
#import "TGUserDisplayName.h"
#import "TGRequestExpiry.h"
#import "TGClient+Private.h"
#import "TGAuthErrorMessage.h"
#import "TGAccountDerivation.h"
#import "TGServiceNotificationAlert.h"
#import "TGClient+Storage.h"
#import "TGClient+ChatState.h"
#import "TGClient+ChatManagement.h"
#import "TGFlattenChatState.h"
#import "TGTDLibInt64.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGChatActionPhraseComposer.h"
#import "TGClient+Network.h"
#import "TGClient+ChatList.h"
#import "TGFlattenChatList.h"
#import "TGClient+Notifications.h"
#import "TGClient+Stories.h"
#import "TGClient+Reactions.h"
#import "TGClient+Payments.h"
#import "TGClient+Bots.h"
#import "TGClient+Contacts.h"
#import "TGClient+Forums.h"
#import "TGClient+AppSettings.h"
#import "TGClient+UserStatus.h"
#import "TGClient+Account.h"
#import "TGClient+Privacy.h"
#import "TGClient+Messages.h"
#import "TGClient+DirectMessages.h"
#import "TGClient+WebLinks.h"
#import "TGClient+AiWriting.h"
#import "TGClient+SecretChats.h"
#import "TGClient+Premium.h"
#import "TGClient+TDSenders.h"
#import "TGFlattenContext.h"
#import "TGCall.h"
#import "TGBackgroundSession.h"
#import "TGDiskCache.h"
#import "TGDatabaseEncryptionKey.h"
#import "TGAccountManager.h"
#import "TGRemoteImageView.h"
#import "AppDelegate.h"
#import "TGAppSettingsBackground.h"
#import "TGTheme.h"
#import <UIKit/UIKit.h>
#import "TGBase64.h"
#import "TGUpdateRoute.h"
#import "TDLib.h"
#import "TDRegistry.h"
#include "api_id.h"

static const NSTimeInterval kRequestSweepInterval = 30.0;

static void TGPostChatAction(TGClient *client, int64_t chatId, int64_t topicId, NSString *action) {
	NSMutableDictionary *info = [NSMutableDictionary dictionary];
	info[TGChatActionChatIdKey] = @(chatId);
	info[TGChatActionTopicIdKey] = @(topicId);
	if (action)
		info[TGChatActionTextKey] = action;
	[[NSNotificationCenter defaultCenter]
		postNotificationName:TGChatActionDidChangeNotification
					  object:client
					userInfo:info];
}

static void TGPostForumTopicChange(TGClient *client, int64_t chatId, int32_t topicId) {
	NSDictionary *info = @{
		TGForumTopicChatIdKey : @(chatId),
		TGForumTopicTopicIdKey : @(topicId),
	};
	[[NSNotificationCenter defaultCenter]
		postNotificationName:TGForumTopicDidChangeNotification
					  object:client
					userInfo:info];
}

static int64_t TGChatActionSenderId(TDMessageSender *sender) {
	if (sender.kind == TDMessageSenderKindMessageSenderUser)
		return ((TDMessageSenderUser *)sender).userId;
	if (sender.kind == TDMessageSenderKindMessageSenderChat)
		return ((TDMessageSenderChat *)sender).chatId;
	return 0;
}

static BOOL TGChatActionSenderIsChat(TDMessageSender *sender) {
	return sender.kind == TDMessageSenderKindMessageSenderChat;
}

static int64_t TGChatActionTopicId(TDMessageTopic *topic) {
	if (topic.kind == TDMessageTopicKindMessageTopicForum)
		return ((TDMessageTopicForum *)topic).forumTopicId;
	if (topic.kind == TDMessageTopicKindMessageTopicThread)
		return ((TDMessageTopicThread *)topic).messageThreadId;
	if (topic.kind == TDMessageTopicKindMessageTopicDirectMessages)
		return ((TDMessageTopicDirectMessages *)topic).directMessagesChatTopicId;
	if (topic.kind == TDMessageTopicKindMessageTopicSavedMessages)
		return ((TDMessageTopicSavedMessages *)topic).savedMessagesTopicId;
	return 0;
}

static NSString *TGChatActionBarePhraseForKind(TDChatAction *action) {
	TDChatActionKind kind = action.kind;
	if (kind == TDChatActionKindChatActionTyping)
		return TGChatActionTypingVerb();
	if (kind == TDChatActionKindChatActionRecordingVoiceNote)
		return TGStr_Chat_RecordingAudioVerb();
	if (kind == TDChatActionKindChatActionRecordingVideoNote ||
		kind == TDChatActionKindChatActionRecordingVideo)
		return TGStr_Chat_RecordingVideoVerb();
	if (kind == TDChatActionKindChatActionUploadingPhoto)
		return TGStr_Chat_UploadingPhotoVerb();
	if (kind == TDChatActionKindChatActionUploadingDocument || kind == TDChatActionKindChatActionUploadingVideo ||
		kind == TDChatActionKindChatActionUploadingVideoNote || kind == TDChatActionKindChatActionUploadingVoiceNote)
		return TGStr_Chat_UploadingFileVerb();
	if (kind == TDChatActionKindChatActionChoosingSticker)
		return TGStr_Chat_ChoosingStickerVerb();
	if (kind == TDChatActionKindChatActionChoosingLocation)
		return TGStr_Chat_ChoosingLocationVerb();
	if (kind == TDChatActionKindChatActionChoosingContact)
		return TGStr_Chat_ChoosingContactVerb();
	if (kind == TDChatActionKindChatActionStartPlayingGame)
		return TGStr_Chat_PlayingGameVerb();
	if (kind == TDChatActionKindChatActionWatchingAnimations)
		return TGStr_Chat_WatchingAnimationsVerb();
	return nil;
}

static NSArray *TGChatActionSortedSenderKeys(NSDictionary *actionsBySender) {
	return [actionsBySender.allKeys sortedArrayUsingComparator:
			^NSComparisonResult(NSNumber *a, NSNumber *b) {
				double ta = [actionsBySender[a][@"timestamp"] doubleValue];
				double tb = [actionsBySender[b][@"timestamp"] doubleValue];
				if (ta != tb)
					return ta < tb ? NSOrderedAscending : NSOrderedDescending;
				return [a compare:b];
			}];
}

static NSDictionary *TGChatActionFlattenTopics(NSDictionary *actionsByTopic) {
	if (!actionsByTopic.count)
		return nil;
	NSMutableDictionary *flat = [NSMutableDictionary dictionary];
	for (NSDictionary *topicActions in actionsByTopic.allValues) {
		for (NSNumber *senderKey in topicActions) {
			NSDictionary *entry = topicActions[senderKey];
			NSDictionary *existing = flat[senderKey];
			double timestamp = [entry[@"timestamp"] doubleValue];
			double existingTimestamp = [existing[@"timestamp"] doubleValue];
			if (!existing || timestamp >= existingTimestamp)
				flat[senderKey] = entry;
		}
	}
	return flat;
}

static NSString *TGChatActionSenderName(TGClient *client, int64_t senderId, BOOL isChat) {
	if (isChat) {
		NSString *title = [client chatForId:senderId].title;
		return [title isKindOfClass:NSString.class] ? title : @"";
	}
	return [client nameForUserId:senderId] ?: @"";
}

static NSString *TGChatActionDisplayPhrase(TGClient *client, BOOL isGroup, NSDictionary *actionsBySender) {
	if (!actionsBySender.count)
		return @"";

	NSArray *senderKeys = TGChatActionSortedSenderKeys(actionsBySender);
	NSDictionary *firstEntry = actionsBySender[senderKeys.firstObject];

	if (!isGroup)
		return firstEntry[@"phrase"] ?: @"";

	NSUInteger neededNames = MIN(senderKeys.count, (NSUInteger)2);
	NSMutableArray *displayNames = [NSMutableArray arrayWithCapacity:neededNames];
	for (NSUInteger i = 0; i < neededNames; i++) {
		NSNumber *key = senderKeys[i];
		NSDictionary *entry = actionsBySender[key];
		int64_t senderId = [key longLongValue];
		BOOL isChat = [entry[@"isChat"] boolValue];
		NSString *name = TGChatActionSenderName(client, senderId, isChat);
		if (name.length) {
			[displayNames addObject:name];
			continue;
		}
		if (!isChat) {
			__weak TGClient *weakClient = client;
			[client ensureUserName:senderId completion:^{
				[weakClient rebuildChats];
			}];
		}
		if (senderKeys.count == 1)
			return firstEntry[@"phrase"] ?: @"";
		return TGStr_Chat_TypingMultipleUsers((NSInteger)senderKeys.count);
	}

	NSMutableArray *allPhrases = [NSMutableArray arrayWithCapacity:senderKeys.count];
	for (NSNumber *key in senderKeys)
		[allPhrases addObject:actionsBySender[key][@"phrase"] ?: @""];

	return TGComposeChatActionDisplayPhrase(displayNames, allPhrases);
}

static void TGPostMessageChange(TGClient *client, int64_t chatId, TGMessagePresentation *message, int64_t deletedId) {
	NSMutableDictionary *info = [NSMutableDictionary dictionary];
	info[TGMessageChatIdKey] = @(chatId);
	if (message)
		info[TGMessageDataKey] = message;
	if (deletedId)
		info[TGMessageDeletedIdKey] = @(deletedId);
	[[NSNotificationCenter defaultCenter]
		postNotificationName:TGMessageDidChangeNotification
					  object:client
					userInfo:info];
}

static void TGPostNotificationUpdate(TDUpdate *update) {
	[[NSNotificationCenter defaultCenter]
		postNotificationName:TGNotificationUpdateNotification
					  object:update.rawJSON];
}

@implementation TGClient (UpdateHandling)

#pragma mark - updates

- (void)failPendingRequests:(NSString *)reason {
	if (!self.pendingRequests.count)
		return;
	NSArray *entries = [self.pendingRequests allValues];
	[self.pendingRequests removeAllObjects];
	NSDictionary *error = @{@"@type" : @"error",
		@"code" : @(500),
		@"message" : reason ?: @"request abandoned"};
	for (NSDictionary *entry in entries) {
		void (^completion)(NSDictionary *) = entry[@"block"];
		if (completion)
			completion(error);
	}
}

- (void)startPendingSweepTimer {
	if (![NSThread isMainThread]) {
		__weak typeof(self) weakSelf = self;
		dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf startPendingSweepTimer]; });
		return;
	}
	if (self.pendingSweepTimer)
		return;
	self.pendingSweepTimer = [NSTimer scheduledTimerWithTimeInterval:kRequestSweepInterval
															  target:self
															selector:@selector(sweepPendingRequestsOnTimer)
															userInfo:nil
															 repeats:YES];
}

- (void)sweepPendingRequestsOnTimer {
	if (!self.pendingRequests.count) {
		[self.pendingSweepTimer invalidate];
		self.pendingSweepTimer = nil;
		return;
	}
	self.lastPendingSweep = 0;
	[self sweepPendingRequests];
}

- (void)sweepPendingRequests {
	NSTimeInterval now = [NSDate timeIntervalSinceReferenceDate];
	if (now - self.lastPendingSweep < kRequestSweepInterval)
		return;
	self.lastPendingSweep = now;
	if (!self.pendingRequests.count)
		return;

	NSMutableArray *expired = [NSMutableArray array];
	for (NSString *key in TGExpiredRequestKeys(self.pendingRequests, now)) {
		NSDictionary *entry = self.pendingRequests[key];
		if (entry)
			[expired addObject:entry];
		[self.pendingRequests removeObjectForKey:key];
	}
	if (!expired.count)
		return;

	NSDictionary *error = @{@"@type" : @"error",
		@"code" : @(500),
		@"message" : @"request timed out"};
	for (NSDictionary *entry in expired) {
		void (^completion)(NSDictionary *) = entry[@"block"];
		if (completion)
			completion(error);
	}
}

- (void)handleUpdate:(NSDictionary *)obj {
	[self sweepPendingRequests];

	if (TGPerfLogging()) {
		NSString *rtype = [obj[@"@type"] isKindOfClass:NSString.class] ? obj[@"@type"] : @"?";
		BOOL isResponse = [obj[@"@extra"] isKindOfClass:NSString.class];
		NSString *key = isResponse ? [rtype stringByAppendingString:@" (response)"] : rtype;
		[self.bridgeCountsLock lock];
		NSNumber *n = self.bridgeRecvCounts[key];
		self.bridgeRecvCounts[key] = @(n.unsignedIntegerValue + 1);
		[self.bridgeCountsLock unlock];
	}

	NSString *extra = obj[@"@extra"];
	if ([extra isKindOfClass:NSString.class]) {
		NSDictionary *entry = self.pendingRequests[extra];
		void (^completion)(NSDictionary *) = entry[@"block"];
		if (completion) {
			[self.pendingRequests removeObjectForKey:extra];
			[self announceFloodWaitIn:obj];
			completion(obj);
			return;
		}
	}
	NSString *type = obj[@"@type"];

	static NSMutableSet *seen = nil;
	if (!seen)
		seen = [NSMutableSet set];
	if (type && ![seen containsObject:type]) {
		[seen addObject:type];
		NSLog(@"TGClient: first %@", type);
	}

	TDUpdateKind kind = TDUpdateKindForTypeName(type);
	if (kind != TDUpdateKindUnknown) {
		TDUpdate *update = [TDUpdate decodeJSON:obj source:TGDecodeSourceUpdate];
		if (update)
			[self dispatchUpdate:obj typed:update group:TGUpdateGroupForKind(kind)];
		return;
	}
	Class target = [type isKindOfClass:NSString.class] ? TDClassForTypeName(type) : Nil;
	if (target == TDError.class) {
		TDError *error = [TDError decodeJSON:obj source:TGDecodeSourceUpdate];
		if (error)
			[self handleErrorObject:error];
		return;
	}
	if (target == TDUser.class && obj[@"phone_number"]) {
		TDUser *user = [TDUser decodeJSON:obj source:TGDecodeSourceUpdate];
		if (user)
			[self handleMeUser:user];
	}
}

static void (^TGUpdateDispatchProbe)(TGUpdateGroup group);

void TGUpdateSetDispatchProbe(void (^probe)(TGUpdateGroup group)) {
	TGUpdateDispatchProbe = [probe copy];
}

- (void)dispatchUpdate:(NSDictionary *)obj typed:(TDUpdate *)typed group:(TGUpdateGroup)group {
	if (TGUpdateDispatchProbe)
		TGUpdateDispatchProbe(group);
	switch (group) {
		case TGUpdateGroupNone:
		case TGUpdateGroupIgnored:
			break;
		case TGUpdateGroupSavedMessages:
			[self applySavedMessagesUpdate:typed];
			break;
		case TGUpdateGroupNotification:
			TGPostNotificationUpdate(typed);
			break;
		case TGUpdateGroupNotifyingScopeSettings:
			TGPostNotificationUpdate(typed);
			[self applyScopeNotificationSettingsUpdate:(TDUpdateScopeNotificationSettings *)typed];
			break;
		case TGUpdateGroupNotifyingChatState:
			TGPostNotificationUpdate(typed);
			[self applyChatUpdate:typed];
			break;
		case TGUpdateGroupNotifyingUnreadMessageCount: {
			TGPostNotificationUpdate(typed);
			TDUpdateUnreadMessageCount *update = (TDUpdateUnreadMessageCount *)typed;
			TGChatListId listId = 0;
			if (!TGChatListIdFromTD(update.chatList, &listId))
				break;
			[[NSNotificationCenter defaultCenter]
				postNotificationName:TGUnreadMessageCountDidChangeNotification
							  object:self
							userInfo:@{
								@"listId" : @(listId),
								@"unreadCount" : @(update.unreadCount),
								@"unmutedUnreadCount" : @(update.unreadUnmutedCount)
							}];
			break;
		}
		case TGUpdateGroupServiceNotification: {
			NSDictionary *alert = TGServiceNotificationAlert((TDUpdateServiceNotification *)typed);
			if (alert)
				[[NSNotificationCenter defaultCenter]
					postNotificationName:TGServiceNotificationDidArriveNotification
								  object:nil
								userInfo:alert];
			break;
		}
		case TGUpdateGroupAuthorizationState:
			[self handleAuthState:((TDUpdateAuthorizationState *)typed).authorizationState];
			break;
		case TGUpdateGroupReactionNotificationSettings:
			[self applyReactionNotificationSettingsUpdate:(TDUpdateReactionNotificationSettings *)typed];
			break;
		case TGUpdateGroupAutosaveSettings:
			[self applyAutosaveSettingsUpdate:(TDUpdateAutosaveSettings *)typed];
			break;
		case TGUpdateGroupUser:
			[self handleUpdateUser:(TDUpdateUser *)typed];
			break;
		case TGUpdateGroupUserFullInfo:
			[self handleUpdateUserFullInfo:(TDUpdateUserFullInfo *)typed];
			break;
		case TGUpdateGroupContactCloseBirthdays:
			[self handleUpdateContactCloseBirthdays:(TDUpdateContactCloseBirthdays *)typed];
			break;
		case TGUpdateGroupNewMessage:
			[self handleUpdateNewMessage:(TDUpdateNewMessage *)typed];
			break;
		case TGUpdateGroupMessageContent:
			[self handleUpdateMessageContent:typed];
			break;
		case TGUpdateGroupMessageSendResult:
			[self handleUpdateMessageSent:typed];
			break;
		case TGUpdateGroupDeleteMessages:
			[self handleUpdateDeleteMessages:(TDUpdateDeleteMessages *)typed];
			break;
		case TGUpdateGroupNewChat: {
			TDChat *chat = ((TDUpdateNewChat *)typed).chat;
			if (chat)
				[self mergeChat:chat];
			break;
		}
		case TGUpdateGroupChatState:
			[self applyChatUpdate:typed];
			break;
		case TGUpdateGroupPoll:
			[self handleUpdatePoll:(TDUpdatePoll *)typed];
			break;
		case TGUpdateGroupMessageInteractionInfo:
			[self handleUpdateMessageInteractionInfo:(TDUpdateMessageInteractionInfo *)typed];
			break;
		case TGUpdateGroupMessageIsPinned:
			[[NSNotificationCenter defaultCenter]
				postNotificationName:TGChatPinnedMessagesDidChangeNotification
							  object:@(TGChatIdOfChatUpdate(typed))];
			break;
		case TGUpdateGroupUnreadMentions: {
			[self applyChatUpdate:typed];
			[[NSNotificationCenter defaultCenter]
				postNotificationName:TGChatUnreadMentionsDidChangeNotification
							  object:@(TGChatIdOfChatUpdate(typed))];
			break;
		}
		case TGUpdateGroupUnreadReactions: {
			[self applyChatUpdate:typed];
			[[NSNotificationCenter defaultCenter]
				postNotificationName:TGChatUnreadReactionsDidChangeNotification
							  object:@(TGChatIdOfChatUpdate(typed))];
			break;
		}
		case TGUpdateGroupMessageAutoDeleteTime: {
			[self applyChatUpdate:typed];
			[[NSNotificationCenter defaultCenter]
				postNotificationName:TGChatMessageAutoDeleteTimeDidChangeNotification
							  object:@(TGChatIdOfChatUpdate(typed))];
			break;
		}
		case TGUpdateGroupOnlineMemberCount: {
			TDUpdateChatOnlineMemberCount *update = (TDUpdateChatOnlineMemberCount *)typed;
			[TGChatOnlineMemberCountDidChange postObject:@(update.chatId) chatId:update.chatId onlineMemberCount:update.onlineMemberCount];
			break;
		}
		case TGUpdateGroupPendingJoinRequests: {
			TDUpdateChatPendingJoinRequests *update = (TDUpdateChatPendingJoinRequests *)typed;
			[self applyChatUpdate:typed];
			[TGChatPendingJoinRequestsDidChange postObject:@(update.chatId) chatId:update.chatId pendingJoinRequests:update.pendingJoinRequests];
			break;
		}
		case TGUpdateGroupBlockList:
			[self applyChatUpdate:typed];
			[self handleUpdateChatBlockList:(TDUpdateChatBlockList *)typed];
			break;
		case TGUpdateGroupChatBackground:
			[self applyChatUpdate:typed];
			[[NSNotificationCenter defaultCenter]
				postNotificationName:TGChatBackgroundDidChangeNotification
							  object:@(TGChatIdOfChatUpdate(typed))];
			break;
		case TGUpdateGroupDefaultBackground: {
			TDUpdateDefaultBackground *update = (TDUpdateDefaultBackground *)typed;
			BOOL forDarkTheme = update.forDarkTheme;
			TDBackground *background = update.background;
			if (!forDarkTheme) {
				BOOL isPhoto = background.type.kind == TDBackgroundTypeKindBackgroundTypeWallpaper;
				[TGTheme shared].defaultBackgroundId = isPhoto ? TGASBackgroundIdentifier(background) : nil;
			}
			[[NSNotificationCenter defaultCenter]
				postNotificationName:TGChatBackgroundDidChangeNotification
							  object:nil];
			break;
		}
		case TGUpdateGroupChatTheme:
			[self applyChatUpdate:typed];
			[[NSNotificationCenter defaultCenter]
				postNotificationName:TGChatThemeDidChangeNotification
							  object:@(TGChatIdOfChatUpdate(typed))];
			break;
		case TGUpdateGroupChatMessageSender: {
			[self applyChatUpdate:typed];
			NSNumber *senderChatId = obj[@"chat_id"];
			int64_t senderId = 0;
			BOOL isChat = NO;
			[self parseMessageSender:obj[@"message_sender_id"] senderId:&senderId isChat:&isChat];
			if (senderChatId)
				[TGChatMessageSenderDidChange postObject:senderChatId chatId:senderChatId.longLongValue senderId:senderId isChat:isChat];
			break;
		}
		case TGUpdateGroupChatHasScheduledMessages:
			[self applyChatUpdate:typed];
			[[NSNotificationCenter defaultCenter]
				postNotificationName:TGChatHasScheduledMessagesDidChangeNotification
							  object:@(TGChatIdOfChatUpdate(typed))];
			break;
		case TGUpdateGroupInstalledStickerSets: {
			NSString *stickerType = obj[@"sticker_type"][@"@type"];
			[[NSNotificationCenter defaultCenter]
				postNotificationName:TGInstalledStickerSetsDidChangeNotification
							  object:nil
							userInfo:@{TGInstalledStickerSetsTypeKey : stickerType ?: @""}];
			break;
		}
		case TGUpdateGroupTrendingStickerSets: {
			NSString *stickerType = obj[@"sticker_type"][@"@type"];
			[[NSNotificationCenter defaultCenter]
				postNotificationName:TGTrendingStickerSetsDidChangeNotification
							  object:nil
							userInfo:@{TGTrendingStickerSetsTypeKey : stickerType ?: @""}];
			break;
		}
		case TGUpdateGroupRecentStickers:
			if (((TDUpdateRecentStickers *)typed).isAttached)
				break;
			[[NSNotificationCenter defaultCenter]
				postNotificationName:TGRecentStickersDidChangeNotification
							  object:nil];
			break;
		case TGUpdateGroupFavoriteStickers:
			[[NSNotificationCenter defaultCenter]
				postNotificationName:TGFavoriteStickersDidChangeNotification
							  object:nil];
			break;
		case TGUpdateGroupSavedAnimations:
			[[NSNotificationCenter defaultCenter]
				postNotificationName:TGSavedAnimationsDidChangeNotification
							  object:nil];
			break;
		case TGUpdateGroupSecretChat: {
			TDSecretChat *secretChat = ((TDUpdateSecretChat *)typed).secretChat;
			if (secretChat)
				[[NSNotificationCenter defaultCenter]
					postNotificationName:TGSecretChatStateDidChangeNotification
								  object:@(secretChat.identifier)];
			break;
		}
		case TGUpdateGroupAvailableMessageEffects: {
			NSArray *reactionIds = obj[@"reaction_effect_ids"];
			NSArray *stickerIds = obj[@"sticker_effect_ids"];
			self.availableEffectReactionIds =
				[reactionIds isKindOfClass:NSArray.class] ? reactionIds : @[];
			self.availableEffectStickerIds =
				[stickerIds isKindOfClass:NSArray.class] ? stickerIds : @[];
			break;
		}
		case TGUpdateGroupDefaultReactionType:
			[self applyServerDefaultReactionType:obj[@"reaction_type"]];
			break;
		case TGUpdateGroupDefaultPaidReactionType:
			[self applyServerDefaultPaidReactionType:obj[@"type"]];
			break;
		case TGUpdateGroupTextCompositionStyles: {
			NSMutableArray *styles = [NSMutableArray array];
			for (TDTextCompositionStyle *raw in ((TDUpdateTextCompositionStyles *)typed).styles) {
				NSString *name = raw.name;
				if (!name.length)
					continue;
				NSString *title = raw.title;
				[styles addObject:@{@"name" : name, @"title" : title}];
			}
			self.textCompositionStyles = styles;
			[[NSNotificationCenter defaultCenter]
				postNotificationName:TGAiWritingStylesDidChangeNotification
							  object:nil];
			break;
		}
		case TGUpdateGroupChatMember: {
			TDUpdateChatMember *update = (TDUpdateChatMember *)typed;
			TDMessageSender *member = update.tdNewChatMember.memberId;
			int64_t affectedUserId = member.kind == TDMessageSenderKindMessageSenderUser ? ((TDMessageSenderUser *)member).userId : 0;
			[TGChatMemberDidChange postObject:@(update.chatId) chatId:update.chatId userId:affectedUserId];
			break;
		}
		case TGUpdateGroupChatPermissions: {
			int64_t permsChatId = TGChatIdOfChatUpdate(typed);
			[self applyChatUpdate:typed];
			if (permsChatId)
				[[NSNotificationCenter defaultCenter]
					postNotificationName:TGChatPermissionsDidChangeNotification
								  object:@(permsChatId)];
			break;
		}
		case TGUpdateGroupBasicGroup:
			[[NSNotificationCenter defaultCenter]
				postNotificationName:TGChatPermissionsDidChangeNotification
							  object:nil];
			break;
		case TGUpdateGroupSupergroup:
			[[NSNotificationCenter defaultCenter]
				postNotificationName:TGChatPermissionsDidChangeNotification
							  object:nil];
			[self handleUpdateSupergroup:(TDUpdateSupergroup *)typed];
			break;
		case TGUpdateGroupForumTopicInfo: {
			TDForumTopicInfo *topicInfo = ((TDUpdateForumTopicInfo *)typed).info;
			TGPostForumTopicChange(self, topicInfo.chatId, topicInfo.forumTopicId);
			break;
		}
		case TGUpdateGroupForumTopic: {
			TDUpdateForumTopic *topic = (TDUpdateForumTopic *)typed;
			int64_t topicChatId = topic.chatId;
			int32_t topicId = topic.forumTopicId;
			TDChatNotificationSettings *topicSettings = topic.notificationSettings;
			[self cacheForumTopicNotificationSettingsForChat:topicChatId
													   topic:topicId
												  useDefault:topicSettings.useDefaultMuteFor
													 muteFor:topicSettings.muteFor];
			TGPostForumTopicChange(self, topicChatId, topicId);
			break;
		}
		case TGUpdateGroupChatActionBar: {
			TDUpdateChatActionBar *update = (TDUpdateChatActionBar *)typed;
			[self applyChatUpdate:typed];
			[TGChatActionBarDidChange postObject:@(update.chatId) chatId:update.chatId actionBar:TGChatActionBarInfo(obj[@"action_bar"])];
			break;
		}
		case TGUpdateGroupConnectionState:
			[self handleUpdateConnectionState:(TDUpdateConnectionState *)typed];
			break;
		case TGUpdateGroupCallSignalingData: {
			TDUpdateNewCallSignalingData *signaling = (TDUpdateNewCallSignalingData *)typed;
			int32_t callId = signaling.callId;
			if (callId != [TGCall shared].callId)
				break;
			NSData *data = signaling.data;
			[[TGCall shared] handleSignalingData:data];
			break;
		}
		case TGUpdateGroupCall:
			[[TGCall shared] handleUpdate:((TDUpdateCall *)typed).call];
			break;
		case TGUpdateGroupGroupCall: {
			TDGroupCall *groupCall = ((TDUpdateGroupCall *)typed).groupCall;
			int32_t groupCallId = groupCall.identifier;
			if (groupCallId)
				[[NSNotificationCenter defaultCenter]
					postNotificationName:TGGroupCallDidChangeNotification
								  object:@(groupCallId)];
			break;
		}
		case TGUpdateGroupGroupCallParticipant: {
			int32_t groupCallId = ((TDUpdateGroupCallParticipant *)typed).groupCallId;
			if (groupCallId)
				[[NSNotificationCenter defaultCenter]
					postNotificationName:TGGroupCallDidChangeNotification
								  object:@(groupCallId)];
			break;
		}
		case TGUpdateGroupFileDownloads:
			[self handleUpdateDownloads];
			break;
		case TGUpdateGroupFile:
			[self handleUpdateFile:(TDUpdateFile *)typed];
			break;
		case TGUpdateGroupStory:
			[[NSNotificationCenter defaultCenter]
				postNotificationName:TGStoryUpdateNotification
							  object:typed];
			break;
		case TGUpdateGroupChatAction:
			[self handleUpdateChatAction:(TDUpdateChatAction *)typed];
			break;
		case TGUpdateGroupAnimatedEmojiMessageClicked: {
			TDUpdateAnimatedEmojiMessageClicked *update = (TDUpdateAnimatedEmojiMessageClicked *)typed;
			TDFile *file = update.sticker.sticker;
			long long fileId = file.identifier;
			if (fileId <= 0) {
				[TGDecodeFault reportTypeName:@"TDUpdateAnimatedEmojiMessageClicked" source:TGDecodeSourceUpdate reason:@"animated emoji click carries no sticker file"];
				break;
			}
			BOOL isAnimated = update.sticker.format.kind == TDStickerFormatKindStickerFormatTgs;
			[[NSNotificationCenter defaultCenter]
				postNotificationName:TGAnimatedEmojiClickedNotification
							  object:nil
							userInfo:@{
								TGAnimatedEmojiClickedChatIdKey : @(update.chatId),
								TGAnimatedEmojiClickedStickerFileIdKey : @(fileId),
								TGAnimatedEmojiClickedIsAnimatedKey : @(isAnimated),
							}];
			break;
		}
		case TGUpdateGroupSupergroupFullInfo:
			[self handleUpdateSupergroupFullInfo:(TDUpdateSupergroupFullInfo *)typed];
			break;
		case TGUpdateGroupUserStatus:
			[self handleUpdateUserStatus:(TDUpdateUserStatus *)typed];
			break;
		case TGUpdateGroupChatFolders:
			[self handleUpdateChatFolders:(TDUpdateChatFolders *)typed];
			break;
		case TGUpdateGroupEmojiChatThemes:
			[self handleUpdateEmojiChatThemes:(TDUpdateEmojiChatThemes *)typed];
			break;
		case TGUpdateGroupAccentColors:
			[self handleUpdateAccentColors:(TDUpdateAccentColors *)typed];
			break;
		case TGUpdateGroupProfileAccentColors:
			[self handleUpdateProfileAccentColors:(TDUpdateProfileAccentColors *)typed];
			break;
		case TGUpdateGroupWebBrowserSettings:
			[self handleUpdateWebBrowserSettings:(TDUpdateWebBrowserSettings *)typed];
			break;
		case TGUpdateGroupFreezeState:
			[self handleUpdateFreezeState:(TDUpdateFreezeState *)typed];
			break;
		case TGUpdateGroupAgeVerificationParameters:
			[self handleUpdateAgeVerificationParameters:(TDUpdateAgeVerificationParameters *)typed];
			break;
		case TGUpdateGroupSpeechRecognitionTrial:
			[self handleUpdateSpeechRecognitionTrial:(TDUpdateSpeechRecognitionTrial *)typed];
			break;
		case TGUpdateGroupUnconfirmedSession:
			[self handleUpdateUnconfirmedSession:(TDUpdateUnconfirmedSession *)typed];
			break;
		case TGUpdateGroupTermsOfService:
			[self handleUpdateTermsOfService:(TDUpdateTermsOfService *)typed];
			break;
		case TGUpdateGroupOption:
			[self handleUpdateOption:(TDUpdateOption *)typed];
			break;
		case TGUpdateGroupChatHasProtectedContent: {
			TDUpdateChatHasProtectedContent *update = (TDUpdateChatHasProtectedContent *)typed;
			int64_t protectedChatId = update.chatId;
			BOOL nowProtected = update.hasProtectedContent;
			[self applyChatUpdate:typed];
			[TGChatProtectedContentDidChange postObject:self chatId:protectedChatId hasProtectedContent:nowProtected];
			break;
		}
		case TGUpdateGroupUnreadChatCount: {
			TDUpdateUnreadChatCount *update = (TDUpdateUnreadChatCount *)typed;
			TGChatListId listId = 0;
			if (!TGChatListIdFromTD(update.chatList, &listId))
				break;
			[[NSNotificationCenter defaultCenter]
				postNotificationName:TGUnreadChatCountDidChangeNotification
							  object:self
							userInfo:@{
								@"listId" : @(listId),
								@"unreadChats" : @(MAX(0, update.unreadCount) + MAX(0, update.markedAsUnreadCount)),
								@"unmutedUnreadChats" : @(MAX(0, update.unreadUnmutedCount) + MAX(0, update.markedAsUnreadUnmutedCount))
							}];
			break;
		}
		case TGUpdateGroupQuickReplyShortcut:
			[self handleQuickReplyUpdate:typed];
			break;
		case TGUpdateGroupDirectMessagesChatTopic:
			[self handleDirectMessagesTopicUpdate:(TDUpdateDirectMessagesChatTopic *)typed];
			break;
	}
}

static BOOL TGOptionBoolValue(TDOptionValue *value) {
	return value.kind == TDOptionValueKindOptionValueBoolean && ((TDOptionValueBoolean *)value).value;
}

static NSInteger TGOptionIntegerValue(TDOptionValue *value) {
	return value.kind == TDOptionValueKindOptionValueInteger ? ((TDOptionValueInteger *)value).value : 0;
}

- (void)handleUpdateOption:(TDUpdateOption *)update {
	if ([update.name isEqualToString:@"ignore_sensitive_content_restrictions"]) {
		TDOptionValue *value = update.value;
		self.ignoresSensitiveContentRestrictions = TGOptionBoolValue(value);
		return;
	}
	if ([update.name isEqualToString:@"can_ignore_sensitive_content_restrictions"]) {
		TDOptionValue *value = update.value;
		self.canIgnoreSensitiveContentRestrictions = TGOptionBoolValue(value);
		return;
	}
	if ([update.name isEqualToString:@"pinned_forum_topic_count_max"]) {
		TDOptionValue *value = update.value;
		NSInteger max = TGOptionIntegerValue(value);
		if (max > 0)
			self.pinnedForumTopicCountMax = max;
		return;
	}
	if ([update.name isEqualToString:@"pinned_chat_count_max"]) {
		TDOptionValue *value = update.value;
		NSInteger max = TGOptionIntegerValue(value);
		if (max > 0)
			self.pinnedChatCountMax = max;
		return;
	}
	if ([update.name isEqualToString:@"pinned_archived_chat_count_max"]) {
		TDOptionValue *value = update.value;
		NSInteger max = TGOptionIntegerValue(value);
		if (max > 0)
			self.pinnedArchivedChatCountMax = max;
		return;
	}
}

- (void)handleMeUser:(TDUser *)user {
	self.me = @{
		@"id" : @(user.identifier),
		@"first_name" : user.firstName,
		@"last_name" : user.lastName,
		@"username" : TGActiveUsername(user) ?: @"",
		@"phone" : user.phoneNumber,
		@"is_premium" : @(user.isPremium),
	};
	NSLog(@"TGClient: signed in as user %@", self.me[@"id"]);
	[[TGAccountManager shared] rememberCurrentAccount];

	int64_t ownId = [self savedMessagesChatId];
	if (ownId != 0) {
		[TGPreferences setSavedMessagesChatId:ownId];
		if (self.chatsById[@(ownId)])
			[self rebuildChats];
	}
}

- (void)announceFloodWaitIn:(NSDictionary *)result {
	NSInteger seconds = TGResultFloodWaitSeconds(result);
	if (seconds <= 0)
		return;
	[[NSNotificationCenter defaultCenter]
		postNotificationName:TGClientFloodWaitNotification
					  object:self
					userInfo:@{TGClientFloodWaitSecondsKey : @(seconds)}];
}

- (void)handleUpdateChatBlockList:(TDUpdateChatBlockList *)update {
	int64_t chatId = update.chatId;
	if (!chatId)
		return;

	TDChat *info = self.chatsById[@(chatId)];
	if (info) {
		int64_t peerUserId = 0;
		if (TGChatIsPrivate(info))
			peerUserId = chatId;
		else if (TGChatIsSecret(info))
			peerUserId = [self secretChatUserIdForChat:chatId];
		if (peerUserId) {
			[[NSNotificationCenter defaultCenter]
				postNotificationName:TGUserBlockedStateDidChangeNotification
							  object:@(peerUserId)];
		} else if (TGChatIsGroup(info)) {
			[[NSNotificationCenter defaultCenter]
				postNotificationName:TGUserBlockedStateDidChangeNotification
							  object:@(chatId)];
		}
		return;
	}

	[self tdGetChatWithChatId:chatId completion:^(TDChat *chat, TDError *error) {
		if (error)
			return;
		TDChatType *chatType = chat.type;
		if ([chatType isKindOfClass:[TDChatTypeSupergroup class]]) {
			[[NSNotificationCenter defaultCenter]
				postNotificationName:TGUserBlockedStateDidChangeNotification
							  object:@(chatId)];
			return;
		}
		int64_t peerUserId = 0;
		if ([chatType isKindOfClass:[TDChatTypePrivate class]])
			peerUserId = ((TDChatTypePrivate *)chatType).userId;
		else if ([chatType isKindOfClass:[TDChatTypeSecret class]])
			peerUserId = ((TDChatTypeSecret *)chatType).userId;
		else
			return;
		if (!peerUserId)
			return;
		[[NSNotificationCenter defaultCenter]
			postNotificationName:TGUserBlockedStateDidChangeNotification
						  object:@(peerUserId)];
	}];
}

- (void)handleUpdateUser:(TDUpdateUser *)update {
	NSString *name = TGUserDisplayName(update.user.rawJSON);
	BOOL contactStatusChanged = NO;
	if (update.user) {
		[self capUserRegistriesIfNeeded];
		if (name.length)
			self.usersById[@(update.user.identifier)] = name;
		TDUser *previous = self.userRecordsById[@(update.user.identifier)];
		TDUser *user = [TDUserRepository applyUser:update toUser:previous];
		if (previous && (previous.isContact != user.isContact || previous.isMutualContact != user.isMutualContact))
			contactStatusChanged = YES;
		self.userRecordsById[@(user.identifier)] = user;
		[self cacheProfilePhoto:user];
		if (self.me[@"id"] && TGTDLibInt64(self.me[@"id"]) == user.identifier)
			[self handleMeUser:user];
	}

	if (update.user) {
		[[NSNotificationCenter defaultCenter]
			postNotificationName:TGUserProfileDidChangeNotification
						  object:self
						userInfo:@{@"userId" : @(update.user.identifier)}];
	}
	if (contactStatusChanged)
		[[NSNotificationCenter defaultCenter]
			postNotificationName:TGContactsDidChangeNotification
						  object:nil];
}

- (void)handleUpdateUserFullInfo:(TDUpdateUserFullInfo *)update {
	NSNumber *userId = @(update.userId);
	[[NSNotificationCenter defaultCenter]
		postNotificationName:TGUserProfileDidChangeNotification
					  object:self
					userInfo:@{@"userId" : userId}];
}

- (void)handleUpdateMessageInteractionInfo:(TDUpdateMessageInteractionInfo *)update {
	NSArray *chips = [TGClient reactionChipsFromTypedInfo:update.interactionInfo chatId:update.chatId];
	NSDictionary *payload = @{
		@"chatId" : @(update.chatId),
		@"messageId" : @(update.messageId),
		@"chips" : chips,
		@"reactions" : [TGClient reactionSummaryFromChips:chips],
		@"views" : @(update.interactionInfo.viewCount),
	};
	[[NSNotificationCenter defaultCenter]
		postNotificationName:TGMessageInteractionInfoDidChangeNotification
					  object:payload];
}

- (void)handleUpdateNewMessage:(TDUpdateNewMessage *)update {
	TDMessage *message = update.message;
	if (message)
		TGPostMessageChange(self, message.chatId, [TGClient presentationOfMessage:message], 0);
}

- (void)handleUpdateMessageSent:(TDUpdate *)update {
	TDMessage *message = nil;
	int64_t oldId = 0;
	if (update.kind == TDUpdateKindUpdateMessageSendFailed) {
		message = ((TDUpdateMessageSendFailed *)update).message;
		oldId = ((TDUpdateMessageSendFailed *)update).oldMessageId;
	} else {
		message = ((TDUpdateMessageSendSucceeded *)update).message;
		oldId = ((TDUpdateMessageSendSucceeded *)update).oldMessageId;
	}
	if (!message)
		return;
	TGPostMessageChange(self, message.chatId, [TGClient presentationOfMessage:message], oldId);
}

static void TGMessageUpdateIds(TDUpdate *update, int64_t *chatId, int64_t *messageId) {
	switch (update.kind) {
		case TDUpdateKindUpdateMessageContent:
			*chatId = ((TDUpdateMessageContent *)update).chatId;
			*messageId = ((TDUpdateMessageContent *)update).messageId;
			break;
		case TDUpdateKindUpdateMessageContentOpened:
			*chatId = ((TDUpdateMessageContentOpened *)update).chatId;
			*messageId = ((TDUpdateMessageContentOpened *)update).messageId;
			break;
		case TDUpdateKindUpdateMessageEdited:
			*chatId = ((TDUpdateMessageEdited *)update).chatId;
			*messageId = ((TDUpdateMessageEdited *)update).messageId;
			break;
		case TDUpdateKindUpdateMessageFactCheck:
			*chatId = ((TDUpdateMessageFactCheck *)update).chatId;
			*messageId = ((TDUpdateMessageFactCheck *)update).messageId;
			break;
		case TDUpdateKindUpdateMessageSuggestedPostInfo:
			*chatId = ((TDUpdateMessageSuggestedPostInfo *)update).chatId;
			*messageId = ((TDUpdateMessageSuggestedPostInfo *)update).messageId;
			break;
		default:
			[TGDecodeFault reportTypeName:@"TDUpdate" source:TGDecodeSourceUpdate reason:@"message content update carries no message id"];
			break;
	}
}

- (void)handleUpdateMessageContent:(TDUpdate *)update {
	int64_t chatId = 0;
	int64_t messageId = 0;
	TGMessageUpdateIds(update, &chatId, &messageId);
	if (messageId == 0) {
		TGPostMessageChange(self, chatId, nil, 0);
		return;
	}

	__weak typeof(self) weakSelf = self;
	[self messageWithId:messageId inChat:chatId completion:^(TGMessagePresentation *presented) {
		NSDictionary *flat = presented.flat;
		TGClient *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (!flat) {
			TGPostMessageChange(strongSelf, chatId, nil, 0);
			return;
		}
		TGPostMessageChange(strongSelf, chatId, presented, messageId);
	}];
}

- (void)handleUpdatePoll:(TDUpdatePoll *)update {
	TDPoll *poll = update.poll;
	if (!poll.identifier)
		return;
	[[NSNotificationCenter defaultCenter]
		postNotificationName:TGPollDidChangeNotification
					  object:self
					userInfo:@{TGPollDataKey : poll}];
}

- (void)handleUpdateDeleteMessages:(TDUpdateDeleteMessages *)update {
	if (update.isPermanent) {
		int64_t chatId = update.chatId;
		for (NSNumber *mid in update.messageIds)
			TGPostMessageChange(self, chatId, nil, [mid longLongValue]);
	}
}

- (void)handleUpdateConnectionState:(TDUpdateConnectionState *)update {
	TDConnectionState *connection = update.state;
	NSLog(@"TGClient: connection %@", NSStringFromClass(connection.class));

	TGConnectionState state = TGConnectionStateUnknown;
	switch (connection.kind) {
		case TDConnectionStateKindConnectionStateWaitingForNetwork: {
			state = TGConnectionStateWaitingForNetwork;
			break;
		}
		case TDConnectionStateKindConnectionStateConnecting: {
			state = TGConnectionStateConnecting;
			break;
		}
		case TDConnectionStateKindConnectionStateConnectingToProxy: {
			state = TGConnectionStateConnectingToProxy;
			break;
		}
		case TDConnectionStateKindConnectionStateUpdating: {
			state = TGConnectionStateUpdating;
			break;
		}
		case TDConnectionStateKindConnectionStateReady: {
			state = TGConnectionStateReady;
			break;
		}
		case TDConnectionStateKindUnknown:
			[TGDecodeFault reportTypeName:@"TDConnectionState" source:TGDecodeSourceUpdate reason:@"updateConnectionState has no known state"];
			return;
	}

	self.connectionState = state;
	if (state == TGConnectionStateReady)
		[[TGBackgroundSession shared] noteConnectionReady];

	NSMutableDictionary *info = [NSMutableDictionary dictionary];
	[info setObject:[NSNumber numberWithInteger:(NSInteger)state] forKey:TGConnectionStateKey];
	NSString *broadcastTitle = [self connectionStateTitleForState:state];
	if (broadcastTitle)
		[info setObject:broadcastTitle forKey:TGConnectionStateTitleKey];
	NSNotificationCenter *centre = [NSNotificationCenter defaultCenter];
	[centre postNotificationName:TGConnectionStateDidChangeNotification
						  object:self
						userInfo:info];
}

- (TGFileState *)knownStateOfFile:(long long)fileId {
	if (fileId <= 0)
		return nil;
	return self.fileStates[@(fileId)];
}

- (void)rememberStateOfFile:(TDFile *)file notify:(BOOL)notify {
	TGFileState *state = [TGFileState stateOfFile:file];
	long long fileId = state.fileId;
	if (fileId <= 0)
		return;
	NSNumber *key = @(fileId);
	if (!self.fileStates[key])
		[self.fileStatesOrder addObject:key];
	NSArray *stale = TGCacheTrimKeys(self.fileStatesOrder, 600, 450);
	if (stale.count) {
		[self.fileStates removeObjectsForKeys:stale];
		[self.fileStatesOrder removeObjectsInArray:stale];
	}
	TGFileState *previous = self.fileStates[key];
	self.fileStates[key] = state;
	if (!notify || [previous isEqualToFileState:state])
		return;
	[[NSNotificationCenter defaultCenter]
		postNotificationName:TGFileStateDidChangeNotification
					  object:nil
					userInfo:@{TGFileStateFileIdKey : @(fileId)}];
}

- (void)handleUpdateDownloads {
	[[NSNotificationCenter defaultCenter]
		postNotificationName:TGDownloadsDidChangeNotification
					  object:self
					userInfo:nil];
}

- (void)handleUpdateFile:(TDUpdateFile *)update {
	TDFile *file = update.file;
	TDLocalFile *local = file.local;
	[self rememberStateOfFile:file notify:YES];
	if (local.isDownloadingActive) {
		double expected = file.expectedSize;
		double got = local.downloadedSize;
		if (expected > 0)
			[[NSNotificationCenter defaultCenter]
				postNotificationName:TGFileProgressDidChangeNotification
							  object:self
							userInfo:@{
								TGFileProgressFileIdKey : @(file.identifier),
								TGFileProgressValueKey : @((float)(got / expected)),
							}];
	}
	TDRemoteFile *remote = file.remote;
	if (remote.isUploadingActive ||
		remote.isUploadingCompleted) {
		[[NSNotificationCenter defaultCenter]
			postNotificationName:TGStoryUpdateNotification
						  object:update];
	}
}

- (void)handleUpdateChatAction:(TDUpdateChatAction *)update {
	NSString *phrase = TGChatActionBarePhraseForKind(update.action);

	int64_t actingChat = update.chatId;
	int64_t topicId = TGChatActionTopicId(update.topicId);
	int64_t senderId = TGChatActionSenderId(update.senderId);
	BOOL senderIsChat = TGChatActionSenderIsChat(update.senderId);
	NSNumber *chatKey = @(actingChat);
	NSNumber *topicKey = @(topicId);
	NSNumber *senderKey = @(senderId);

	NSMutableDictionary *chatTimers = self.chatActionTimers[chatKey];
	NSMutableDictionary *topicTimers = chatTimers[topicKey];
	[(NSTimer *)topicTimers[senderKey] invalidate];
	[topicTimers removeObjectForKey:senderKey];
	if (!topicTimers.count)
		[chatTimers removeObjectForKey:topicKey];

	NSMutableDictionary *acting = self.chatActionsByChatId[chatKey];
	if (!acting && phrase.length) {
		acting = [NSMutableDictionary dictionary];
		self.chatActionsByChatId[chatKey] = acting;
	}
	NSMutableDictionary *actionsByTopic = acting[@"actionsByTopic"];
	NSMutableDictionary *topicActions = actionsByTopic[topicKey];
	if (phrase.length) {
		if (!actionsByTopic) {
			actionsByTopic = [NSMutableDictionary dictionary];
			acting[@"actionsByTopic"] = actionsByTopic;
		}
		if (!topicActions) {
			topicActions = [NSMutableDictionary dictionary];
			actionsByTopic[topicKey] = topicActions;
		}
		topicActions[senderKey] = @{
			@"phrase" : phrase,
			@"timestamp" : @([NSDate timeIntervalSinceReferenceDate]),
			@"isChat" : @(senderIsChat),
		};
	} else if (topicActions) {
		[topicActions removeObjectForKey:senderKey];
		if (!topicActions.count) {
			[actionsByTopic removeObjectForKey:topicKey];
			if (!actionsByTopic.count)
				[acting removeObjectForKey:@"actionsByTopic"];
		}
	}

	NSString *displayPhrase = phrase;
	if (acting) {
		BOOL isGroup = TGChatIsGroup([self chatForId:actingChat]);
		displayPhrase = TGChatActionDisplayPhrase(self, isGroup, acting[@"actionsByTopic"][topicKey]);
		acting[@"action"] = TGChatActionDisplayPhrase(self, isGroup, TGChatActionFlattenTopics(acting[@"actionsByTopic"]));
		[self rebuildChats];
	}
	TGPostChatAction(self, actingChat, topicId, displayPhrase.length ? displayPhrase : nil);

	if (phrase.length) {
		if (!chatTimers) {
			chatTimers = [NSMutableDictionary dictionary];
			self.chatActionTimers[chatKey] = chatTimers;
		}
		if (!topicTimers) {
			topicTimers = [NSMutableDictionary dictionary];
			chatTimers[topicKey] = topicTimers;
		}
		NSTimer *timer = [NSTimer scheduledTimerWithTimeInterval:6.0
														  target:self
														selector:@selector(expireChatActionTimer:)
														userInfo:@{@"chatKey" : chatKey, @"topicKey" : topicKey, @"senderKey" : senderKey}
														 repeats:NO];
		topicTimers[senderKey] = timer;
	}
}

- (void)invalidateAllChatActionTimers {
	for (NSMutableDictionary *chatTimers in self.chatActionTimers.allValues)
		for (NSMutableDictionary *topicTimers in chatTimers.allValues)
			for (NSTimer *timer in topicTimers.allValues)
				[timer invalidate];
	[self.chatActionTimers removeAllObjects];
}

- (void)expireChatActionTimer:(NSTimer *)timer {
	NSDictionary *timerInfo = timer.userInfo;
	NSNumber *chatKey = timerInfo[@"chatKey"];
	NSNumber *topicKey = timerInfo[@"topicKey"];
	NSNumber *senderKey = timerInfo[@"senderKey"];

	NSMutableDictionary *chatTimers = self.chatActionTimers[chatKey];
	NSMutableDictionary *topicTimers = chatTimers[topicKey];
	[topicTimers removeObjectForKey:senderKey];
	if (!topicTimers.count)
		[chatTimers removeObjectForKey:topicKey];
	if (!chatTimers.count)
		[self.chatActionTimers removeObjectForKey:chatKey];

	NSMutableDictionary *acting = self.chatActionsByChatId[chatKey];
	NSMutableDictionary *actionsByTopic = acting[@"actionsByTopic"];
	NSMutableDictionary *topicActions = actionsByTopic[topicKey];
	[topicActions removeObjectForKey:senderKey];
	if (!topicActions.count) {
		[actionsByTopic removeObjectForKey:topicKey];
		if (!actionsByTopic.count)
			[acting removeObjectForKey:@"actionsByTopic"];
	}

	NSString *displayPhrase = @"";
	if (acting) {
		BOOL isGroup = TGChatIsGroup([self chatForId:chatKey.longLongValue]);
		displayPhrase = TGChatActionDisplayPhrase(self, isGroup, acting[@"actionsByTopic"][topicKey]);
		acting[@"action"] = TGChatActionDisplayPhrase(self, isGroup, TGChatActionFlattenTopics(acting[@"actionsByTopic"]));
		[self rebuildChats];
	}
	TGPostChatAction(self, [chatKey longLongValue], [topicKey longLongValue], displayPhrase.length ? displayPhrase : nil);
}

- (void)handleUpdateSupergroup:(TDUpdateSupergroup *)update {
	if (!update.supergroup.identifier)
		return;
	TDSupergroup *previous = self.supergroupsById[@(update.supergroup.identifier)];
	[self storeSupergroup:[TDSupergroupRepository applySupergroup:update toSupergroup:previous]];
}

- (void)handleUpdateSupergroupFullInfo:(TDUpdateSupergroupFullInfo *)update {
	if (!update.supergroupFullInfo) {
		[TGDecodeFault reportTypeName:@"TDUpdateSupergroupFullInfo" source:TGDecodeSourceUpdate reason:@"TDUpdateSupergroupFullInfo.supergroup_full_info is null"];
		return;
	}
	int32_t slowModeDelay = update.supergroupFullInfo.slowModeDelay;
	int64_t targetSupergroupId = update.supergroupId;
	for (TDChat *chat in self.chatsById.allValues) {
		if (!targetSupergroupId || TGChatSupergroupId(chat) != targetSupergroupId)
			continue;
		self.slowModeDelayByChatId[@(chat.identifier)] = @(slowModeDelay);
		[TGChatSlowModeDelayDidChange postObject:@(chat.identifier) chatId:chat.identifier slowModeDelay:slowModeDelay];
	}
}

- (void)handleUpdateUserStatus:(TDUpdateUserStatus *)update {
	NSDictionary *status = TGUserStatusInfo(update.status.rawJSON);

	int64_t statusUserId = update.userId;
	BOOL wasOnline = [self cachedPresenceForUserId:statusUserId].isOnline;
	TDUser *record = self.userRecordsById[@(statusUserId)];
	if (record)
		self.userRecordsById[@(statusUserId)] = [TDUserRepository applyUserStatus:update toUser:record];

	[[NSNotificationCenter defaultCenter]
		postNotificationName:TGUserStatusDidChangeNotification
					  object:self
					userInfo:@{@"userId" : @(statusUserId), @"status" : status}];

	if (TGChatIsPrivate([self chatForId:statusUserId]) &&
		wasOnline != [self cachedPresenceForUserId:statusUserId].isOnline)
		[self rebuildChats];
}

- (void)handleUpdateChatFolders:(TDUpdateChatFolders *)update {
	NSMutableArray *out = [NSMutableArray array];
	for (TDChatFolderInfo *folder in update.chatFolders) {
		[out addObject:@{@"id" : @(folder.identifier),
			@"title" : folder.name.text.text ?: @""}];
	}
	self.folders = out;
	self.folderTagsEnabled = update.areTagsEnabled;
	self.mainChatListPosition = update.mainChatListPosition;
	NSLog(@"TGClient: %lu folders", (unsigned long)out.count);
	[self saveCachedFolders];
	[self refreshFolderTagDefinitions];
}

- (void)handleErrorObject:(TDError *)error {
	NSLog(@"TGClient: ERROR code=%d msg=%@", error.code, error.message);
	if (error.code == 404)
		return;
	NSLog(@"TGClient: error: %@", error.rawJSON);
	TGDatabaseEncryptionKeyError keyError = TGDatabaseEncryptionKeyErrorForTDLibError(error.code, error.message);
	if (keyError != TGDatabaseEncryptionKeyErrorNone) {
		[self reportDatabaseKeyError:keyError];
		return;
	}
	if (self.authState != TGAuthStateWaitPhoneNumber &&
		self.authState != TGAuthStateWaitCode &&
		self.authState != TGAuthStateWaitPassword &&
		self.authState != TGAuthStateWaitRegistration)
		return;
	[TGClientError postObject:self message:TGAuthErrorMessage(error.message) resetsLocalData:NO];
}

- (void)reportDatabaseKeyError:(TGDatabaseEncryptionKeyError)error {
	[TGClientError postObject:self
		message:TGDatabaseEncryptionKeyErrorMessage(error)
		resetsLocalData:(error == TGDatabaseEncryptionKeyErrorWrongKey)];
}

- (void)handleAuthState:(TDAuthorizationState *)state {
	if (!state) {
		[TGDecodeFault reportTypeName:@"TDAuthorizationState" source:TGDecodeSourceUpdate reason:@"updateAuthorizationState has no authorization_state"];
		return;
	}
	NSLog(@"TGClient: auth state %@", NSStringFromClass(state.class));

	TGAuthState s = TGAuthStateUnknown;

	switch (state.kind) {
		case TDAuthorizationStateKindUnknown:
			[TGDecodeFault reportTypeName:@"TDAuthorizationState" source:TGDecodeSourceUpdate reason:@"authorization state has no known kind"];
			return;
		case TDAuthorizationStateKindAuthorizationStateClosing:
		case TDAuthorizationStateKindAuthorizationStateWaitOtherDeviceConfirmation:
			return;
		case TDAuthorizationStateKindAuthorizationStateWaitTdlibParameters:
			[self sendTdlibParameters];
			[self flushPreInitRequests];
			return;
		case TDAuthorizationStateKindAuthorizationStateWaitPremiumPurchase: {
			NSString *supportEmail = ((TDAuthorizationStateWaitPremiumPurchase *)state).supportEmailAddress;
			NSString *message = supportEmail.length
				? TGStr_Login_PremiumPurchaseRequiredWithEmail(supportEmail)
				: TGStr_Login_PremiumPurchaseRequired();
			[TGClientError postObject:self message:message resetsLocalData:NO];
			[self tdLogOutWithCompletion:nil];
			return;
		}
		case TDAuthorizationStateKindAuthorizationStateWaitPhoneNumber:
			s = TGAuthStateWaitPhoneNumber;
			break;
		case TDAuthorizationStateKindAuthorizationStateWaitCode:
			s = TGAuthStateWaitCode;
			break;
		case TDAuthorizationStateKindAuthorizationStateWaitEmailAddress:
			s = TGAuthStateWaitEmailAddress;
			break;
		case TDAuthorizationStateKindAuthorizationStateWaitEmailCode: {
			s = TGAuthStateWaitEmailCode;
			self.pendingEmailAddressPattern = ((TDAuthorizationStateWaitEmailCode *)state).codeInfo.emailAddressPattern;
			break;
		}
		case TDAuthorizationStateKindAuthorizationStateWaitPassword: {
			s = TGAuthStateWaitPassword;
			TDAuthorizationStateWaitPassword *password = (TDAuthorizationStateWaitPassword *)state;
			self.pendingPasswordHint = password.passwordHint;
			self.pendingHasRecoveryEmail = password.hasRecoveryEmailAddress;
			self.pendingRecoveryEmailPattern = password.recoveryEmailAddressPattern;
			break;
		}
		case TDAuthorizationStateKindAuthorizationStateWaitRegistration:
			s = TGAuthStateWaitRegistration;
			break;
		case TDAuthorizationStateKindAuthorizationStateReady:
			s = TGAuthStateReady;
			if (self.openChatId != 0)
				[self openChat:self.openChatId];
			break;
		case TDAuthorizationStateKindAuthorizationStateLoggingOut:
			s = TGAuthStateLoggingOut;
			break;
		case TDAuthorizationStateKindAuthorizationStateClosed:
			[self failPendingRequests:@"client closed"];
			if (self.suspending)
				return;
			s = TGAuthStateClosed;
			break;
	}

	self.authState = s;
	if (s == TGAuthStateReady) {
		[TGPreferences setWasSignedIn:YES];
		[self tdGetMeWithCompletion:nil];
		[self loadChats];
		[self loadNotificationScopeDefaults];
		[self migrateLegacyAutoDownloadMirror];
		[self loadAutosaveSettingsDefaults];
		[self applyPersistedCachePolicyIfDueWithCompletion:nil];
		[[NSNotificationCenter defaultCenter]
			postNotificationName:TGContactsDidChangeNotification
						  object:nil];
	}
	if (s == TGAuthStateWaitPhoneNumber || s == TGAuthStateLoggingOut ||
		s == TGAuthStateWaitRegistration) {
		[TGPreferences setWasSignedIn:NO];
		[TGPreferences setSavedMessagesChatId:0];
		[TGPreferences flush];
		self.me = nil;
		[self clearCachedChats];
		if (![TGAccountManager shared].addingAccount)
			[TGDiskCache clearImages];
		[TGRemoteImageView tgPurgeMemoryCache];
		[self invalidateAllChatActionTimers];
		[self.chatsById removeAllObjects];
		[self.chatsConfirmedByServer removeAllObjects];
		[self rebuildChats];
	}
	if (s == TGAuthStateWaitPhoneNumber)
		[self flushPendingPhoneNumber];
	[[NSNotificationCenter defaultCenter]
		postNotificationName:TGAuthStateDidChangeNotification
					  object:self
					userInfo:@{TGAuthStateKey : @(s)}];
}

- (void)flushPreInitRequests {
	NSArray *held = self.preInitRequests;
	self.preInitRequests = nil;
	for (NSDictionary *request in held)
		[self send:request];
}

- (void)sendTdlibParameters {
	NSString *scope = [TGAccountManager scopeForSlot:[TGAccountManager shared].currentSlot];
	NSString *db = [TGDiskCache databaseDirectory];

	int SETUP_API_ID(apiId) char *SETUP_API_HASH(apiHash)

		UIDevice *dev = [UIDevice currentDevice];

	self.parametersSent = YES;
	TGDatabaseEncryptionKeyError keyError = TGDatabaseEncryptionKeyErrorNone;
	NSData *encryptionKey = [TGDatabaseEncryptionKey obtainKeyForDatabaseDirectory:db scope:scope error:&keyError];
	if (keyError != TGDatabaseEncryptionKeyErrorNone) {
		[self reportDatabaseKeyError:keyError];
		return;
	}
	NSMutableDictionary *parameters = [NSMutableDictionary dictionary];
	parameters[@"@type"] = @"setTdlibParameters";
	parameters[@"database_directory"] = db;
	parameters[@"files_directory"] = [db stringByAppendingPathComponent:@"files"];
	if (encryptionKey.length)
		parameters[@"database_encryption_key"] = TGBase64Encode(encryptionKey);
	parameters[@"use_file_database"] = @YES;
	parameters[@"use_chat_info_database"] = @YES;
	parameters[@"use_message_database"] = @YES;
	parameters[@"use_secret_chats"] = @YES;
	parameters[@"api_id"] = @(apiId);
	parameters[@"api_hash"] = [NSString stringWithUTF8String:apiHash];
	parameters[@"system_language_code"] = @"en";
	parameters[@"device_model"] = dev.model ?: @"iPhone";
	parameters[@"system_version"] = dev.systemVersion ?: @"7.1.2";
	parameters[@"application_version"] = @"1.16.48";
	[self sendUnguarded:parameters];
	[self sendUnguarded:[[TDSetOption alloc] initWithName:@"localization_target" value:[[TDOptionValueString alloc] initWithValue:@"ios"]].jsonRepresentation];
}

@end
