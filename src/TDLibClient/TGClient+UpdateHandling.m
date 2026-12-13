#import "TGChatDerivation.h"
#import "TGStrings.h"
#import "TDRuntime.h"
#import "TGTDLibErrorCodes.h"
#import "TGNotificationCatalog.h"
#import "TDObject+Decode.h"
#import "TGClient+SavedMessages.h"
#import "TGDecodeFault.h"
#import "TGPerfSlow.h"
#import "TGPreferences.h"
#import "TGClient+ChatStore.h"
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
#import "TGUpdateRoutes.h"
#import "TDLib.h"
#import "TDRegistry.h"
#include "api_id.h"

static const NSTimeInterval kRequestSweepInterval = 30.0;

static void TGPostChatAction(TGClient *client, int64_t chatId, int64_t topicId, NSString *action) {
	[TGChatActionDidChange postObject:client chatId:chatId topicId:topicId text:action];
}

static void TGPostForumTopicChange(TGClient *client, int64_t chatId, int32_t topicId) {
	[TGForumTopicDidChange postObject:client chatId:chatId topicId:topicId];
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
	return [client nameForUserId:senderId];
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
		if (!isChat)
			[client ensureUserNameForChatList:senderId];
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
	[TGMessageDidChange postObject:client chatId:chatId message:message deletedId:deletedId ? @(deletedId) : nil];
}

static void TGPostNotificationUpdate(TDUpdate *update) {
	[TGNotificationUpdate postObject:nil update:update];
}

@implementation TGClient (UpdateHandling)

#pragma mark - updates

- (void)failPendingRequests:(NSString *)reason {
	if (!self.pendingRequests.count)
		return;
	NSArray *entries = [self.pendingRequests allValues];
	[self.pendingRequests removeAllObjects];
	NSDictionary *error = [[TDError alloc] initWithCode:500 message:reason ?: TGStr_Request_Abandoned()].jsonRepresentation;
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

	NSDictionary *error = [[TDError alloc] initWithCode:500 message:TGStr_Request_TimedOut()].jsonRepresentation;
	for (NSDictionary *entry in expired) {
		void (^completion)(NSDictionary *) = entry[@"block"];
		if (completion)
			completion(error);
	}
}

- (void)handleUpdate:(NSDictionary *)obj {
	[self handleUpdate:obj preparedUpdate:nil prepared:NO];
}

