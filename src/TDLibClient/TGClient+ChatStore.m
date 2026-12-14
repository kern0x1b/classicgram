#import "TDLib.h"
#import "TGClient+ChatStore.h"
#import "TGClient+Private.h"
#import "TGClient+ChatState.h"
#import "TGClient+UserStatus.h"
#import "TGClient+ChatManagement.h"
#import "TGClient+SecretChats.h"
#import "TGClient+TDSenders.h"
#import "TGChatDerivation.h"
#import "TGChatListOutgoingState.h"
#import "TGChatListPreviewAuthor.h"
#import "TGMessagePreview.h"
#import "TGNotificationCatalog.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGUpdateRoutes.h"
#import "TGPerfSlow.h"

static NSArray<TDChatPosition *> *TGChatStoreReplacingPosition(NSArray<TDChatPosition *> *positions,
	TDChatPosition *position) {
	NSMutableArray<TDChatPosition *> *out = [NSMutableArray array];
	for (TDChatPosition *existing in positions) {
		if (existing.list.kind != position.list.kind)
			[out addObject:existing];
	}
	[out addObject:position];
	return out;
}

static BOOL TGChatStoreIsListPosition(TDChatPosition *position) {
	return position.list.kind == TDChatListKindChatListMain ||
		position.list.kind == TDChatListKindChatListArchive;
}

static void TGChatStorePostChangeNotification(TDUpdateKind kind, int64_t chatId) {
	switch (kind) {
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
		case TDUpdateKindUpdateChatReadOutbox:
			[TGChatReadOutboxDidChange postObject:@(chatId) chatId:chatId];
			break;
		case TDUpdateKindUpdateChatDraftMessage:
			[TGChatDraftDidChange postObject:@(chatId) chatId:chatId];
			break;
		case TDUpdateKindUpdateChatVideoChat:
			[TGChatVideoChatDidChange postObject:@(chatId) chatId:chatId];
			break;
		case TDUpdateKindUpdateChatEmojiStatus:
			[TGChatEmojiStatusDidChange postObject:@(chatId) chatId:chatId];
			break;
		case TDUpdateKindUpdateChatNotificationSettings:
			[TGChatNotificationSettingsDidChange postObject:@(chatId) chatId:chatId];
			break;
		case TDUpdateKindUpdateChatIsTranslatable:
			[TGChatIsTranslatableDidChange postObject:@(chatId) chatId:chatId];
			break;
		case TDUpdateKindUpdateAuthorizationState:
		case TDUpdateKindUpdateNewMessage:
		case TDUpdateKindUpdateMessageSendAcknowledged:
		case TDUpdateKindUpdateMessageSendSucceeded:
		case TDUpdateKindUpdateMessageSendFailed:
		case TDUpdateKindUpdateMessageContent:
		case TDUpdateKindUpdateMessageEphemeralContent:
		case TDUpdateKindUpdateMessageEdited:
		case TDUpdateKindUpdateMessageIsPinned:
		case TDUpdateKindUpdateMessageInteractionInfo:
		case TDUpdateKindUpdateMessageContentOpened:
		case TDUpdateKindUpdateMessageMentionRead:
		case TDUpdateKindUpdateMessageUnreadReactions:
		case TDUpdateKindUpdateMessageContainsUnreadPollVotes:
		case TDUpdateKindUpdateMessageFactCheck:
		case TDUpdateKindUpdateMessageSuggestedPostInfo:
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
		case TDUpdateKindUpdateChatActionBar:
		case TDUpdateKindUpdateChatBusinessBotManageBar:
		case TDUpdateKindUpdateChatAvailableReactions:
		case TDUpdateKindUpdateChatMessageSender:
		case TDUpdateKindUpdateChatMessageAutoDeleteTime:
		case TDUpdateKindUpdateChatPendingJoinRequests:
		case TDUpdateKindUpdateChatReplyMarkup:
		case TDUpdateKindUpdateChatBackground:
		case TDUpdateKindUpdateChatTheme:
		case TDUpdateKindUpdateChatUnreadMentionCount:
		case TDUpdateKindUpdateChatUnreadReactionCount:
		case TDUpdateKindUpdateChatUnreadPollVoteCount:
		case TDUpdateKindUpdateChatDefaultDisableNotification:
		case TDUpdateKindUpdateChatHasProtectedContent:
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
			break;
	}
}

@implementation TGClient (ChatStore)

- (TDChat *)chatForId:(int64_t)chatId {
	return self.chatsById[@(chatId)];
}

- (TDSupergroup *)supergroupForChat:(TDChat *)chat {
	int64_t supergroupId = TGChatSupergroupId(chat);
	return supergroupId ? self.supergroupsById[@(supergroupId)] : nil;
}

- (BOOL)isForumChat:(TDChat *)chat {
	return [self supergroupForChat:chat].isForum;
}

- (BOOL)isAdministeredDirectMessagesChat:(TDChat *)chat {
	return [self supergroupForChat:chat].isAdministeredDirectMessagesGroup;
}

- (void)storeSupergroup:(TDSupergroup *)group {
	if (!group.identifier)
		return;
	[self capSupergroupFlagRegistriesIfNeeded];
	self.supergroupsById[@(group.identifier)] = group;
	[self rebuildChats];
}

