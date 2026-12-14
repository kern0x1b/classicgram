#import "TGChatDerivation.h"
#import "TGNotificationCatalog.h"
#import "TGClient+ChatManagement.h"
#import "TGClient+TDSenders.h"
#import "TGNotificationManager.h"
#import "TGNotificationPushText.h"
#import "TGNotificationTone.h"
#import "TGFlattenChatState.h"
#import "TGNetworkDerivation.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient+Notifications.h"
#import "TGClient+Network.h"
#import "TGClient+Private.h"
#import "TGClient+ChatState.h"
#import "TGClient+Forums.h"
#import "TDLib.h"
#import "TGPasscodeLock.h"
#import "TGPreferences.h"
#import "TGSettingsService.h"
#import "TGAccountManager.h"
#import "TGTheme.h"
#import <AudioToolbox/AudioToolbox.h>

@interface TGInAppBannerView : UIView
@property (nonatomic, assign) int64_t chatId;
@end

@implementation TGInAppBannerView
@end

static const NSInteger kNotificationGroupCountMax = 5;
static const NSInteger kNotificationGroupSizeMax = 10;
static const NSTimeInterval kNotificationMinimumInterval = 1.0;
static const NSTimeInterval kNotificationMinimumSoundInterval = 3.0;
static const NSTimeInterval kNotificationBudgetWindow = 10.0;
static const NSUInteger kNotificationBudgetPerWindow = 5;
static const NSUInteger kNotificationAggregateThreshold = 5;
static const NSTimeInterval kNotificationAggregateBlock = 10.0;
static const NSUInteger kNotificationMaxBodyLength = 160;
static const NSUInteger kNotificationRecentKeyLimit = 256;

static NSString *TGNotificationSafeText(NSString *text) {
	if (![text isKindOfClass:[NSString class]] || !text.length)
		return nil;

	NSMutableString *out = [NSMutableString stringWithCapacity:
			MIN(text.length, kNotificationMaxBodyLength)];
	BOOL previousWasSpace = NO;
	BOOL truncated = NO;

	for (NSInteger i = 0; i < text.length; i++) {
		unichar ch = [text characterAtIndex:i];

		if (ch >= 0xd800 && ch <= 0xdbff) {
			if (i + 1 >= text.length)
				continue;
			unichar low = [text characterAtIndex:i + 1];
			if (low < 0xdc00 || low > 0xdfff)
				continue;
			if (out.length + 2 > kNotificationMaxBodyLength - 1) {
				truncated = YES;
				break;
			}
			[out appendFormat:@"%C%C", ch, low];
			i++;
			previousWasSpace = NO;
			continue;
		}
		if (ch >= 0xdc00 && ch <= 0xdfff)
			continue;

		BOOL isWhitespace = ch == ' ' || ch == '\t' || ch == '\n' || ch == '\r';
		BOOL isControl = ch < 0x20 || (ch >= 0x7f && ch <= 0x9f);
		BOOL isDirectional = (ch >= 0x200b && ch <= 0x200f) ||
			(ch >= 0x202a && ch <= 0x202e) || (ch >= 0x2060 && ch <= 0x206f);
		BOOL isInvalid = ch == 0xfffc || ch == 0xfffe || ch == 0xffff || ch == 0xfeff;

		if (isWhitespace) {
			if (!previousWasSpace && out.length)
				[out appendString:@" "];
			previousWasSpace = YES;
			continue;
		}
		if (isControl || isDirectional || isInvalid)
			continue;
		if (out.length + 1 > kNotificationMaxBodyLength - 1) {
			truncated = YES;
			break;
		}
		[out appendFormat:@"%C", ch];
		previousWasSpace = NO;
	}

	NSString *clean = [out stringByTrimmingCharactersInSet:
			[NSCharacterSet whitespaceAndNewlineCharacterSet]];
	if (!clean.length)
		return nil;
	if (truncated || text.length > kNotificationMaxBodyLength)
		clean = [clean stringByAppendingString:@"…"];
	return clean;
}

static NSString *TGNotificationAggregateText(NSUInteger count) {
	return TGStr_Notification_AggregateNewMessages((NSInteger)count);
}

static NSString *TGNotificationLockedText(void) {
	return TGStr_PUSH_LOCKED_MESSAGE(@"");
}