- (void)handleUpdate:(NSDictionary *)obj preparedUpdate:(TDUpdate *)preparedUpdate prepared:(BOOL)prepared {
	[self sweepPendingRequests];

	if (TGPerfLogging()) {
		NSString *rtype = TDTypeNameOf(obj) ?: @"?";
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
	NSString *type = TDTypeNameOf(obj);

	static NSMutableSet *seen = nil;
	if (!seen)
		seen = [NSMutableSet set];
	if (type && ![seen containsObject:type]) {
		[seen addObject:type];
		NSLog(@"TGClient: first %@", type);
	}

	TDUpdateKind kind = TDUpdateKindForTypeName(type);
	if (kind != TDUpdateKindUnknown) {
		TGUpdateGroup group = TGUpdateGroupForKind(kind);
		// An ignored update reaches no handler, so it is never decoded: the dispatch returns at once for it.
		if (group == TGUpdateGroupIgnored) {
			[self dispatchUpdate:obj typed:nil group:group];
			return;
		}
		TDUpdate *update = prepared ? preparedUpdate : [TDUpdate decodeJSON:obj source:TGDecodeSourceUpdate];
		if (update)
			[self dispatchUpdate:obj typed:update group:group];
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

- (void)dispatchNotifyingUnreadMessageCountUpdate:(NSDictionary *)obj typed:(TDUpdate *)typed {
	TGPostNotificationUpdate(typed);
	TDUpdateUnreadMessageCount *update = (TDUpdateUnreadMessageCount *)typed;
	TGChatListId listId = 0;
	if (!TGChatListIdFromTD(update.chatList, &listId))
		return;
	[TGUnreadMessageCountDidChange postObject:self listId:listId unreadCount:update.unreadCount unmutedUnreadCount:update.unreadUnmutedCount];
}

- (void)dispatchServiceNotificationUpdate:(NSDictionary *)obj typed:(TDUpdate *)typed {
	NSDictionary *alert = TGServiceNotificationAlert((TDUpdateServiceNotification *)typed);
	if (alert)
		[TGServiceNotificationDidArrive postObject:nil text:alert[@"text"] needsLogOut:[alert[@"needsLogOut"] boolValue]];
}

- (void)dispatchNewChatUpdate:(NSDictionary *)obj typed:(TDUpdate *)typed {
	TDChat *chat = ((TDUpdateNewChat *)typed).chat;
	if (chat)
		[self mergeChat:chat];
}

- (void)dispatchOnlineMemberCountUpdate:(NSDictionary *)obj typed:(TDUpdate *)typed {
	TDUpdateChatOnlineMemberCount *update = (TDUpdateChatOnlineMemberCount *)typed;
	[TGChatOnlineMemberCountDidChange postObject:@(update.chatId) chatId:update.chatId onlineMemberCount:update.onlineMemberCount];
}

- (void)dispatchPendingJoinRequestsUpdate:(NSDictionary *)obj typed:(TDUpdate *)typed {
	TDUpdateChatPendingJoinRequests *update = (TDUpdateChatPendingJoinRequests *)typed;
	[self applyChatUpdate:typed];
	[TGChatPendingJoinRequestsDidChange postObject:@(update.chatId) chatId:update.chatId pendingJoinRequests:update.pendingJoinRequests];
}

- (void)dispatchDefaultBackgroundUpdate:(NSDictionary *)obj typed:(TDUpdate *)typed {
	TDUpdateDefaultBackground *update = (TDUpdateDefaultBackground *)typed;
	BOOL forDarkTheme = update.forDarkTheme;
	TDBackground *background = update.background;
	if (!forDarkTheme) {
		BOOL isPhoto = background.type.kind == TDBackgroundTypeKindBackgroundTypeWallpaper;
		[TGTheme shared].defaultBackgroundId = isPhoto ? TGASBackgroundIdentifier(background) : nil;
	}
	[TGChatBackgroundDidChange postObject:nil chatId:nil];
}

- (void)dispatchChatMessageSenderUpdate:(NSDictionary *)obj typed:(TDUpdate *)typed {
	[self applyChatUpdate:typed];
	NSNumber *senderChatId = obj[@"chat_id"];
	int64_t senderId = 0;
	BOOL isChat = NO;
	[self parseMessageSender:obj[@"message_sender_id"] senderId:&senderId isChat:&isChat];
	if (senderChatId)
		[TGChatMessageSenderDidChange postObject:senderChatId chatId:senderChatId.longLongValue senderId:senderId isChat:isChat];
}

- (void)dispatchRecentStickersUpdate:(NSDictionary *)obj typed:(TDUpdate *)typed {
	if (((TDUpdateRecentStickers *)typed).isAttached)
		return;
	[TGRecentStickersDidChange postObject:nil];
}

- (void)dispatchSecretChatUpdate:(NSDictionary *)obj typed:(TDUpdate *)typed {
	TDSecretChat *secretChat = ((TDUpdateSecretChat *)typed).secretChat;
	if (secretChat)
		[TGSecretChatStateDidChange postObject:nil secretChatId:secretChat.identifier];
}

- (void)dispatchAvailableMessageEffectsUpdate:(NSDictionary *)obj typed:(TDUpdate *)typed {
	NSArray *reactionIds = obj[@"reaction_effect_ids"];
	NSArray *stickerIds = obj[@"sticker_effect_ids"];
	self.availableEffectReactionIds =
		[reactionIds isKindOfClass:NSArray.class] ? reactionIds : @[];
	self.availableEffectStickerIds =
		[stickerIds isKindOfClass:NSArray.class] ? stickerIds : @[];
}

- (void)dispatchTextCompositionStylesUpdate:(NSDictionary *)obj typed:(TDUpdate *)typed {
	NSMutableArray *styles = [NSMutableArray array];
	for (TDTextCompositionStyle *raw in ((TDUpdateTextCompositionStyles *)typed).styles) {
		NSString *name = raw.name;
		if (!name.length)
			continue;
		NSString *title = raw.title;
		[styles addObject:@{@"name" : name, @"title" : title}];
	}
	self.textCompositionStyles = styles;
	[TGAiWritingStylesDidChange postObject:nil];
}

- (void)dispatchChatMemberUpdate:(NSDictionary *)obj typed:(TDUpdate *)typed {
	TDUpdateChatMember *update = (TDUpdateChatMember *)typed;
	TDMessageSender *member = update.tdNewChatMember.memberId;
	int64_t affectedUserId = member.kind == TDMessageSenderKindMessageSenderUser ? ((TDMessageSenderUser *)member).userId : 0;
	[TGChatMemberDidChange postObject:@(update.chatId) chatId:update.chatId userId:affectedUserId];
}

- (void)dispatchChatPermissionsUpdate:(NSDictionary *)obj typed:(TDUpdate *)typed {
	int64_t permsChatId = TGChatIdOfChatUpdate(typed);
	[self applyChatUpdate:typed];
	if (permsChatId)
		[TGChatPermissionsDidChange postObject:nil chatId:@(permsChatId)];
}

- (void)dispatchForumTopicInfoUpdate:(NSDictionary *)obj typed:(TDUpdate *)typed {
	TDForumTopicInfo *topicInfo = ((TDUpdateForumTopicInfo *)typed).info;
	TGPostForumTopicChange(self, topicInfo.chatId, topicInfo.forumTopicId);
}

- (void)dispatchForumTopicUpdate:(NSDictionary *)obj typed:(TDUpdate *)typed {
	TDUpdateForumTopic *topic = (TDUpdateForumTopic *)typed;
	int64_t topicChatId = topic.chatId;
	int32_t topicId = topic.forumTopicId;
	TDChatNotificationSettings *topicSettings = topic.notificationSettings;
	[self cacheForumTopicNotificationSettingsForChat:topicChatId
											   topic:topicId
										  useDefault:topicSettings.useDefaultMuteFor
											 muteFor:topicSettings.muteFor];
	TGPostForumTopicChange(self, topicChatId, topicId);
}

- (void)dispatchChatActionBarUpdate:(NSDictionary *)obj typed:(TDUpdate *)typed {
	TDUpdateChatActionBar *update = (TDUpdateChatActionBar *)typed;
	[self applyChatUpdate:typed];
	[TGChatActionBarDidChange postObject:@(update.chatId) chatId:update.chatId actionBar:update.actionBar];
}

- (void)dispatchCallSignalingDataUpdate:(NSDictionary *)obj typed:(TDUpdate *)typed {
	TDUpdateNewCallSignalingData *signaling = (TDUpdateNewCallSignalingData *)typed;
	int32_t callId = signaling.callId;
	if (callId != [TGCall shared].callId)
		return;
	NSData *data = signaling.data;
	[[TGCall shared] handleSignalingData:data];
}

- (void)dispatchGroupCallUpdate:(NSDictionary *)obj typed:(TDUpdate *)typed {
	TDGroupCall *groupCall = ((TDUpdateGroupCall *)typed).groupCall;
	int32_t groupCallId = groupCall.identifier;
	if (groupCallId)
		[TGGroupCallDidChange postObject:nil groupCallId:groupCallId];
}

- (void)dispatchGroupCallParticipantUpdate:(NSDictionary *)obj typed:(TDUpdate *)typed {
	int32_t groupCallId = ((TDUpdateGroupCallParticipant *)typed).groupCallId;
	if (groupCallId)
		[TGGroupCallDidChange postObject:nil groupCallId:groupCallId];
}

- (void)dispatchAnimatedEmojiMessageClickedUpdate:(NSDictionary *)obj typed:(TDUpdate *)typed {
	TDUpdateAnimatedEmojiMessageClicked *update = (TDUpdateAnimatedEmojiMessageClicked *)typed;
	TDFile *file = update.sticker.sticker;
	long long fileId = file.identifier;
	if (fileId <= 0) {
		[TGDecodeFault reportTypeName:@"TDUpdateAnimatedEmojiMessageClicked" source:TGDecodeSourceUpdate reason:@"animated emoji click carries no sticker file"];
		return;
	}
	BOOL isAnimated = update.sticker.format.kind == TDStickerFormatKindStickerFormatTgs;
	[TGAnimatedEmojiClicked postObject:nil chatId:update.chatId stickerFileId:fileId isAnimated:isAnimated];
}

- (void)dispatchChatHasProtectedContentUpdate:(NSDictionary *)obj typed:(TDUpdate *)typed {
	TDUpdateChatHasProtectedContent *update = (TDUpdateChatHasProtectedContent *)typed;
	int64_t protectedChatId = update.chatId;
	BOOL nowProtected = update.hasProtectedContent;
	[self applyChatUpdate:typed];
	[TGChatProtectedContentDidChange postObject:self chatId:protectedChatId hasProtectedContent:nowProtected];
}

- (void)dispatchUnreadChatCountUpdate:(NSDictionary *)obj typed:(TDUpdate *)typed {
	TDUpdateUnreadChatCount *update = (TDUpdateUnreadChatCount *)typed;
	TGChatListId listId = 0;
	if (!TGChatListIdFromTD(update.chatList, &listId))
		return;
	[TGUnreadChatCountDidChange postObject:self listId:listId unreadChats:(MAX(0, update.unreadCount) + MAX(0, update.markedAsUnreadCount)) unmutedUnreadChats:(MAX(0, update.unreadUnmutedCount) + MAX(0, update.markedAsUnreadUnmutedCount))];
}

#include "TGUpdateDispatch.inc"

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
	[TGClientFloodWait postObject:self seconds:(int32_t)seconds];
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
			[TGUserBlockedStateDidChange postObject:nil peerId:peerUserId];
		} else if (TGChatIsGroup(info)) {
			[TGUserBlockedStateDidChange postObject:nil peerId:chatId];
		}
		return;
	}

	[self tdGetChatWithChatId:chatId completion:^(TDChat *chat, TDError *error) {
		if (error)
			return;
		TDChatType *chatType = chat.type;
		if ([chatType isKindOfClass:[TDChatTypeSupergroup class]]) {
			[TGUserBlockedStateDidChange postObject:nil peerId:chatId];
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
		[TGUserBlockedStateDidChange postObject:nil peerId:peerUserId];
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
		[TGUserProfileDidChange postObject:self userId:update.user.identifier];
	}
	if (contactStatusChanged)
		[TGContactsDidChange postObject:nil];
}

- (void)handleUpdateUserFullInfo:(TDUpdateUserFullInfo *)update {
	[TGUserProfileDidChange postObject:self userId:update.userId];
}

- (void)handleUpdateMessageInteractionInfo:(TDUpdateMessageInteractionInfo *)update {
	NSArray *chips = [TGClient reactionChipsFromTypedInfo:update.interactionInfo chatId:update.chatId];
	[TGMessageInteractionInfoDidChange postObject:nil
		chatId:update.chatId
		messageId:update.messageId
		chips:chips
		reactions:[TGClient reactionSummaryFromChips:chips]
		views:update.interactionInfo.viewCount];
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
		case TDUpdateKindUpdateAllowedBotUsernamePremiumSuffixes:
		case TDUpdateKindUpdateChatTextCompositionParameters:
		case TDUpdateKindUpdateNewInlineWidgetQuery:
		case TDUpdateKindUpdateNewWidgetCopyQuery:
		case TDUpdateKindUpdateNewWidgetQuery:
		case TDUpdateKindUpdateSpeechRecognitionInFile:
		case TDUpdateKindUpdateTonWalletGaslessTransfersInfo:
		case TDUpdateKindUpdateTonWalletState:
		case TDUpdateKindUpdateTonWalletTonConnectSession:
		case TDUpdateKindUpdateTonWalletTonConnectSessionDisconnectRequired:
		case TDUpdateKindUpdateWebProxyCarrierClosed:
		case TDUpdateKindUpdateWebProxyCarrierData:
		case TDUpdateKindUpdateWebProxyCarrierOpened:
			break;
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
		case TDUpdateKindUpdateAuthorizationState:
		case TDUpdateKindUpdateNewMessage:
		case TDUpdateKindUpdateMessageSendAcknowledged:
		case TDUpdateKindUpdateMessageSendSucceeded:
		case TDUpdateKindUpdateMessageSendFailed:
		case TDUpdateKindUpdateMessageEphemeralContent:
		case TDUpdateKindUpdateMessageIsPinned:
		case TDUpdateKindUpdateMessageInteractionInfo:
		case TDUpdateKindUpdateMessageMentionRead:
		case TDUpdateKindUpdateMessageUnreadReactions:
		case TDUpdateKindUpdateMessageContainsUnreadPollVotes:
		case TDUpdateKindUpdateMessageLiveLocationViewed:
		case TDUpdateKindUpdateVideoPublished:
		case TDUpdateKindUpdateNewChat:
		case TDUpdateKindUpdateChatTitle:
		case TDUpdateKindUpdateChatPhoto:
		case TDUpdateKindUpdateChatAccentColors:
		case TDUpdateKindUpdateChatPermissions:
		case TDUpdateKindUpdateChatLastMessage:
		case TDUpdateKindUpdateChatPosition:
		case TDUpdateKindUpdateChatAddedToList:
		case TDUpdateKindUpdateChatRemovedFromList:
		case TDUpdateKindUpdateChatReadInbox:
		case TDUpdateKindUpdateChatReadOutbox:
		case TDUpdateKindUpdateChatActionBar:
		case TDUpdateKindUpdateChatBusinessBotManageBar:
		case TDUpdateKindUpdateChatAvailableReactions:
		case TDUpdateKindUpdateChatDraftMessage:
		case TDUpdateKindUpdateChatEmojiStatus:
		case TDUpdateKindUpdateChatMessageSender:
		case TDUpdateKindUpdateChatMessageAutoDeleteTime:
		case TDUpdateKindUpdateChatNotificationSettings:
		case TDUpdateKindUpdateChatPendingJoinRequests:
		case TDUpdateKindUpdateChatReplyMarkup:
		case TDUpdateKindUpdateChatBackground:
		case TDUpdateKindUpdateChatTheme:
		case TDUpdateKindUpdateChatUnreadMentionCount:
		case TDUpdateKindUpdateChatUnreadReactionCount:
		case TDUpdateKindUpdateChatUnreadPollVoteCount:
		case TDUpdateKindUpdateChatVideoChat:
		case TDUpdateKindUpdateChatDefaultDisableNotification:
		case TDUpdateKindUpdateChatHasProtectedContent:
		case TDUpdateKindUpdateChatIsTranslatable:
		case TDUpdateKindUpdateChatIsMarkedAsUnread:
		case TDUpdateKindUpdateChatViewAsTopics:
		case TDUpdateKindUpdateChatBlockList:
		case TDUpdateKindUpdateChatHasScheduledMessages:
		case TDUpdateKindUpdateChatHasWelcomeMessages:
		case TDUpdateKindUpdateChatFolders:
		case TDUpdateKindUpdateChatOnlineMemberCount:
		case TDUpdateKindUpdateSavedMessagesTopic:
		case TDUpdateKindUpdateSavedMessagesTopicCount:
		case TDUpdateKindUpdateDirectMessagesChatTopic:
		case TDUpdateKindUpdateTopicMessageCount:
		case TDUpdateKindUpdateQuickReplyShortcut:
		case TDUpdateKindUpdateQuickReplyShortcutDeleted:
		case TDUpdateKindUpdateQuickReplyShortcuts:
		case TDUpdateKindUpdateQuickReplyShortcutMessages:
		case TDUpdateKindUpdateChatWelcomeMessages:
		case TDUpdateKindUpdateForumTopicInfo:
		case TDUpdateKindUpdateForumTopic:
		case TDUpdateKindUpdateScopeNotificationSettings:
		case TDUpdateKindUpdateReactionNotificationSettings:
		case TDUpdateKindUpdateNotification:
		case TDUpdateKindUpdateNotificationGroup:
		case TDUpdateKindUpdateActiveNotifications:
		case TDUpdateKindUpdateHavePendingNotifications:
		case TDUpdateKindUpdateDeleteMessages:
		case TDUpdateKindUpdateChatAction:
		case TDUpdateKindUpdatePendingMessage:
		case TDUpdateKindUpdateStopMessageDraft:
		case TDUpdateKindUpdateCommunity:
		case TDUpdateKindUpdateUserStatus:
		case TDUpdateKindUpdateUser:
		case TDUpdateKindUpdateBasicGroup:
		case TDUpdateKindUpdateSupergroup:
		case TDUpdateKindUpdateSecretChat:
		case TDUpdateKindUpdateUserFullInfo:
		case TDUpdateKindUpdateBasicGroupFullInfo:
		case TDUpdateKindUpdateSupergroupFullInfo:
		case TDUpdateKindUpdateCommunityFullInfo:
		case TDUpdateKindUpdateServiceNotification:
		case TDUpdateKindUpdateNewOauthRequest:
		case TDUpdateKindUpdateFile:
		case TDUpdateKindUpdateFileGenerationStart:
		case TDUpdateKindUpdateFileGenerationStop:
		case TDUpdateKindUpdateFileDownloads:
		case TDUpdateKindUpdateFileAddedToDownloads:
		case TDUpdateKindUpdateFileDownload:
		case TDUpdateKindUpdateFileRemovedFromDownloads:
		case TDUpdateKindUpdateApplicationVerificationRequired:
		case TDUpdateKindUpdateApplicationRecaptchaVerificationRequired:
		case TDUpdateKindUpdateCall:
		case TDUpdateKindUpdateGroupCall:
		case TDUpdateKindUpdateGroupCallParticipant:
		case TDUpdateKindUpdateGroupCallParticipants:
		case TDUpdateKindUpdateGroupCallVerificationState:
		case TDUpdateKindUpdateNewGroupCallMessage:
		case TDUpdateKindUpdateNewGroupCallPaidReaction:
		case TDUpdateKindUpdateGroupCallMessageSendFailed:
		case TDUpdateKindUpdateGroupCallMessagesDeleted:
		case TDUpdateKindUpdateLiveStoryTopDonors:
		case TDUpdateKindUpdateNewCallSignalingData:
		case TDUpdateKindUpdateGiftAuctionState:
		case TDUpdateKindUpdateActiveGiftAuctions:
		case TDUpdateKindUpdateUserPrivacySettingRules:
		case TDUpdateKindUpdateUnreadMessageCount:
		case TDUpdateKindUpdateUnreadChatCount:
		case TDUpdateKindUpdateChatJoinResult:
		case TDUpdateKindUpdateStory:
		case TDUpdateKindUpdateStoryDeleted:
		case TDUpdateKindUpdateStoryPostSucceeded:
		case TDUpdateKindUpdateStoryPostFailed:
		case TDUpdateKindUpdateChatActiveStories:
		case TDUpdateKindUpdateStoryListChatCount:
		case TDUpdateKindUpdateStoryStealthMode:
		case TDUpdateKindUpdateTrustedMiniAppBots:
		case TDUpdateKindUpdateOption:
		case TDUpdateKindUpdateStickerSet:
		case TDUpdateKindUpdateInstalledStickerSets:
		case TDUpdateKindUpdateTrendingStickerSets:
		case TDUpdateKindUpdateRecentStickers:
		case TDUpdateKindUpdateFavoriteStickers:
		case TDUpdateKindUpdateSavedAnimations:
		case TDUpdateKindUpdateSavedNotificationSounds:
		case TDUpdateKindUpdateDefaultBackground:
		case TDUpdateKindUpdateEmojiChatThemes:
		case TDUpdateKindUpdateAccentColors:
		case TDUpdateKindUpdateProfileAccentColors:
		case TDUpdateKindUpdateWebBrowserSettings:
		case TDUpdateKindUpdateLanguagePackStrings:
		case TDUpdateKindUpdateConnectionState:
		case TDUpdateKindUpdateFreezeState:
		case TDUpdateKindUpdateAgeVerificationParameters:
		case TDUpdateKindUpdateTermsOfService:
		case TDUpdateKindUpdateUnconfirmedSession:
		case TDUpdateKindUpdateAttachmentMenuBots:
		case TDUpdateKindUpdateWebAppMessageSent:
		case TDUpdateKindUpdateActiveEmojiReactions:
		case TDUpdateKindUpdateAvailableMessageEffects:
		case TDUpdateKindUpdateDefaultReactionType:
		case TDUpdateKindUpdateDefaultPaidReactionType:
		case TDUpdateKindUpdateSavedMessagesTags:
		case TDUpdateKindUpdateActiveLiveLocationMessages:
		case TDUpdateKindUpdateOwnedStarCount:
		case TDUpdateKindUpdateOwnedGramCount:
		case TDUpdateKindUpdateChatRevenueAmount:
		case TDUpdateKindUpdateStarRevenueStatus:
		case TDUpdateKindUpdateGramRevenueStatus:
		case TDUpdateKindUpdateSpeechRecognitionTrial:
		case TDUpdateKindUpdateGroupCallMessageLevels:
		case TDUpdateKindUpdateDiceEmojis:
		case TDUpdateKindUpdateStakeDiceState:
		case TDUpdateKindUpdateAnimatedEmojiMessageClicked:
		case TDUpdateKindUpdateAnimationSearchParameters:
		case TDUpdateKindUpdateTextCompositionStyles:
		case TDUpdateKindUpdateSuggestedActions:
		case TDUpdateKindUpdateSpeedLimitNotification:
		case TDUpdateKindUpdateContactCloseBirthdays:
		case TDUpdateKindUpdateAutosaveSettings:
		case TDUpdateKindUpdateBusinessConnection:
		case TDUpdateKindUpdateNewBusinessMessage:
		case TDUpdateKindUpdateBusinessMessageEdited:
		case TDUpdateKindUpdateBusinessMessagesDeleted:
		case TDUpdateKindUpdateNewInlineQuery:
		case TDUpdateKindUpdateNewChosenInlineResult:
		case TDUpdateKindUpdateNewGuestQuery:
		case TDUpdateKindUpdateNewCallbackQuery:
		case TDUpdateKindUpdateNewInlineCallbackQuery:
		case TDUpdateKindUpdateNewBusinessCallbackQuery:
		case TDUpdateKindUpdateNewShippingQuery:
		case TDUpdateKindUpdateNewPreCheckoutQuery:
		case TDUpdateKindUpdateNewCustomEvent:
		case TDUpdateKindUpdateNewCustomQuery:
		case TDUpdateKindUpdateUserSubscription:
		case TDUpdateKindUpdatePoll:
		case TDUpdateKindUpdatePollAnswer:
		case TDUpdateKindUpdateManagedBot:
		case TDUpdateKindUpdateChatMember:
		case TDUpdateKindUpdateNewChatJoinRequest:
		case TDUpdateKindUpdateChatBoost:
		case TDUpdateKindUpdateMessageReaction:
		case TDUpdateKindUpdateMessageReactions:
		case TDUpdateKindUpdatePaidMediaPurchased:
		case TDUpdateKindUnknown:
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
	[TGPollDidChange postObject:self poll:poll];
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

	NSString *broadcastTitle = [self connectionStateTitleForState:state];
	[TGConnectionStateDidChange postObject:self state:(int32_t)state title:broadcastTitle];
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
	[TGFileStateDidChange postObject:nil fileId:fileId];
}

- (void)handleUpdateDownloads {
	[TGDownloadsDidChange postObject:self];
}

- (void)handleUpdateFile:(TDUpdateFile *)update {
	NSTimeInterval slowStart = TGPerfSlowBegin();
	TDFile *file = update.file;
	TDLocalFile *local = file.local;
	[self rememberStateOfFile:file notify:YES];
	if (local.isDownloadingActive) {
		double expected = file.expectedSize;
		double got = local.downloadedSize;
		if (expected > 0)
			[TGFileProgressDidChange postObject:self fileId:file.identifier progress:(float)(got / expected)];
	}
	TDRemoteFile *remote = file.remote;
	if (remote.isUploadingActive ||
		remote.isUploadingCompleted) {
		[TGStoryUpdate postObject:nil update:update];
	}
	TGPerfSlowFinish(@"updateFile", slowStart);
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

	[TGUserStatusDidChange postObject:self userId:statusUserId status:status];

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
	if (error.code == TGTDLibErrorCodeNotFound)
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
			self.authLoggingOutSeen = YES;
			s = TGAuthStateLoggingOut;
			break;
		case TDAuthorizationStateKindAuthorizationStateClosed:
			[self failPendingRequests:@"client closed"];
			switch (TGClosedAuthActionFor(self.suspending, self.authLoggingOutSeen)) {
				case TGClosedAuthActionIgnore:
					return;
				case TGClosedAuthActionKeepUI:
					// TDLib closed the instance on its own. The UI stays as it is, and the instance that is created
					// again reports the real state (see restartAfterUnexpectedClose).
					NSLog(@"TGClient: TDLib reported closed without a logout - keeping the current screen");
					return;
				case TGClosedAuthActionShowLogin:
					s = TGAuthStateClosed;
					break;
			}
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
		[TGContactsDidChange postObject:nil];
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
	[TGAuthStateDidChange postObject:self authState:s];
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

	TGDatabaseEncryptionKeyError keyError = TGDatabaseEncryptionKeyErrorNone;
	NSData *encryptionKey = [TGDatabaseEncryptionKey obtainKeyForDatabaseDirectory:db scope:scope error:&keyError];
	if (TGTdlibParametersActionForKeyError(keyError) == TGTdlibParametersActionFailKey) {
		// TDLib keeps waiting for its parameters: they are sent when the loading screen retries the key. Nothing
		// is returned silently; the failure is shown there (see retryDatabaseKeyAccess).
		self.parametersSent = NO;
		self.databaseKeyFailure = keyError;
		[self reportDatabaseKeyError:keyError];
		return;
	}
	self.databaseKeyFailure = TGDatabaseEncryptionKeyErrorNone;
	self.parametersSent = YES;
	TDSetTdlibParameters *parameters = [[TDSetTdlibParameters alloc]
		initWithUseTestDc:NO
		databaseDirectory:db
		filesDirectory:[db stringByAppendingPathComponent:@"files"]
		databaseEncryptionKey:encryptionKey.length ? encryptionKey : nil
		useFileDatabase:YES
		useChatInfoDatabase:YES
		useMessageDatabase:YES
		useSecretChats:YES
		apiId:apiId
		apiHash:[NSString stringWithUTF8String:apiHash]
		systemLanguageCode:[[TGLocalization shared] systemLanguageCode]
		deviceModel:dev.model ?: @"iPhone"
		systemVersion:dev.systemVersion ?: @"7.1.2"
		applicationVersion:@"1.16.48"];
	[self sendUnguarded:[parameters jsonRepresentation]];
	[self sendUnguarded:[[TDSetOption alloc] initWithName:@"localization_target" value:[[TDOptionValueString alloc] initWithValue:@"ios"]].jsonRepresentation];
}

@end
