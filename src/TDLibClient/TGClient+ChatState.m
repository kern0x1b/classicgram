#import "TGChatDerivation.h"
#import "TGNotificationCatalog.h"
#import "TGClient+ChatStore.h"
#import "TGClient+ChatState.h"
#import "TDLib.h"
#import "TDRegistry.h"
#import "TGClient+Private.h"
#import "TGClient+TDSenders.h"
#import "TGClient+ChatManagement.h"
#import "TGUserDisplayName.h"
#import "TGClient+SecretChats.h"
#import "TGClient+Private.h"
#import "TGChatListPreviewAuthor.h"
#import "TGChatListOutgoingState.h"
#import "TGFlattenChatState.h"
#import "TGUserStatusDerivation.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient+Network.h"
#import "TGClient+ChatList.h"
#import "TGClient+Notifications.h"
#import "TGClient+Stories.h"
#import "TGClient+Reactions.h"
#import "TGClient+Bots.h"
#import "TGClient+Contacts.h"
#import "TGClient+AppSettings.h"
#import "TGClient+UserStatus.h"
#import "TGClient+Account.h"
#import "TGClient+Messages.h"
#import "TGClient+DirectMessages.h"
#import "TGClient+WebLinks.h"
#import "TGClient+AiWriting.h"
#import "TGCall.h"
#import "TGBackgroundSession.h"
#import "TGDiskCache.h"
#import "TGAccountManager.h"
#import "TGRemoteImageView.h"
#import "AppDelegate.h"
#import <UIKit/UIKit.h>

static TDNotificationSettingsScope *TGScopeObject(NSString *scope) {
	if ([scope isEqualToString:@"groups"])
		return [[TDNotificationSettingsScopeGroupChats alloc] init];
	if ([scope isEqualToString:@"channels"])
		return [[TDNotificationSettingsScopeChannelChats alloc] init];
	return [[TDNotificationSettingsScopePrivateChats alloc] init];
}

static NSString *TGScopeNameOf(TDNotificationSettingsScope *scope) {
	if (scope.kind == TDNotificationSettingsScopeKindNotificationSettingsScopeGroupChats)
		return @"groups";
	if (scope.kind == TDNotificationSettingsScopeKindNotificationSettingsScopeChannelChats)
		return @"channels";
	return @"private";
}

@implementation TGClient (ChatState)

#pragma mark - account settings

#pragma mark - effective mute state

- (BOOL)effectiveMutedForChat:(TDChat *)chat {
	NSNumber *scopeDefault = self.scopeMuteForByScope[TGChatNotificationScope(chat)];
	return TGChatIsMuted(chat, scopeDefault.longLongValue);
}

- (void)storeScopeDefaultMuteFor:(NSNumber *)muteFor forScope:(NSString *)scope {
	if ([self.scopeMuteForByScope[scope] isEqual:muteFor])
		return;
	self.scopeMuteForByScope[scope] = muteFor;
	[self rebuildChats];
	[TGScopeNotificationSettingsDidChange postObject:self scope:scope];
}

- (void)loadNotificationScopeDefaults {
	for (NSString *scope in @[ @"private", @"groups", @"channels" ]) {
		__weak typeof(self) weakSelf = self;
		[self tdGetScopeNotificationSettingsWithScope:TGScopeObject(scope) completion:^(TDScopeNotificationSettings *settings, TDError *error) {
			TGClient *strongSelf = weakSelf;
			if (!strongSelf || error)
				return;
			[strongSelf storeScopeDefaultMuteFor:@(settings.muteFor) forScope:scope];
		}];
	}
}

- (void)applyScopeNotificationSettingsUpdate:(TDUpdateScopeNotificationSettings *)typed {
	[self storeScopeDefaultMuteFor:@(typed.notificationSettings.muteFor) forScope:TGScopeNameOf(typed.scope)];
}

- (void)accountTtlWithCompletion:(void (^)(BOOL ok, NSInteger days))completion {
	[self tdGetAccountTtlWithCompletion:^(TDAccountTtl *ttl, TDError *error) {
		if (!completion)
			return;
		if (error) {
			completion(NO, 0);
			return;
		}
		completion(YES, ttl.days);
	}];
}

- (void)setLanguage:(NSString *)packId {
	[self tdSetOptionWithName:@"language_pack_id" value:[[TDOptionValueString alloc] initWithValue:packId ?: @"en"] completion:nil];
}

- (void)chatWithUsername:(NSString *)username
			  completion:(void (^)(int64_t, NSString *))completion {
	[self tdSearchPublicChatWithUsername:username ?: @"" completion:^(TDChat *chat, TDError *error) {
		if (completion)
			completion(chat.identifier, chat.title);
	}];
}

- (void)setChat:(int64_t)chatId muted:(BOOL)muted {
	[self setChat:chatId muteForSeconds:(muted ? kNotificationMuteForever : 0)completion:nil];
}