static BOOL TGNotifMessageContentIsSelfNarrating(TDMessageContentKind kind) {
	switch (kind) {
		case TDMessageContentKindMessageScreenshotTaken:
		case TDMessageContentKindMessageChatAddMembers:
		case TDMessageContentKindMessageChatDeleteMember:
		case TDMessageContentKindMessageChatJoinByLink:
		case TDMessageContentKindMessageChatJoinByRequest:
		case TDMessageContentKindMessageChatChangeTitle:
		case TDMessageContentKindMessageChatChangePhoto:
		case TDMessageContentKindMessagePinMessage:
			return YES;
		case TDMessageContentKindMessageText:
		case TDMessageContentKindMessageRichMessage:
		case TDMessageContentKindMessageAnimation:
		case TDMessageContentKindMessageAudio:
		case TDMessageContentKindMessageDocument:
		case TDMessageContentKindMessagePaidMedia:
		case TDMessageContentKindMessagePhoto:
		case TDMessageContentKindMessageSticker:
		case TDMessageContentKindMessageVideo:
		case TDMessageContentKindMessageVideoNote:
		case TDMessageContentKindMessageVoiceNote:
		case TDMessageContentKindMessageExpiredPhoto:
		case TDMessageContentKindMessageExpiredVideo:
		case TDMessageContentKindMessageExpiredVideoNote:
		case TDMessageContentKindMessageExpiredVoiceNote:
		case TDMessageContentKindMessageLiveLocation:
		case TDMessageContentKindMessageLocation:
		case TDMessageContentKindMessageVenue:
		case TDMessageContentKindMessageContact:
		case TDMessageContentKindMessageAnimatedEmoji:
		case TDMessageContentKindMessageDice:
		case TDMessageContentKindMessageGame:
		case TDMessageContentKindMessagePoll:
		case TDMessageContentKindMessageStakeDice:
		case TDMessageContentKindMessageStory:
		case TDMessageContentKindMessageChecklist:
		case TDMessageContentKindMessageInvoice:
		case TDMessageContentKindMessageCall:
		case TDMessageContentKindMessageGroupCall:
		case TDMessageContentKindMessageVideoChatScheduled:
		case TDMessageContentKindMessageVideoChatStarted:
		case TDMessageContentKindMessageVideoChatEnded:
		case TDMessageContentKindMessageInviteVideoChatParticipants:
		case TDMessageContentKindMessagePollOptionAdded:
		case TDMessageContentKindMessagePollOptionDeleted:
		case TDMessageContentKindMessageBasicGroupChatCreate:
		case TDMessageContentKindMessageSupergroupChatCreate:
		case TDMessageContentKindMessageChatDeletePhoto:
		case TDMessageContentKindMessageChatOwnerLeft:
		case TDMessageContentKindMessageChatOwnerChanged:
		case TDMessageContentKindMessageChatHasProtectedContentToggled:
		case TDMessageContentKindMessageChatHasProtectedContentDisableRequested:
		case TDMessageContentKindMessageChatJoinFromCommunity:
		case TDMessageContentKindMessageChatAddedToCommunity:
		case TDMessageContentKindMessageChatRemovedFromCommunity:
		case TDMessageContentKindMessageChatUpgradeTo:
		case TDMessageContentKindMessageChatUpgradeFrom:
		case TDMessageContentKindMessageChatSetBackground:
		case TDMessageContentKindMessageChatSetTheme:
		case TDMessageContentKindMessageChatSetMessageAutoDeleteTime:
		case TDMessageContentKindMessageChatBoost:
		case TDMessageContentKindMessageForumTopicCreated:
		case TDMessageContentKindMessageForumTopicEdited:
		case TDMessageContentKindMessageForumTopicIsClosedToggled:
		case TDMessageContentKindMessageForumTopicIsHiddenToggled:
		case TDMessageContentKindMessageSuggestProfilePhoto:
		case TDMessageContentKindMessageSuggestBirthdate:
		case TDMessageContentKindMessageCustomServiceAction:
		case TDMessageContentKindMessageGameScore:
		case TDMessageContentKindMessageManagedBotCreated:
		case TDMessageContentKindMessagePaymentSuccessful:
		case TDMessageContentKindMessagePaymentSuccessfulBot:
		case TDMessageContentKindMessagePaymentRefunded:
		case TDMessageContentKindMessageGiftedPremium:
		case TDMessageContentKindMessagePremiumGiftCode:
		case TDMessageContentKindMessageGiveawayCreated:
		case TDMessageContentKindMessageGiveaway:
		case TDMessageContentKindMessageGiveawayCompleted:
		case TDMessageContentKindMessageGiveawayWinners:
		case TDMessageContentKindMessageGiftedStars:
		case TDMessageContentKindMessageGiftedGrams:
		case TDMessageContentKindMessageGiveawayPrizeStars:
		case TDMessageContentKindMessageGift:
		case TDMessageContentKindMessageUpgradedGift:
		case TDMessageContentKindMessageRefundedUpgradedGift:
		case TDMessageContentKindMessageUpgradedGiftPurchaseOffer:
		case TDMessageContentKindMessageUpgradedGiftPurchaseOfferRejected:
		case TDMessageContentKindMessagePaidMessagesRefunded:
		case TDMessageContentKindMessagePaidMessagePriceChanged:
		case TDMessageContentKindMessageDirectMessagePriceChanged:
		case TDMessageContentKindMessageChecklistTasksDone:
		case TDMessageContentKindMessageChecklistTasksAdded:
		case TDMessageContentKindMessageSuggestedPostApprovalFailed:
		case TDMessageContentKindMessageSuggestedPostApproved:
		case TDMessageContentKindMessageSuggestedPostDeclined:
		case TDMessageContentKindMessageSuggestedPostPaid:
		case TDMessageContentKindMessageSuggestedPostRefunded:
		case TDMessageContentKindMessageContactRegistered:
		case TDMessageContentKindMessageUsersShared:
		case TDMessageContentKindMessageChatShared:
		case TDMessageContentKindMessageBotWriteAccessAllowed:
		case TDMessageContentKindMessageWebAppDataSent:
		case TDMessageContentKindMessageWebAppDataReceived:
		case TDMessageContentKindMessagePassportDataSent:
		case TDMessageContentKindMessagePassportDataReceived:
		case TDMessageContentKindMessageProximityAlertTriggered:
		case TDMessageContentKindMessageBotInvite: case TDMessageContentKindMessageTonConnectRequest: case TDMessageContentKindMessageTonWalletTransfer: case TDMessageContentKindMessageUnpaidMessagesAllowedByLink: case TDMessageContentKindMessageUpgradedGiftOnChainPurchaseOffer: case TDMessageContentKindMessageWidget: case TDMessageContentKindMessageUnsupported:
		case TDMessageContentKindUnknown:
			return NO;
	}
}