- (void)mergeChat:(TDChat *)chat {
	if (!chat.identifier)
		return;
	NSNumber *chatId = @(chat.identifier);
	[self rememberSecretChatType:chat.type chatId:chat.identifier];

	if (!self.chatsConfirmedByServer)
		self.chatsConfirmedByServer = [NSMutableSet set];
	[self.chatsConfirmedByServer addObject:chatId];

	TDChat *previous = self.chatsById[chatId];
	self.chatsById[chatId] = chat;
	if (!previous || previous.lastReadOutboxMessageId != chat.lastReadOutboxMessageId)
		[TGChatReadOutboxDidChange postObject:chatId chatId:chat.identifier];

	int64_t supergroupId = TGChatSupergroupId(chat);
	if (supergroupId && !self.supergroupsById[@(supergroupId)]) {
		__weak typeof(self) weakSelf = self;
		[self tdGetSupergroupWithSupergroupId:supergroupId completion:^(TDSupergroup *group, TDError *error) {
			TGClient *strongSelf = weakSelf;
			if (strongSelf && group)
				[strongSelf storeSupergroup:group];
		}];
	}
	[self rebuildChats];
}

- (void)replaceChatId:(int64_t)chatId with:(TDChat * (^)(TDChat *chat))change {
	TDChat *chat = self.chatsById[@(chatId)];
	if (chat)
		self.chatsById[@(chatId)] = change(chat);
}

- (void)applyChatUpdate:(TDUpdate *)typed {
	int64_t chatIdValue = TGChatIdOfChatUpdate(typed);
	if (!chatIdValue)
		return;
	NSNumber *chatId = @(chatIdValue);

	if (!self.chatsConfirmedByServer)
		self.chatsConfirmedByServer = [NSMutableSet set];
	[self.chatsConfirmedByServer addObject:chatId];

	TDChat *chat = self.chatsById[chatId];
	if (typed.kind == TDUpdateKindUpdateChatPosition) {
		TDUpdateChatPosition *u = (TDUpdateChatPosition *)typed;
		if (!TGChatStoreIsListPosition(u.position))
			return;
		if (chat)
			self.chatsById[chatId] = [chat withPositions:TGChatStoreReplacingPosition(chat.positions, u.position)];
	} else {
		TDChat *changed = chat ? [TDChatRepository applyUpdate:typed toChat:chat] : nil;
		if (changed)
			self.chatsById[chatId] = changed;
		TGChatStorePostChangeNotification(typed.kind, chatIdValue);
	}
	[self rebuildChats];
}

- (NSString *)previewTextForChat:(TDChat *)chat {
	TDMessage *last = chat.lastMessage;
	NSString *text = TGMessagePreview(last, TGCurrentFlattenContext());
	BOOL isGroup = TGChatIsGroup(chat);
	BOOL isChannelPost = last.isChannelPost;
	if (!isGroup || isChannelPost)
		return text;

	if (last.isOutgoing)
		return TGChatListPreviewWithAuthor(text, isGroup, YES, isChannelPost, nil,
			TGStr_DialogList_You());

	TDMessageSender *sender = last.senderId;
	int64_t senderUserId = sender.kind == TDMessageSenderKindMessageSenderUser
		? ((TDMessageSenderUser *)sender).userId
		: 0;
	if (!senderUserId) {
		int64_t senderChatId = sender.kind == TDMessageSenderKindMessageSenderChat
			? ((TDMessageSenderChat *)sender).chatId
			: 0;
		TDChat *senderChat = senderChatId ? [self chatForId:senderChatId] : nil;
		NSString *chatTitle = senderChat ? TGChatTitle(senderChat, [self savedMessagesChatId]) : nil;
		return TGChatListPreviewWithAuthor(text, isGroup, NO, isChannelPost, chatTitle, nil);
	}

	NSString *who = [self nameForUserId:senderUserId];
	if (!who.length) {
		[self ensureUserNameForChatList:senderUserId];
		if ([self.userNameLookupStates[@(senderUserId)] integerValue] != TGUserNameLookupUnresolved)
			return text;
		who = TGStr_Contacts_UnknownName();
	}
	return TGChatListPreviewWithAuthor(text, isGroup, NO, isChannelPost, who, nil);
}

- (NSString *)chatActionPhraseForChatId:(int64_t)chatId {
	return self.chatActionsByChatId[@(chatId)][@"action"] ?: @"";
}

- (BOOL)isOnlineChat:(TDChat *)chat {
	return TGChatIsPrivate(chat) && [self cachedPresenceForUserId:chat.identifier].isOnline;
}

- (void)rebuildChats {
	NSTimeInterval slowStart = TGPerfSlowBegin();
	NSMutableArray<TDChat *> *main = [NSMutableArray array];
	NSMutableArray<TDChat *> *archived = [NSMutableArray array];
	TGChatsSplitByList(self.chatsById.allValues, main, archived);

	self.chats = main;
	self.archivedChats = archived;
	TGPerfSlowFinish(@"chats rebuild", slowStart);

	[self scheduleChatsChanged];
}

- (void)scheduleChatsChanged {
	if (self.chatsNotifyScheduled)
		return;
	self.chatsNotifyScheduled = YES;
	__weak typeof(self) weakSelf = self;
	dispatch_async(dispatch_get_main_queue(), ^{
		TGClient *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.chatsNotifyScheduled = NO;
		if ([UIApplication sharedApplication].applicationState != UIApplicationStateActive) {
			strongSelf.chatsChangedWhileBackgrounded = YES;
			[strongSelf saveCachedChatsThrottled];
			return;
		}
		strongSelf.chatsChangedWhileBackgrounded = NO;
		[strongSelf postChatsAndArchiveChanged];
		[strongSelf saveCachedChatsThrottled];
	});
}

@end