- (NSNumber *)photoFileIdForChat:(int64_t)chatId {
	TDChat *chat = self.chatsById[@(chatId)];
	return chat ? TGChatPhotoFileId(chat, [self savedMessagesChatId]) : nil;
}

- (TDChat *)chatInfoForId:(int64_t)chatId {
	return self.chatsById[@(chatId)];
}

- (TGPeerBadges *)cachedCredibilityForChatId:(int64_t)chatId {
	TDChat *chat = self.chatsById[@(chatId)];
	if (!chat)
		return nil;
	if (TGChatIsPrivate(chat)) {
		TDVerificationStatus *verification = self.userRecordsById[@(chatId)].verificationStatus;
		return verification ? [TGPeerBadges badgesWithVerification:verification isPremium:NO] : nil;
	}
	TDVerificationStatus *verification = [self supergroupForChat:chat].verificationStatus;
	return [TGPeerBadges badgesWithVerified:verification.isVerified
									   scam:verification.isScam
									   fake:verification.isFake
									premium:NO];
}

- (BOOL)cachedPremiumForChatId:(int64_t)chatId {
	if (!TGChatIsPrivate(self.chatsById[@(chatId)]))
		return NO;
	return self.userRecordsById[@(chatId)].isPremium;
}

- (void)photoFileIdForChat:(int64_t)chatId completion:(void (^)(NSNumber *))completion {
	NSNumber *known = [self photoFileIdForChat:chatId];
	if (known && known.longLongValue > 0) {
		if (completion)
			completion(known);
		return;
	}
	[self tdGetChatWithChatId:chatId completion:^(TDChat *chat, TDError *error) {
		NSNumber *fileId = chat.photo.small ? @(chat.photo.small.identifier) : nil;
		if (completion)
			completion(fileId);
	}];
}

- (void)messageCountInChat:(int64_t)chatId filter:(NSString *)filter
				completion:(void (^)(NSInteger))completion {
	TDSearchMessagesFilter *typedFilter = [[TDClassForTypeName(filter ?: @"searchMessagesFilterEmpty") alloc] init];
	[self tdGetChatMessageCountWithChatId:chatId topicId:nil filter:typedFilter returnLocal:NO completion:^(TDCount *result, TDError *error) {
		if (!completion)
			return;
		if (!result) {
			completion(-1);
			return;
		}
		completion(MAX((NSInteger)0, result.countValue));
	}];
}

- (NSString *)nameForUserId:(int64_t)userId {
	return self.usersById[@(userId)];
}

- (NSString *)usernameForUserId:(int64_t)userId {
	return TGActiveUsername(self.userRecordsById[@(userId)]);
}

- (void)memberCountForChat:(int64_t)chatId completion:(void (^)(NSInteger count))completion {
	TDChat *known = self.chatsById[@(chatId)];
	int64_t basicGroupId = TGChatBasicGroupId(known);
	int64_t supergroupId = TGChatSupergroupId(known);
	if (!basicGroupId && !supergroupId) {
		[self resolveMemberCountForChat:chatId completion:completion];
		return;
	}
	if (basicGroupId) {
		[self tdGetBasicGroupFullInfoWithBasicGroupId:basicGroupId completion:^(TDBasicGroupFullInfo *full, TDError *error) {
			if (completion)
				completion(full.members.count);
		}];
		return;
	}
	[self tdGetSupergroupFullInfoWithSupergroupId:supergroupId completion:^(TDSupergroupFullInfo *full, TDError *error) {
		if (completion)
			completion(full.memberCount);
	}];
}

- (void)resolveMemberCountForChat:(int64_t)chatId
					   completion:(void (^)(NSInteger count))completion {
	[self tdGetChatWithChatId:chatId completion:^(TDChat *chat, TDError *error) {
		TDChatType *type = chat.type;
		if (type.kind == TDChatTypeKindChatTypeBasicGroup) {
			[self tdGetBasicGroupFullInfoWithBasicGroupId:((TDChatTypeBasicGroup *)type).basicGroupId completion:^(TDBasicGroupFullInfo *full, TDError *fullError) {
				if (completion)
					completion(full.members.count);
			}];
		} else if (type.kind == TDChatTypeKindChatTypeSupergroup) {
			[self tdGetSupergroupFullInfoWithSupergroupId:((TDChatTypeSupergroup *)type).supergroupId completion:^(TDSupergroupFullInfo *full, TDError *fullError) {
				if (completion)
					completion(full.memberCount);
			}];
		} else if (completion) {
			completion(0);
		}
	}];
}