static BOOL TGNotificationAlertText(TGClient *tg, TDNotification *notification, NSString *chatName,
		NSString **outTitle, NSString **outBody) {
	TDNotificationType *type = notification.type;
	if (!type)
		return NO;

	NSString *title = @"Telegram";
	if (chatName.length)
		title = chatName;
	NSString *body = nil;

	switch (type.kind) {
		case TDNotificationTypeKindNotificationTypeNewPushMessage: {
			TDNotificationTypeNewPushMessage *push = (TDNotificationTypeNewPushMessage *)type;
			NSString *sender = push.senderName;
			if (sender.length && !chatName.length)
				title = sender;
			body = TGPushNotificationText(push.content, sender);
			if (sender.length && chatName.length && ![sender isEqualToString:chatName] &&
				!TGPushNotificationIsSelfNarrating(push.content))
				body = [NSString stringWithFormat:@"%@: %@", sender, body];
			break;
		}
		case TDNotificationTypeKindNotificationTypeNewMessage: {
			TDNotificationTypeNewMessage *newMessage = (TDNotificationTypeNewMessage *)type;
			TDMessage *message = newMessage.message;
			if (!message)
				break;
			int64_t senderId = 0;
			if (message.senderId.kind == TDMessageSenderKindMessageSenderUser)
				senderId = ((TDMessageSenderUser *)message.senderId).userId;
			NSString *name = nil;
			if (senderId)
				name = [tg nameForUserId:senderId];
			if (!newMessage.showPreview) {
				title = @"Telegram";
				body = TGStr_PUSH_LOCKED_MESSAGE(@"");
				break;
			}
			NSString *preview = [tg previewTextForMessageContent:message.content actorName:name];
			body = TGStr_PUSH_LOCKED_MESSAGE(@"");
			if (preview.length)
				body = preview;
			if (name.length && chatName.length && ![name isEqualToString:chatName] &&
				!TGNotifMessageContentIsSelfNarrating(message.content.kind))
				body = [NSString stringWithFormat:@"%@: %@", name, body];
			else if (name.length && !chatName.length)
				title = name;
			break;
		}
		case TDNotificationTypeKindNotificationTypeNewSecretChat:
			body = TGStr_PUSH_ENCRYPTION_REQUEST(@"");
			break;
		case TDNotificationTypeKindNotificationTypeNewCall:
			body = TGStr_Notification_CallIncoming();
			break;
		case TDNotificationTypeKindUnknown:
			break;
	}

	if (!body.length)
		return NO;
	*outTitle = title;
	*outBody = body;
	return YES;
}

static NSString *TGNotificationToneFileName(long long toneId, NSString *extension) {
	if (toneId < 0)
		return nil;
	NSString *stem = [NSString stringWithFormat:@"%lld", toneId];
	if (![[NSBundle mainBundle] pathForResource:stem ofType:extension])
		return nil;
	return [stem stringByAppendingFormat:@".%@", extension];
}

static __weak TGInAppBannerView *sInAppBanner = nil;
static const NSTimeInterval kInAppBannerSeconds = 3.0;

static NSString *TGNotificationSoundName(long long soundId) {
	if (soundId == 0)
		return nil;

	NSString *fromServer = TGNotificationToneFileName(soundId, @"caf");
	if (fromServer)
		return fromServer;

	NSString *chosen = TGNotificationToneFileName([TGNotificationTone selectedToneId], @"caf");
	if (chosen)
		return chosen;

	return UILocalNotificationDefaultSoundName;
}

@interface TGNotificationManager ()

@property (nonatomic, strong) NSMutableDictionary *chatIdByGroup;
@property (nonatomic, strong) NSMutableDictionary *unreadByList;
@property (nonatomic, strong) NSMutableArray *recentKeys;
@property (nonatomic, strong) NSMutableSet *recentKeySet;
@property (nonatomic, assign) NSTimeInterval lastPresented;
@property (nonatomic, assign) NSTimeInterval aggregateBlockUntil;
@property (nonatomic, assign) NSTimeInterval lastSound;
@property (nonatomic, assign) NSTimeInterval budgetWindowStart;
@property (nonatomic, assign) NSUInteger budgetUsed;
@property (nonatomic, assign) NSInteger unmutedUnread;
@property (nonatomic, assign) BOOL haveUnreadCount;
@property (nonatomic, assign) BOOL started;
@property (nonatomic, strong) id clientUpdateObserverToken;
@property (nonatomic, strong) id scopeUpdateObserverToken;

@end

@implementation TGNotificationManager

+ (instancetype)shared {
	static TGNotificationManager *shared = nil;
	static dispatch_once_t once;
	dispatch_once(&once, ^{ shared = [[TGNotificationManager alloc] init]; });
	return shared;
}

- (id)init {
	self = [super init];
	if (!self)
		return nil;
	_chatIdByGroup = [NSMutableDictionary dictionary];
	_unreadByList = [NSMutableDictionary dictionary];
	_recentKeys = [NSMutableArray array];
	_recentKeySet = [NSMutableSet set];
	return self;
}

- (void)dealloc {
	[[NSNotificationCenter defaultCenter] removeObserver:self];
	if (self.clientUpdateObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.clientUpdateObserverToken];
	if (self.scopeUpdateObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.scopeUpdateObserverToken];
}

#pragma mark - lifecycle

- (void)start {
	if (!self.started) {
		self.started = YES;
		[self requestAlertPermission];
		__weak typeof(self) weakSelf = self;
		self.clientUpdateObserverToken = [TGNotificationUpdate
			observeObject:nil
					queue:nil
					block:^(TGNotificationUpdatePayload *payload) {
						__strong typeof(weakSelf) strongSelf = weakSelf;
						if (!strongSelf)
							return;
						[strongSelf handleClientUpdate:payload];
					}];
		self.scopeUpdateObserverToken = [TGScopeNotificationSettingsDidChange observe:^(TGScopeNotificationSettingsDidChangePayload *payload) {
			__strong typeof(weakSelf) strongSelf = weakSelf;
			if (!strongSelf)
				return;
			[strongSelf handleScopeNotificationSettingsChange:payload];
		}];
	}

	[TGSettingsService setOptionNamed:@"notification_group_count_max" value:TGNetworkOptionInteger(kNotificationGroupCountMax) completion:nil];
	[TGSettingsService setOptionNamed:@"notification_group_size_max" value:TGNetworkOptionInteger(kNotificationGroupSizeMax) completion:nil];
}

- (void)requestAlertPermission {
	UIApplication *app = [UIApplication sharedApplication];
	SEL registerSelector = NSSelectorFromString(@"registerUserNotificationSettings:");
	if (![app respondsToSelector:registerSelector])
		return;

	Class settingsClass = NSClassFromString(@"UIUserNotificationSettings");
	SEL buildSelector = NSSelectorFromString(@"settingsForTypes:categories:");
	if (!settingsClass || ![settingsClass respondsToSelector:buildSelector])
		return;

	NSMethodSignature *signature = [settingsClass methodSignatureForSelector:buildSelector];
	if (!signature)
		return;
	NSInvocation *build = [NSInvocation invocationWithMethodSignature:signature];
	build.selector = buildSelector;
	build.target = settingsClass;
	NSUInteger types = (1 << 0) | (1 << 1) | (1 << 2);
	id categories = nil;
	[build setArgument:&types atIndex:2];
	[build setArgument:&categories atIndex:3];
	[build invoke];

	void *raw = NULL;
	[build getReturnValue:&raw];
	id settings = (__bridge id)raw;
	if (!settings)
		return;

	NSMethodSignature *registerSignature = [app methodSignatureForSelector:registerSelector];
	if (!registerSignature)
		return;
	NSInvocation *registration = [NSInvocation invocationWithMethodSignature:registerSignature];
	registration.selector = registerSelector;
	registration.target = app;
	[registration setArgument:&settings atIndex:2];
	[registration invoke];
}