- (void)ensureUserName:(int64_t)userId completion:(void (^)(void))completion {
	if (userId == 0 || self.usersById[@(userId)]) {
		if (completion)
			completion();
		return;
	}
	__weak typeof(self) weakSelf = self;
	[self tdGetUserWithUserId:userId completion:^(TDUser *u, TDError *error) {
		TGClient *strongSelf = weakSelf;
		if (strongSelf && u) {
			[strongSelf capUserRegistriesIfNeeded];
			NSString *name = TGUserDisplayName(u.rawJSON);
			if (name.length)
				strongSelf.usersById[@(userId)] = name;
			strongSelf.userRecordsById[@(userId)] = u;
			[strongSelf cacheProfilePhoto:u];
		}
		if (completion)
			completion();
	}];
}

static const NSInteger TGUserNameLookupFailureLimit = 3;
static const NSUInteger TGUserNameLookupFailuresCapacity = 2000;

- (void)ensureUserNameForChatList:(int64_t)userId {
	NSNumber *key = @(userId);
	if (!userId || self.userNameLookupStates[key])
		return;
	if ([self.userNameLookupFailures[key] integerValue] > TGUserNameLookupFailureLimit) {
		self.userNameLookupStates[key] = @(TGUserNameLookupUnresolved);
		return;
	}
	self.userNameLookupStates[key] = @(TGUserNameLookupPending);
	__weak typeof(self) weakSelf = self;
	[self ensureUserName:userId completion:^{
		TGClient *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		TGUserNameLookupState previous = [strongSelf.userNameLookupStates[key] integerValue];
		if ([strongSelf nameForUserId:userId].length) {
			strongSelf.userNameLookupStates[key] = @(TGUserNameLookupResolved);
			if (previous != TGUserNameLookupResolved)
				[strongSelf rebuildChats];
			return;
		}
		if (strongSelf.userNameLookupFailures.count >= TGUserNameLookupFailuresCapacity)
			[strongSelf.userNameLookupFailures removeAllObjects];
		NSInteger failures = [strongSelf.userNameLookupFailures[key] integerValue] + 1;
		strongSelf.userNameLookupFailures[key] = @(failures);
		strongSelf.userNameLookupStates[key] = @(TGUserNameLookupUnresolved);
		if (failures <= TGUserNameLookupFailureLimit)
			[strongSelf scheduleUserNameRetry:userId afterFailures:failures];
	}];
}

- (void)scheduleUserNameRetry:(int64_t)userId afterFailures:(NSInteger)failures {
	NSNumber *key = @(userId);
	__weak typeof(self) weakSelf = self;
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(self.userNameRetryDelay * NSEC_PER_SEC)),
		dispatch_get_main_queue(), ^{
			TGClient *strongSelf = weakSelf;
			if (!strongSelf || [strongSelf.userNameLookupFailures[key] integerValue] != failures ||
				[strongSelf.userNameLookupStates[key] integerValue] != TGUserNameLookupUnresolved)
				return;
			[strongSelf.userNameLookupStates removeObjectForKey:key];
			[strongSelf ensureUserNameForChatList:userId];
		});
}

- (long long)lastReadOutgoingMessageInChat:(int64_t)chatId {
	return self.chatsById[@(chatId)].lastReadOutboxMessageId;
}

- (long long)lastReadIncomingMessageInChat:(int64_t)chatId {
	return self.chatsById[@(chatId)].lastReadInboxMessageId;
}

- (long long)lastMessageIdInChat:(int64_t)chatId {
	return self.chatsById[@(chatId)].lastMessage.identifier;
}

- (NSInteger)unreadCountInChat:(int64_t)chatId {
	return self.chatsById[@(chatId)].unreadCount;
}

- (int32_t)activeVideoChatGroupCallIdForChat:(int64_t)chatId {
	return self.chatsById[@(chatId)].videoChat.groupCallId;
}

- (BOOL)videoChatHasParticipantsForChat:(int64_t)chatId {
	return self.chatsById[@(chatId)].videoChat.hasParticipants;
}

- (void)refreshOutgoingReadStateForChat:(int64_t)chatId
							 completion:(void (^)(long long lastReadId))completion {
	TDChat *known = self.chatsById[@(chatId)];
	if (known) {
		if (completion)
			completion(known.lastReadOutboxMessageId);
		return;
	}

	__weak typeof(self) weakSelf = self;
	[self tdGetChatWithChatId:chatId completion:^(TDChat *chat, TDError *error) {
		TGClient *strongSelf = weakSelf;
		long long lastRead = chat.lastReadOutboxMessageId;
		TDChat *row = strongSelf.chatsById[@(chatId)];
		if (row && lastRead != 0 && row.lastReadOutboxMessageId != lastRead) {
			strongSelf.chatsById[@(chatId)] = [row withLastReadOutboxMessageId:lastRead];
			[strongSelf rebuildChats];
			[TGChatReadOutboxDidChange postObject:@(chatId) chatId:chatId];
		}
		if (completion)
			completion(lastRead);
	}];
}

@end