- (void)applicationDidBecomeActive {
	[self flushDeliveredNotifications];
	if (self.haveUnreadCount)
		[self setBadge:[TGSettingsService totalUnreadBadgeCount]];
}

- (void)applicationDidEnterBackground {
	if (self.haveUnreadCount)
		[self setBadge:[TGSettingsService totalUnreadBadgeCount]];
}

#pragma mark - updates

- (void)handleClientUpdate:(TGNotificationUpdatePayload *)payload {
	TDUpdate *update = payload.update;
	if ([update isKindOfClass:[TDUpdateNotificationGroup class]])
		[self applyNotificationGroup:(TDUpdateNotificationGroup *)update];
	else if ([update isKindOfClass:[TDUpdateActiveNotifications class]])
		[self applyActiveNotifications:(TDUpdateActiveNotifications *)update];
	else if ([update isKindOfClass:[TDUpdateChatReadInbox class]])
		[self applyReadInbox:(TDUpdateChatReadInbox *)update];
	else if ([update isKindOfClass:[TDUpdateChatNotificationSettings class]])
		[self applyChatNotificationSettings:(TDUpdateChatNotificationSettings *)update];
	else if ([update isKindOfClass:[TDUpdateUnreadMessageCount class]])
		[self applyUnreadMessageCount:(TDUpdateUnreadMessageCount *)update];
}

- (void)applyActiveNotifications:(TDUpdateActiveNotifications *)update {
	for (TDNotificationGroup *group in update.groups) {
		if (!group.chatId)
			continue;
		self.chatIdByGroup[@(group.identifier)] = @(group.chatId);
	}
}

- (void)applyNotificationGroup:(TDUpdateNotificationGroup *)update {
	NSInteger groupId = update.notificationGroupId;
	int64_t chatId = update.chatId;
	int64_t settingsChatId = update.notificationSettingsChatId;
	if (!settingsChatId)
		settingsChatId = chatId;
	long long soundId = update.notificationSoundId;

	if (chatId)
		self.chatIdByGroup[@(groupId)] = @(chatId);

	NSArray<NSNumber *> *removed = update.removedNotificationIds;
	if (removed.count)
		[self cancelPendingLocalNotificationsForChat:chatId matchingIds:[NSSet setWithArray:removed]];

	NSArray<TDNotification *> *added = update.addedNotifications;
	if (!added.count)
		return;

	if ([[TGClient shared] isChatMuted:settingsChatId]) {
		[[TGClient shared] removeNotificationGroup:groupId
								upToNotificationId:NSIntegerMax];
		return;
	}

	for (TDNotification *notification in added) {
		int32_t topicId = [[TGClient shared] forumTopicIdForNotification:notification];
		if (topicId && [[TGClient shared] isForumTopicMuted:topicId inChat:chatId])
			continue;
		[self presentNotification:notification
							group:groupId
							 chat:chatId
						  soundId:soundId
							batch:added.count];
	}
}

- (void)applyReadInbox:(TDUpdateChatReadInbox *)update {
	if (update.unreadCount != 0)
		return;
	[self clearNotificationsForChat:update.chatId];
}

- (void)applyChatNotificationSettings:(TDUpdateChatNotificationSettings *)update {
	TDChatNotificationSettings *settings = update.notificationSettings;
	if (!settings)
		return;
	int64_t chatId = update.chatId;
	TGClient *tg = [TGClient shared];
	TDChat *chat = [tg chatInfoForId:chatId];
	if (!chat)
		return;
	NSNumber *scopeDefault = tg.scopeMuteForByScope[@(TGChatNotificationScope(chat))];
	if (!TGEffectiveChatMuted(settings.useDefaultMuteFor, settings.muteFor, scopeDefault.longLongValue))
		return;
	[self clearNotificationsForChat:chatId];
}

- (void)handleScopeNotificationSettingsChange:(TGScopeNotificationSettingsDidChangePayload *)payload {
	TDNotificationSettingsScopeKind scope = (TDNotificationSettingsScopeKind)payload.scope;
	TGClient *tg = [TGClient shared];
	NSNumber *scopeDefault = tg.scopeMuteForByScope[@(scope)];
	for (TDChat *chat in [tg.chatsById.allValues copy]) {
		if (!chat.notificationSettings.useDefaultMuteFor)
			continue;
		if (TGChatNotificationScope(chat) != scope)
			continue;
		if (!TGChatIsMuted(chat, scopeDefault.longLongValue))
			continue;
		[self clearNotificationsForChat:chat.identifier];
	}
}

- (void)applyUnreadMessageCount:(TDUpdateUnreadMessageCount *)update {
	NSString *listType = nil;
	if ([update.chatList isKindOfClass:[TDChatListMain class]])
		listType = @"chatListMain";
	else if ([update.chatList isKindOfClass:[TDChatListArchive class]])
		listType = @"chatListArchive";
	if (!listType)
		return;

	self.unreadByList[listType] = @(update.unreadUnmutedCount);

	NSInteger total = 0;
	for (NSNumber *count in [self.unreadByList allValues])
		total += [count integerValue];
	self.unmutedUnread = total < 0 ? 0 : total;
	self.haveUnreadCount = YES;

	if ([UIApplication sharedApplication].applicationState != UIApplicationStateActive)
		[self setBadge:[TGSettingsService totalUnreadBadgeCount]];
}

#pragma mark - presentation

- (void)presentNotification:(TDNotification *)notification
					  group:(NSInteger)groupId
					   chat:(int64_t)chatId
					soundId:(long long)soundId
					  batch:(NSUInteger)batchCount {
	UIApplication *app = [UIApplication sharedApplication];
	BOOL foreground = app.applicationState == UIApplicationStateActive;
	if (foreground && chatId != 0 && chatId == [TGClient shared].openChatId)
		return;

	NSInteger notificationId = notification.identifier;
	NSString *key = [NSString stringWithFormat:@"%d:%d", (int)groupId, (int)notificationId];
	if ([self.recentKeySet containsObject:key])
		return;
	[self rememberKey:key];

	if (![self consumeBudget])
		return;

	TGClient *tg = [TGClient shared];
	NSString *chatName = [tg titleForChatId:chatId];
	NSString *contentTitle = nil;
	NSString *contentBody = nil;
	if (!TGNotificationAlertText(tg, notification, chatName, &contentTitle, &contentBody))
		return;

	TDNotificationType *type = notification.type;
	BOOL locked = foreground ? [[TGPasscodeLock shared] isLocked]
							 : [[TGPasscodeLock shared] isLockedOrWillLockOnReturn];
	BOOL previewHidden = locked ||
		(type.kind == TDNotificationTypeKindNotificationTypeNewMessage &&
			!((TDNotificationTypeNewMessage *)type).showPreview);

	NSString *title = locked ? nil : contentTitle;
	NSString *body = contentBody;
	BOOL isAggregate = batchCount >= kNotificationAggregateThreshold;
	if (isAggregate)
		body = TGNotificationAggregateText(batchCount);
	else if (locked)
		body = TGNotificationLockedText();

	NSString *safe = TGNotificationSafeText(body);
	if (!safe.length)
		return;

	NSTimeInterval now = CFAbsoluteTimeGetCurrent();
	if (now < self.aggregateBlockUntil)
		return;
	if (self.lastPresented != 0.0 && now - self.lastPresented < kNotificationMinimumInterval)
		return;
	self.lastPresented = now;
	if (isAggregate)
		self.aggregateBlockUntil = now + kNotificationAggregateBlock;

	if (foreground) {
		BOOL silent = notification.isSilent;
		dispatch_async(dispatch_get_main_queue(), ^{
			[self presentInAppFeedbackChatId:chatId title:title body:safe silent:silent];
		});
		return;
	}

	UILocalNotification *local = [[UILocalNotification alloc] init];
	if (!local)
		return;

	BOOL canShowAlertTitle = [local respondsToSelector:NSSelectorFromString(@"setAlertTitle:")];
	NSString *alertBody = safe;
	if (!isAggregate && !locked && !previewHidden && !canShowAlertTitle &&
		title.length && ![safe hasPrefix:title])
		alertBody = [NSString stringWithFormat:@"%@: %@", title, safe];
	local.alertBody = alertBody;
	local.alertAction = TGStr_Notification_ViewAction();
	local.userInfo = @{
		@"chatId" : @(chatId),
		@"groupId" : @(groupId),
		@"notificationId" : @(notificationId),
		@"topicId" : @([[TGClient shared] forumTopicIdForNotification:notification]),
	};

	NSInteger approximateBadge = [TGSettingsService totalUnreadBadgeCount];
	local.applicationIconBadgeNumber = approximateBadge < 0 ? 0 : approximateBadge;

	NSString *sound = notification.isSilent
		? nil
		: TGNotificationSoundName(soundId);
	if (sound) {
		if (self.lastSound != 0.0 && now - self.lastSound < kNotificationMinimumSoundInterval)
			sound = nil;
		else
			self.lastSound = now;
	}
	local.soundName = sound;

	if (title.length && canShowAlertTitle)
		[local setValue:title forKey:@"alertTitle"];

	dispatch_async(dispatch_get_main_queue(), ^{
		if ([UIApplication sharedApplication].applicationState != UIApplicationStateActive)
			[[UIApplication sharedApplication] presentLocalNotificationNow:local];
	});
}

#pragma mark - in-app feedback

- (void)presentInAppFeedbackChatId:(int64_t)chatId
							 title:(NSString *)title
							  body:(NSString *)body
							silent:(BOOL)silent {
	if (!silent) {
		if ([TGPreferences inAppSoundsEnabled])
			[TGNotificationManager previewToneId:[TGNotificationTone selectedToneId]];
		if ([TGPreferences inAppVibrateEnabled])
			AudioServicesPlaySystemSound(kSystemSoundID_Vibrate);
	}
	if (![TGPreferences inAppPreviewEnabled])
		return;
	[self showInAppBannerChatId:chatId title:title body:body];
}

- (void)showInAppBannerChatId:(int64_t)chatId title:(NSString *)title body:(NSString *)body {
	UIWindow *window = [UIApplication sharedApplication].keyWindow;
	if (!window)
		return;
	[self dismissInAppBanner];

	CGFloat width = window.bounds.size.width;
	CGFloat height = 56.0f;
	TGInAppBannerView *banner = [[TGInAppBannerView alloc] initWithFrame:
			CGRectMake(0, -height, width, height)];
	banner.chatId = chatId;
	banner.backgroundColor = [[TGTheme shared] listBackgroundColour];
	banner.layer.shadowColor = [UIColor blackColor].CGColor;
	banner.layer.shadowOpacity = 0.3f;
	banner.layer.shadowOffset = CGSizeMake(0, 1);
	banner.layer.shadowRadius = 3;

	UILabel *titleLabel = [[UILabel alloc] initWithFrame:CGRectMake(12, 6, width - 24, 18)];
	titleLabel.font = [UIFont boldSystemFontOfSize:14];
	titleLabel.textColor = [[TGTheme shared] primaryTextColour];
	titleLabel.backgroundColor = [UIColor clearColor];
	titleLabel.text = title.length ? title : TGStr_Tour_Title1();
	[banner addSubview:titleLabel];

	UILabel *bodyLabel = [[UILabel alloc] initWithFrame:CGRectMake(12, 26, width - 24, 24)];
	bodyLabel.font = [UIFont systemFontOfSize:13];
	bodyLabel.textColor = [[TGTheme shared] secondaryTextColour];
	bodyLabel.backgroundColor = [UIColor clearColor];
	bodyLabel.numberOfLines = 1;
	bodyLabel.lineBreakMode = NSLineBreakByTruncatingTail;
	bodyLabel.text = body;
	[banner addSubview:bodyLabel];

	[banner addGestureRecognizer:[[UITapGestureRecognizer alloc]
									 initWithTarget:self
											 action:@selector(inAppBannerTapped:)]];
	[window addSubview:banner];
	sInAppBanner = banner;

	CGRect statusBarFrame = [UIApplication sharedApplication].statusBarFrame;
	CGFloat statusBarHeight = MIN(statusBarFrame.size.width, statusBarFrame.size.height);
	if (statusBarHeight < 1.0f)
		statusBarHeight = 20.0f;

	CGRect resting = banner.frame;
	resting.origin.y = statusBarHeight;
	[UIView animateWithDuration:0.25 animations:^{
		banner.frame = resting;
	}];

	[self performSelector:@selector(dismissInAppBannerIfCurrent:)
			   withObject:banner
			   afterDelay:kInAppBannerSeconds];
}

- (void)dismissInAppBannerIfCurrent:(TGInAppBannerView *)banner {
	if (sInAppBanner == banner)
		[self dismissInAppBanner];
}

- (void)dismissInAppBanner {
	TGInAppBannerView *banner = sInAppBanner;
	if (!banner)
		return;
	sInAppBanner = nil;
	[NSObject cancelPreviousPerformRequestsWithTarget:self
											 selector:@selector(dismissInAppBannerIfCurrent:)
											   object:banner];
	CGRect resting = banner.frame;
	resting.origin.y = -resting.size.height;
	[UIView animateWithDuration:0.2 animations:^{
		banner.frame = resting;
	} completion:^(BOOL done) {
		[banner removeFromSuperview];
	}];
}

- (void)inAppBannerTapped:(UITapGestureRecognizer *)recognizer {
	TGInAppBannerView *banner = (TGInAppBannerView *)recognizer.view;
	int64_t chatId = banner.chatId;
	[self dismissInAppBanner];
	if (!chatId)
		return;
	[TGNotificationManagerDidRequestOpenChat postObject:self chatId:chatId];
}

- (BOOL)consumeBudget {
	NSTimeInterval now = CFAbsoluteTimeGetCurrent();
	if (self.budgetWindowStart == 0.0 || now - self.budgetWindowStart >= kNotificationBudgetWindow) {
		self.budgetWindowStart = now;
		self.budgetUsed = 0;
	}
	if (self.budgetUsed >= kNotificationBudgetPerWindow)
		return NO;
	self.budgetUsed++;
	return YES;
}

- (void)rememberKey:(NSString *)key {
	[self.recentKeySet addObject:key];
	[self.recentKeys addObject:key];
	while (self.recentKeys.count > kNotificationRecentKeyLimit) {
		NSString *oldest = [self.recentKeys objectAtIndex:0];
		[self.recentKeySet removeObject:oldest];
		[self.recentKeys removeObjectAtIndex:0];
	}
}

#pragma mark - clearing

- (void)clearNotificationsForChat:(int64_t)chatId {
	if (!chatId)
		return;

	NSMutableArray *groups = [NSMutableArray array];
	for (NSNumber *group in [self.chatIdByGroup allKeys])
		if ([self.chatIdByGroup[group] longLongValue] == chatId)
			[groups addObject:group];

	for (NSNumber *group in groups) {
		[[TGClient shared] removeNotificationGroup:[group integerValue]
								upToNotificationId:NSIntegerMax];
		[self.chatIdByGroup removeObjectForKey:group];
	}

	[self cancelPendingLocalNotificationsForChat:chatId matchingIds:nil];

	if (![TGSettingsService totalUnreadBadgeCount])
		[self flushDeliveredNotifications];
}

- (void)discardEverythingForAccountSwitch {
	UIApplication *app = [UIApplication sharedApplication];
	[app cancelAllLocalNotifications];
	[self.chatIdByGroup removeAllObjects];
	[self.unreadByList removeAllObjects];
	[self setBadge:0];
	NSLog(@"TGNotificationManager: notifications discarded for the account switch");
}

- (void)cancelPendingLocalNotificationsForChat:(int64_t)chatId matchingIds:(NSSet *)notificationIds {
	if (!chatId)
		return;
	UIApplication *app = [UIApplication sharedApplication];
	for (UILocalNotification *scheduled in [app scheduledLocalNotifications]) {
		if ([scheduled.userInfo[@"chatId"] longLongValue] != chatId)
			continue;
		if (notificationIds && ![notificationIds containsObject:scheduled.userInfo[@"notificationId"]])
			continue;
		[app cancelLocalNotification:scheduled];
	}
}

- (void)flushDeliveredNotifications {
	UIApplication *app = [UIApplication sharedApplication];
	if (![UIApplication instancesRespondToSelector:@selector(setApplicationIconBadgeNumber:)])
		return;
	NSArray *scheduled = [app scheduledLocalNotifications];
	app.applicationIconBadgeNumber = 1;
	app.applicationIconBadgeNumber = 0;
	if (scheduled.count)
		[app setScheduledLocalNotifications:scheduled];
}

- (void)setBadge:(NSInteger)count {
	if (![UIApplication instancesRespondToSelector:@selector(setApplicationIconBadgeNumber:)])
		return;
	[UIApplication sharedApplication].applicationIconBadgeNumber = count < 0 ? 0 : count;
}

#pragma mark - taps

- (int64_t)chatIdForLocalNotification:(UILocalNotification *)notification {
	NSDictionary *info = notification.userInfo;
	if (![info isKindOfClass:[NSDictionary class]])
		return 0;
	return [info[@"chatId"] longLongValue];
}

- (int64_t)threadIdForLocalNotification:(UILocalNotification *)notification {
	NSDictionary *info = notification.userInfo;
	if (![info isKindOfClass:[NSDictionary class]])
		return 0;
	return [info[@"topicId"] longLongValue];
}

#pragma mark - tones

+ (void)previewToneId:(long long)toneId {
	NSString *stem = [NSString stringWithFormat:@"%lld", toneId];
	NSString *path = [[NSBundle mainBundle] pathForResource:stem ofType:@"caf"];
	if (!path.length)
		return;

	static SystemSoundID playing = 0;
	if (playing != 0) {
		AudioServicesDisposeSystemSoundID(playing);
		playing = 0;
	}
	NSURL *url = [NSURL fileURLWithPath:path];
	if (AudioServicesCreateSystemSoundID((__bridge CFURLRef)url, &playing) != kAudioServicesNoError) {
		playing = 0;
		return;
	}
	AudioServicesPlaySystemSound(playing);
}

@end
