#import "TGClient+ChatState.h"
#import "TGDisappearingMedia.h"
#import "TGClient+Notifications.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient+Private.h"
#import "TGFlattenNotifications.h"
#import "TGAccountManager.h"
#import "TGFlattenMessage.h"
#import "TGPushExtraLine.h"
#import "TDMessageContent.h"
#import "TDNotificationSettingsScope.h"
#import "TDNotificationSettingsScopeChannelChats.h"
#import "TDNotificationSettingsScopeGroupChats.h"
#import "TDNotificationSettingsScopePrivateChats.h"
#import "TDNotificationType.h"
#import "TDPushMessageContent.h"
#import "TDUpdateReactionNotificationSettings.h"
#import "TDScopeNotificationSettings.h"
#import "TGClient+TypedAnswer.h"
#import "TDChat.h"
#import "TDChatNotificationSettings.h"
#import "TDChats.h"
#import "TDError.h"
#import "TDGetChat.h"
#import "TDGetChatNotificationSettingsExceptions.h"
#import "TDGetScopeNotificationSettings.h"
#import "TDOk.h"
#import "TDResetAllNotificationSettings.h"
#import "TDSetChatNotificationSettings.h"
#import "TDSetReactionNotificationSettings.h"
#import "TDSetScopeNotificationSettings.h"
#import "TGChatNotificationDraft.h"
#import "TGReactionNotificationDraft.h"
#import "TGScopeNotificationDraft.h"

NSString *const TGScopeNotificationSettingsDidChangeNotification =
	@"TGScopeNotificationSettingsDidChangeNotification";

NSString *const TGNotificationUpdateNotification =
	@"TGNotificationUpdateNotification";
NSString *const TGServiceNotificationDidArriveNotification =
	@"TGServiceNotificationDidArriveNotification";

static NSNumber *TGNotifBool(NSDictionary *d, NSString *key) {
	id value = [d isKindOfClass:[NSDictionary class]] ? d[key] : nil;
	return @([value respondsToSelector:@selector(boolValue)] ? [value boolValue] : NO);
}

static NSNumber *TGNotifNumber(NSDictionary *d, NSString *key) {
	id value = [d isKindOfClass:[NSDictionary class]] ? d[key] : nil;
	return [value isKindOfClass:[NSNumber class]] ? value : @(0);
}

static NSNumber *TGNotifInt64(NSDictionary *d, NSString *key) {
	id value = [d isKindOfClass:[NSDictionary class]] ? d[key] : nil;
	if (![value isKindOfClass:[NSNumber class]] && ![value isKindOfClass:[NSString class]])
		return @(0);
	return @([value longLongValue]);
}

static NSString *TGNotifString(NSDictionary *d, NSString *key) {
	id value = [d isKindOfClass:[NSDictionary class]] ? d[key] : nil;
	return [value isKindOfClass:[NSString class]] ? value : @"";
}

static NSString *TGNotifActorOrSomeone(NSString *actor) {
	return actor.length ? actor : TGStr_Premium_GiftedTitle_Someone();
}

static NSString *TGNotifPipeFragment(NSString *localized) {
	NSRange bar = [localized rangeOfString:@"|"];
	return bar.location != NSNotFound ? [localized substringFromIndex:bar.location + 1]
									   : localized;
}

static BOOL TGNotifPushContentIsSelfNarrating(NSDictionary *content) {
	if (![content isKindOfClass:[NSDictionary class]])
		return NO;
	NSString *type = content[@"@type"];
	if ([content[@"is_pinned"] boolValue])
		return YES;
	static NSSet *narrating = nil;
	if (!narrating)
		narrating = [[NSSet alloc] initWithObjects:
				@"pushMessageContentChatAddMembers", @"pushMessageContentChatDeleteMember",
			@"pushMessageContentChatChangeTitle", @"pushMessageContentChatChangePhoto",
			@"pushMessageContentChatJoinByLink", @"pushMessageContentChatJoinByRequest",
			@"pushMessageContentBasicGroupChatCreate", @"pushMessageContentVideoChatStarted",
			@"pushMessageContentVideoChatEnded", @"pushMessageContentScreenshotTaken",
			@"pushMessageContentGameScore", nil];
	return (type.length && [narrating containsObject:type]) ||
		TGPushExtraLineIsSelfNarrating(type);
}

static NSString *TGNotifPinnedDescriptorForPushType(NSString *type) {
	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentPhoto)
		return TGPinnedDescriptorForContentKind(@"messagePhoto");
	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentVideo)
		return TGPinnedDescriptorForContentKind(@"messageVideo");
	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentAnimation)
		return TGPinnedDescriptorForContentKind(@"messageAnimation");
	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentVoiceNote)
		return TGPinnedDescriptorForContentKind(@"messageVoiceNote");
	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentVideoNote)
		return TGPinnedDescriptorForContentKind(@"messageVideoNote");
	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentAudio)
		return TGPinnedDescriptorForContentKind(@"messageAudio");
	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentDocument)
		return TGPinnedDescriptorForContentKind(@"messageDocument");
	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentSticker)
		return TGPinnedDescriptorForContentKind(@"messageSticker");
	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentContact)
		return TGPinnedDescriptorForContentKind(@"messageContact");
	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentLocation)
		return TGPinnedDescriptorForContentKind(@"messageLocation");
	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentPoll)
		return TGPinnedDescriptorForContentKind(@"messagePoll");
	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentGame)
		return TGPinnedDescriptorForContentKind(@"messageGame");
	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentChecklist)
		return TGPinnedDescriptorForContentKind(@"messageChecklist");
	return nil;
}

static NSString *TGNotifPinnedNoticeForPushContent(NSDictionary *content, NSString *actorName) {
	NSString *type = content[@"@type"];
	NSString *actor = TGNotifActorOrSomeone(actorName);
	NSString *descriptor = TGNotifPinnedDescriptorForPushType(type);
	if (!descriptor.length && TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentText) {
		NSString *text = TGNotifString(content, @"text");
		descriptor = text.length
			? [NSString stringWithFormat:@"\"%@\"", text]
			: TGStr_Chat_PinnedDescriptor_Message();
	}
	return descriptor.length
		? TGComposePinnedNotice(actor, descriptor)
		: TGStr_Message_PinnedGenericMessage(actor);
}

static BOOL TGNotifMessageContentIsSelfNarrating(NSString *type) {
	static NSSet *narrating = nil;
	if (!narrating)
		narrating = [[NSSet alloc] initWithObjects:
				@"messageScreenshotTaken", @"messageChatAddMembers", @"messageChatDeleteMember",
			@"messageChatJoinByLink", @"messageChatJoinByRequest", @"messageChatChangeTitle",
			@"messageChatChangePhoto", @"messagePinMessage", nil];
	return type.length && [narrating containsObject:type];
}

static const int32_t TGNotificationSettingsErrorCode = 500;

static TDError *TGChatNotificationSettingsMissingError(int64_t chatId) {
	NSString *message = [NSString stringWithFormat:@"chat %lld has no notification settings", chatId];
	return [[TDError alloc] initWithCode:TGNotificationSettingsErrorCode message:message];
}

static TDError *TGNotificationScopeFailure(NSString *scope, NSString *reason) {
	NSString *message = [NSString stringWithFormat:@"notification scope %@ %@", scope, reason];
	return [[TDError alloc] initWithCode:TGNotificationSettingsErrorCode message:message];
}

static TDNotificationSettingsScope *TGNotificationSettingsScopeNamed(NSString *scope) {
	if ([scope isEqualToString:@"private"])
		return [[TDNotificationSettingsScopePrivateChats alloc] init];
	if ([scope isEqualToString:@"groups"])
		return [[TDNotificationSettingsScopeGroupChats alloc] init];
	if ([scope isEqualToString:@"channels"])
		return [[TDNotificationSettingsScopeChannelChats alloc] init];
	return nil;
}

@implementation TGClient (Notifications)

#pragma mark - scope settings

- (void)notificationSettingsForScope:(NSString *)scope
						  completion:(void (^)(TDScopeNotificationSettings *, TDError *))completion {
	TDNotificationSettingsScope *typed = TGNotificationSettingsScopeNamed(scope);
	if (!typed) {
		if (completion)
			completion(nil, TGNotificationScopeFailure(scope, @"is unknown"));
		return;
	}
	[self sendFunction:[[TDGetScopeNotificationSettings alloc] initWithScope:typed]
		typedCompletion:^(TDScopeNotificationSettings *settings, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			if (!settings) {
				completion(nil, TGNotificationScopeFailure(scope, @"has no notification settings"));
				return;
			}
			completion(settings, nil);
		}];
}

- (void)writeScope:(NSString *)scope
		  settings:(TDScopeNotificationSettings *)settings
		completion:(nullable void (^)(TDError *error))completion {
	[self sendFunction:[[TDSetScopeNotificationSettings alloc] initWithScope:TGNotificationSettingsScopeNamed(scope)
												notificationSettings:settings]
		typedCompletion:^(TDOk *ok, TDError *error) {
			if (completion)
				completion(error);
		}];
}

- (void)updateScope:(NSString *)scope
			   edit:(void (^)(TGScopeNotificationDraft *draft))edit
		 completion:(nullable void (^)(TDError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self notificationSettingsForScope:scope completion:^(TDScopeNotificationSettings *settings, TDError *error) {
		TGScopeNotificationDraft *draft = [TGScopeNotificationDraft draftFromSettings:settings];
		if (!draft) {
			if (completion)
				completion(error);
			return;
		}
		edit(draft);
		[weakSelf writeScope:scope settings:draft.settings completion:completion];
	}];
}

#pragma mark - per-chat settings

- (void)notificationSettingsForChat:(int64_t)chatId
						 completion:(void (^)(TGChatNotificationDraft *, TDError *))completion {
	[self sendFunction:[[TDGetChat alloc] initWithChatId:chatId]
		typedCompletion:^(TDChat *chat, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			TGChatNotificationDraft *draft = [TGChatNotificationDraft draftFromSettings:chat.notificationSettings];
			if (!draft) {
				completion(nil, TGChatNotificationSettingsMissingError(chatId));
				return;
			}
			completion(draft, nil);
		}];
}

- (void)writeChat:(int64_t)chatId
		 settings:(TDChatNotificationSettings *)settings
	   completion:(nullable void (^)(TDError *error))completion {
	[self sendFunction:[[TDSetChatNotificationSettings alloc] initWithChatId:chatId notificationSettings:settings]
		typedCompletion:^(TDOk *ok, TDError *error) {
			if (completion)
				completion(error);
		}];
}

- (void)setChat:(int64_t)chatId
	muteForSeconds:(NSInteger)seconds
		completion:(nullable void (^)(TDError *error))completion {
	[self updateChat:chatId
				edit:^(TGChatNotificationDraft *draft) {
					draft.muteFor = (int32_t)seconds;
					draft.useDefaultMuteFor = NO;
				}
		  completion:completion];
}

- (void)updateChat:(int64_t)chatId
			  edit:(void (^)(TGChatNotificationDraft *))edit
		completion:(nullable void (^)(TDError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self notificationSettingsForChat:chatId completion:^(TGChatNotificationDraft *draft, TDError *error) {
		if (!draft) {
			if (completion)
				completion(error);
			return;
		}
		edit(draft);
		[weakSelf writeChat:chatId settings:draft.settings completion:completion];
	}];
}

- (void)resetNotificationSettingsForChat:(int64_t)chatId {
	[self resetNotificationSettingsForChat:chatId completion:nil];
}

- (void)resetNotificationSettingsForChat:(int64_t)chatId
							   completion:(nullable void (^)(TDError *error))completion {
	[self writeChat:chatId settings:[TGChatNotificationDraft resetSettings] completion:completion];
}

#pragma mark - exceptions

- (void)exceptionChatIdsForScope:(NSString *)scope
					compareSound:(BOOL)compareSound
					  completion:(void (^)(NSArray *chatIds, TDError *error))completion {
	TDNotificationSettingsScope *typed = nil;
	if (scope.length) {
		typed = TGNotificationSettingsScopeNamed(scope);
		if (!typed) {
			if (completion)
				completion(@[], TGNotificationScopeFailure(scope, @"is unknown"));
			return;
		}
	}
	[self sendFunction:[[TDGetChatNotificationSettingsExceptions alloc] initWithScope:typed compareSound:compareSound]
		typedCompletion:^(TDChats *chats, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(@[], error);
				return;
			}
			completion(chats.chatIds, nil);
		}];
}

- (void)notificationExceptionsForScope:(NSString *)scope
						  compareSound:(BOOL)compareSound
							completion:(void (^ _Nullable)(NSArray *chats, TDError * _Nullable error))completion {
	__weak typeof(self) weakSelf = self;
	[self exceptionChatIdsForScope:scope compareSound:compareSound completion:^(NSArray *chatIds, TDError *error) {
		if (error) {
			if (completion)
				completion(@[], error);
			return;
		}
		NSMutableArray *rows = [NSMutableArray array];
		__block NSUInteger pending = chatIds.count;
		__block TDError *firstError = nil;
		if (!pending) {
			if (completion)
				completion(rows, nil);
			return;
		}
		for (NSNumber *chatId in chatIds) {
			[weakSelf sendFunction:[[TDGetChat alloc] initWithChatId:chatId.longLongValue]
				typedCompletion:^(TDChat *chat, TDError *chatError) {
					if (!firstError && chatError)
						firstError = chatError;
					TGChatNotificationDraft *draft = [TGChatNotificationDraft draftFromSettings:chat.notificationSettings];
					if (!firstError && !draft)
						firstError = TGChatNotificationSettingsMissingError(chatId.longLongValue);
					if (!firstError)
						[rows addObject:@{
							@"id" : chatId,
							@"title" : chat.title,
							@"muted" : @(draft.muted),
							@"muteFor" : @(draft.muteFor),
							@"showPreview" : @(draft.showPreview),
							@"customSound" : @(!draft.useDefaultSound),
						}];
					if (--pending)
						return;
					if (!completion)
						return;
					if (firstError) {
						completion(@[], firstError);
						return;
					}
					completion(rows, nil);
				}];
		}
	}];
}

- (void)clearNotificationExceptionsForScope:(NSString *)scope
								 completion:(nullable void (^)(TDError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self exceptionChatIdsForScope:scope compareSound:YES completion:^(NSArray *chatIds, TDError *error) {
		if (error) {
			if (completion)
				completion(error);
			return;
		}
		__block NSUInteger pending = chatIds.count;
		__block TDError *firstError = nil;
		if (!pending) {
			if (completion)
				completion(nil);
			return;
		}
		for (NSNumber *chatId in chatIds) {
			[weakSelf resetNotificationSettingsForChat:chatId.longLongValue completion:^(TDError *resetError) {
				if (!firstError && resetError)
					firstError = resetError;
				if (--pending)
					return;
				if (completion)
					completion(firstError);
			}];
		}
	}];
}

- (void)resetAllNotificationSettingsWithCompletion:(nullable void (^)(TDError *error))completion {
	[self sendFunction:[[TDResetAllNotificationSettings alloc] init]
		typedCompletion:^(TDOk *ok, TDError *error) {
			if (completion)
				completion(error);
		}];
}

#pragma mark - reactions

NSString *const TGReactionNotificationMessageSourceKey = @"TGReactionNotificationSource";
NSString *const TGReactionNotificationStorySourceKey = @"TGStoryReactionSource";
NSString *const TGReactionNotificationPollVoteSourceKey = @"TGPollVoteNotificationSource";
NSString *const TGReactionNotificationPreviewKey = @"TGReactionNotificationPreview";
NSString *const TGReactionNotificationSoundIdKey = @"TGReactionNotificationSoundId";

- (TGReactionNotificationDraft *)reactionNotificationSettings {
	NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
	TGReactionNotificationDraft *draft = [TGReactionNotificationDraft initialState];
	NSString *messageSource = [defaults stringForKey:[TGAccountManager defaultsKey:TGReactionNotificationMessageSourceKey]];
	if (messageSource.length)
		draft.messageSource = [TGReactionNotificationDraft sourceKindForName:messageSource];
	NSString *storySource = [defaults stringForKey:[TGAccountManager defaultsKey:TGReactionNotificationStorySourceKey]];
	if (storySource.length)
		draft.storySource = [TGReactionNotificationDraft sourceKindForName:storySource];
	NSString *pollVoteSource = [defaults stringForKey:[TGAccountManager defaultsKey:TGReactionNotificationPollVoteSourceKey]];
	if (pollVoteSource.length)
		draft.pollVoteSource = [TGReactionNotificationDraft sourceKindForName:pollVoteSource];
	NSNumber *soundId = [defaults objectForKey:[TGAccountManager defaultsKey:TGReactionNotificationSoundIdKey]];
	if (soundId)
		draft.soundId = soundId.longLongValue;
	NSNumber *preview = [defaults objectForKey:[TGAccountManager defaultsKey:TGReactionNotificationPreviewKey]];
	if (preview)
		draft.showPreview = preview.boolValue;
	return draft;
}

- (void)rememberReactionNotificationSettings:(TGReactionNotificationDraft *)draft {
	NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
	[defaults setObject:[TGReactionNotificationDraft nameForSourceKind:draft.messageSource]
				 forKey:[TGAccountManager defaultsKey:TGReactionNotificationMessageSourceKey]];
	[defaults setObject:[TGReactionNotificationDraft nameForSourceKind:draft.storySource]
				 forKey:[TGAccountManager defaultsKey:TGReactionNotificationStorySourceKey]];
	[defaults setObject:[TGReactionNotificationDraft nameForSourceKind:draft.pollVoteSource]
				 forKey:[TGAccountManager defaultsKey:TGReactionNotificationPollVoteSourceKey]];
	[defaults setObject:@(draft.showPreview)
				 forKey:[TGAccountManager defaultsKey:TGReactionNotificationPreviewKey]];
	[defaults setObject:@(draft.soundId)
				 forKey:[TGAccountManager defaultsKey:TGReactionNotificationSoundIdKey]];
	[defaults synchronize];
}

- (void)updateReactionNotificationSettings:(void (^)(TGReactionNotificationDraft *draft))edit
								completion:(nullable void (^)(TDError *error))completion {
	TGReactionNotificationDraft *draft = [self reactionNotificationSettings];
	edit(draft);
	__weak typeof(self) weakSelf = self;
	[self sendFunction:[[TDSetReactionNotificationSettings alloc] initWithNotificationSettings:[draft settings]]
		typedCompletion:^(TDOk *ok, TDError *error) {
			if (!error)
				[weakSelf rememberReactionNotificationSettings:draft];
			if (completion)
				completion(error);
		}];
}

- (void)applyReactionNotificationSettingsUpdate:(TDUpdateReactionNotificationSettings *)update {
	TGReactionNotificationDraft *draft = [TGReactionNotificationDraft draftFromSettings:update.notificationSettings];
	if (!draft)
		return;
	[self rememberReactionNotificationSettings:draft];
}

#pragma mark - sounds

static NSDictionary *TGNotifSoundFrom(NSDictionary *sound) {
	NSDictionary *file = sound[@"sound"];
	NSNumber *fileId = [file isKindOfClass:[NSDictionary class]] ? file[@"id"] : nil;
	return @{
		@"id" : TGNotifInt64(sound, @"id"),
		@"title" : TGNotifString(sound, @"title"),
		@"duration" : TGNotifNumber(sound, @"duration"),
		@"date" : TGNotifNumber(sound, @"date"),
		@"fileId" : [fileId isKindOfClass:[NSNumber class]] ? fileId : @(0),
	};
}

- (void)savedNotificationSoundsWithCompletion:(void (^)(NSArray *))completion {
	[self request:@{@"@type" : @"getSavedNotificationSounds"}
		completion:^(NSDictionary *result) {
			if (!completion)
				return;
			NSMutableArray *out = [NSMutableArray array];
			NSArray *sounds = result[@"notification_sounds"];
			if ([sounds isKindOfClass:[NSArray class]]) {
				for (NSDictionary *sound in sounds)
					if ([sound isKindOfClass:[NSDictionary class]])
						[out addObject:TGNotifSoundFrom(sound)];
			}
			completion(out);
		}];
}

- (void)addSavedNotificationSoundAtPath:(NSString *)path
							 completion:(void (^)(NSDictionary *))completion {
	[self request:@{
		@"@type" : @"addSavedNotificationSound",
		@"sound" : @{@"@type" : @"inputFileLocal", @"path" : path ?: @""},
	} completion:^(NSDictionary *result) {
		if (!completion)
			return;
		completion(TGResultIsError(result) ? nil : TGNotifSoundFrom(result));
	}];
}

- (void)removeSavedNotificationSound:(long long)soundId {
	[self send:@{
		@"@type" : @"removeSavedNotificationSound",
		@"notification_sound_id" : @(soundId),
	}];
}

#pragma mark - archive settings

- (void)archiveChatListSettingsWithCompletion:(void (^)(NSDictionary *))completion {
	[self request:@{@"@type" : @"getArchiveChatListSettings"}
		completion:^(NSDictionary *result) {
			if (!completion)
				return;
			if (TGResultIsError(result)) {
				completion(nil);
				return;
			}
			completion(@{
				@"archiveAndMuteNewChatsFromUnknownUsers" :
					TGNotifBool(result, @"archive_and_mute_new_chats_from_unknown_users"),
				@"keepUnmutedChatsArchived" :
					TGNotifBool(result, @"keep_unmuted_chats_archived"),
				@"keepChatsFromFoldersArchived" :
					TGNotifBool(result, @"keep_chats_from_folders_archived"),
			});
		}];
}

- (void)updateArchiveChatListSettings:(NSDictionary *)changes
						   completion:(void (^)(BOOL))completion {
	__weak typeof(self) weakSelf = self;
	[self archiveChatListSettingsWithCompletion:^(NSDictionary *current) {
		if (!current) {
			if (completion)
				completion(NO);
			return;
		}
		NSMutableDictionary *merged = [NSMutableDictionary dictionaryWithDictionary:current];
		for (NSString *key in [merged allKeys])
			merged[key] = TGNotifPick(changes, current, key);

		[weakSelf request:@{
			@"@type" : @"setArchiveChatListSettings",
			@"settings" : @{
				@"@type" : @"archiveChatListSettings",
				@"archive_and_mute_new_chats_from_unknown_users" :
					merged[@"archiveAndMuteNewChatsFromUnknownUsers"],
				@"keep_unmuted_chats_archived" :
					merged[@"keepUnmutedChatsArchived"],
				@"keep_chats_from_folders_archived" :
					merged[@"keepChatsFromFoldersArchived"],
			},
		} completion:^(NSDictionary *result) {
			if (completion)
				completion(!TGResultIsError(result));
		}];
	}];
}

#pragma mark - local alerts

- (void)removeNotificationGroup:(NSInteger)groupId
			 upToNotificationId:(NSInteger)maxNotificationId {
	NSInteger max = maxNotificationId;
	if (max > INT32_MAX || max < 0)
		max = INT32_MAX;
	[self send:@{
		@"@type" : @"removeNotificationGroup",
		@"notification_group_id" : @(groupId),
		@"max_notification_id" : @(max),
	}];
}

- (NSString *)previewTextForPushContent:(NSDictionary *)content actorName:(NSString *)actorName {
	if (![content isKindOfClass:[NSDictionary class]])
		return @"";
	NSString *type = content[@"@type"];
	if (![type isKindOfClass:[NSString class]])
		return @"";

	if ([content[@"is_pinned"] boolValue])
		return TGNotifPinnedNoticeForPushContent(content, actorName);

	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentText)
		return TGNotifString(content, @"text");
	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentPhoto) {
		NSString *caption = TGNotifString(content, @"caption");
		if ([content[@"is_secret"] boolValue])
			return TGStr_SecretImage_Title();
		return caption.length ? caption : TGStr_Message_Photo();
	}
	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentVideo) {
		NSString *caption = TGNotifString(content, @"caption");
		if ([content[@"is_secret"] boolValue])
			return TGStr_SecretVideo_Title();
		return caption.length ? caption : TGStr_Message_Video();
	}
	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentAnimation) {
		NSString *caption = TGNotifString(content, @"caption");
		return caption.length ? caption : TGStr_Message_Animation();
	}
	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentVoiceNote)
		return TGStr_Message_Audio();
	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentVideoNote)
		return TGStr_Message_VideoMessage();
	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentAudio)
		return TGStr_SharedMedia_CategoryOther();
	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentDocument)
		return TGStr_Message_File();
	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentSticker) {
		NSString *emoji = TGNotifString(content, @"emoji");
		return emoji.length
			? TGStr_Message_StickerText(emoji)
			: TGStr_Message_Sticker();
	}
	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentContact) {
		NSString *name = TGNotifString(content, @"name");
		return name.length ? name : TGStr_Message_Contact();
	}
	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentContactRegistered)
		return TGNotifPipeFragment(TGStr_PUSH_CONTACT_JOINED(TGNotifActorOrSomeone(actorName)));
	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentLocation)
		return [content[@"is_live"] boolValue] ? TGStr_Message_LiveLocation()
												: TGStr_Message_Location();
	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentPoll) {
		NSString *question = TGNotifString(content, @"question");
		return question.length ? question : TGStr_Watch_Message_Poll();
	}
	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentGame) {
		NSString *title = TGNotifString(content, @"title");
		return title.length ? title : TGStr_Message_Game();
	}
	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentGameScore) {
		NSInteger score = [TGNotifNumber(content, @"score") integerValue];
		return TGStr_Notification_GameScore(TGNotifActorOrSomeone(actorName), (long) score);
	}
	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentInvoice) {
		NSString *price = TGNotifString(content, @"price");
		return price.length ? price : TGStr_Watch_Message_Invoice();
	}
	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentScreenshotTaken)
		return TGStr_Notification_SecretChatMessageScreenshot(TGNotifActorOrSomeone(actorName));
	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentChatAddMembers) {
		NSString *name = TGNotifString(content, @"member_name");
		if ([content[@"is_returned"] boolValue])
			return TGStr_Notification_JoinedChat(TGNotifActorOrSomeone(actorName));
		return TGStr_Notification_Invited(TGNotifActorOrSomeone(actorName), name.length ? name : TGStr_Notification_UnknownUserListLowercase());
	}
	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentChatDeleteMember) {
		NSString *name = TGNotifString(content, @"member_name");
		if ([content[@"is_left"] boolValue])
			return TGStr_Notification_LeftChat(TGNotifActorOrSomeone(actorName));
		return TGStr_Notification_Kicked(TGNotifActorOrSomeone(actorName), name.length ? name : TGStr_Notification_UnknownUserListLowercase());
	}
	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentChatChangeTitle) {
		NSString *title = TGNotifString(content, @"title");
		return TGStr_Notification_ChangedGroupName(TGNotifActorOrSomeone(actorName), title);
	}
	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentChatChangePhoto)
		return TGStr_Notification_ChangedGroupPhoto(TGNotifActorOrSomeone(actorName));
	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentChatJoinByLink)
		return TGStr_Notification_JoinedGroupByLink(TGNotifActorOrSomeone(actorName));
	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentChatJoinByRequest)
		return TGStr_Notification_JoinedGroupByRequest(TGNotifActorOrSomeone(actorName));
	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentBasicGroupChatCreate)
		return TGStr_Notification_CreatedChat(TGNotifActorOrSomeone(actorName));
	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentVideoChatStarted)
		return TGStr_Notification_VoiceChatStarted(TGNotifActorOrSomeone(actorName));
	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentVideoChatEnded)
		return TGNotifPipeFragment(TGStr_PUSH_CHAT_VOICECHAT_END(TGNotifActorOrSomeone(actorName), @""));
	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentMessageForwards) {
		NSInteger count = [TGNotifNumber(content, @"total_count") integerValue];
		return TGStr_PUSH_MESSAGE_FWDS_TEXT(count);
	}
	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentMediaAlbum) {
		NSInteger count = [TGNotifNumber(content, @"total_count") integerValue];
		if ([content[@"has_photos"] boolValue])
			return TGStr_PUSH_MESSAGE_PHOTOS_TEXT(count);
		if ([content[@"has_videos"] boolValue])
			return TGStr_PUSH_MESSAGE_VIDEOS_TEXT(count);
		return TGStr_PUSH_MESSAGE_FILES_TEXT(count);
	}
	NSString *extra = TGPushExtraLine(content, actorName);
	if (extra.length)
		return extra;

	return TGStr_PUSH_LOCKED_MESSAGE(@"");
}

- (NSString *)previewTextForMessageContent:(NSDictionary *)content actorName:(NSString *)actorName {
	if (![content isKindOfClass:[NSDictionary class]])
		return @"";
	NSString *type = content[@"@type"];
	if (![type isKindOfClass:[NSString class]])
		return @"";

	if (TDMessageContentKindForTypeName(type) == TDMessageContentKindMessageText) {
		NSDictionary *text = content[@"text"];
		return [text isKindOfClass:[NSDictionary class]] ? TGNotifString(text, @"text") : @"";
	}

	NSString *disappearingLabel = TGMediaContentDisappears(content)
		? TGDisappearingMediaLabel(type)
		: nil;
	if (disappearingLabel)
		return disappearingLabel;

	NSDictionary *caption = content[@"caption"];
	NSString *captionText = [caption isKindOfClass:[NSDictionary class]]
		? TGNotifString(caption, @"text")
		: @"";
	if (captionText.length)
		return captionText;

	if (TDMessageContentKindForTypeName(type) == TDMessageContentKindMessagePhoto)
		return TGStr_Message_Photo();
	if (TDMessageContentKindForTypeName(type) == TDMessageContentKindMessageVideo)
		return TGStr_Message_Video();
	if (TDMessageContentKindForTypeName(type) == TDMessageContentKindMessageAnimation)
		return TGStr_Message_Animation();
	if (TDMessageContentKindForTypeName(type) == TDMessageContentKindMessageVoiceNote)
		return TGStr_Message_Audio();
	if (TDMessageContentKindForTypeName(type) == TDMessageContentKindMessageVideoNote)
		return TGStr_Message_VideoMessage();
	if (TDMessageContentKindForTypeName(type) == TDMessageContentKindMessageSticker) {
		NSDictionary *sticker = content[@"sticker"];
		NSString *emoji = [sticker isKindOfClass:[NSDictionary class]]
			? TGNotifString(sticker, @"emoji")
			: @"";
		return emoji.length
			? TGStr_Message_StickerText(emoji)
			: TGStr_Message_Sticker();
	}
	if (TDMessageContentKindForTypeName(type) == TDMessageContentKindMessageAnimatedEmoji) {
		NSString *emoji = TGNotifString(content, @"emoji");
		return emoji.length ? emoji : TGStr_Message_Emoji();
	}
	if (TDMessageContentKindForTypeName(type) == TDMessageContentKindMessageDocument) {
		NSDictionary *document = content[@"document"];
		NSString *name = [document isKindOfClass:[NSDictionary class]]
			? TGNotifString(document, @"file_name")
			: @"";
		return name.length ? name : TGStr_Message_File();
	}
	if (TDMessageContentKindForTypeName(type) == TDMessageContentKindMessageAudio) {
		NSDictionary *audio = content[@"audio"];
		NSString *title = [audio isKindOfClass:[NSDictionary class]]
			? TGNotifString(audio, @"title")
			: @"";
		return title.length ? title : TGStr_SharedMedia_CategoryOther();
	}
	if (TDMessageContentKindForTypeName(type) == TDMessageContentKindMessageContact)
		return TGStr_Message_Contact();
	if (TDMessageContentKindForTypeName(type) == TDMessageContentKindMessageVenue)
		return TGStr_Message_Location();
	if (TDMessageContentKindForTypeName(type) == TDMessageContentKindMessageLocation)
		return [content[@"live_period"] integerValue] > 0
			? TGStr_Message_LiveLocation()
			: TGStr_Message_Location();
	if (TDMessageContentKindForTypeName(type) == TDMessageContentKindMessagePoll) {
		NSDictionary *poll = content[@"poll"];
		NSDictionary *question = [poll isKindOfClass:[NSDictionary class]]
			? poll[@"question"]
			: nil;
		NSString *text = [question isKindOfClass:[NSDictionary class]]
			? TGNotifString(question, @"text")
			: @"";
		return text.length ? text : TGStr_Watch_Message_Poll();
	}
	if (TDMessageContentKindForTypeName(type) == TDMessageContentKindMessageGame)
		return TGStr_Message_Game();
	if (TDMessageContentKindForTypeName(type) == TDMessageContentKindMessageInvoice)
		return TGStr_Watch_Message_Invoice();
	if (TDMessageContentKindForTypeName(type) == TDMessageContentKindMessageCall)
		return TGStr_Conversation_Call();
	if (TDMessageContentKindForTypeName(type) == TDMessageContentKindMessageScreenshotTaken)
		return TGStr_Notification_SecretChatMessageScreenshot(TGNotifActorOrSomeone(actorName));
	if (TDMessageContentKindForTypeName(type) == TDMessageContentKindMessageChatAddMembers)
		return TGStr_Notification_Invited(TGNotifActorOrSomeone(actorName), TGStr_Notification_UnknownUserListLowercase());
	if (TDMessageContentKindForTypeName(type) == TDMessageContentKindMessageChatDeleteMember)
		return TGStr_Notification_LeftChat(TGNotifActorOrSomeone(actorName));
	if (TDMessageContentKindForTypeName(type) == TDMessageContentKindMessageChatJoinByLink)
		return TGStr_Notification_JoinedGroupByLink(TGNotifActorOrSomeone(actorName));
	if (TDMessageContentKindForTypeName(type) == TDMessageContentKindMessageChatJoinByRequest)
		return TGStr_Notification_JoinedGroupByRequest(TGNotifActorOrSomeone(actorName));
	if (TDMessageContentKindForTypeName(type) == TDMessageContentKindMessageChatChangeTitle) {
		NSString *title = TGNotifString(content, @"title");
		return TGStr_Notification_ChangedGroupName(TGNotifActorOrSomeone(actorName), title);
	}
	if (TDMessageContentKindForTypeName(type) == TDMessageContentKindMessageChatChangePhoto)
		return TGStr_Notification_ChangedGroupPhoto(TGNotifActorOrSomeone(actorName));
	if (TDMessageContentKindForTypeName(type) == TDMessageContentKindMessagePinMessage)
		return TGStr_Message_PinnedGenericMessage(TGNotifActorOrSomeone(actorName));

	NSString *kindLabel = TGMessageContentKindLabel(content);
	if (kindLabel.length)
		return kindLabel;

	return TGStr_PUSH_LOCKED_MESSAGE(@"");
}

- (NSString *)titleForChatId:(int64_t)chatId {
	if (!chatId)
		return nil;
	id title = self.chatsById[@(chatId)][@"title"];
	if ([title isKindOfClass:[NSString class]] && [title length])
		return title;
	return [self nameForUserId:chatId];
}

- (NSDictionary *)alertForNotification:(NSDictionary *)notification
							  chatName:(NSString *)chatName {
	if (![notification isKindOfClass:[NSDictionary class]])
		return nil;
	NSDictionary *type = notification[@"type"];
	if (![type isKindOfClass:[NSDictionary class]])
		return nil;

	NSString *typeName = type[@"@type"];
	NSString *title = chatName.length ? chatName : @"Telegram";
	NSString *body = nil;
	int64_t chatId = 0;

	switch (TDNotificationTypeKindForTypeName(typeName)) {
		case TDNotificationTypeKindNotificationTypeNewPushMessage: {
			NSString *sender = TGNotifString(type, @"sender_name");
			if (sender.length && !chatName.length)
				title = sender;
			NSDictionary *pushContent = type[@"content"];
			body = [self previewTextForPushContent:type[@"content"] actorName:sender];
			if (sender.length && chatName.length && ![sender isEqualToString:chatName] &&
				!TGNotifPushContentIsSelfNarrating(pushContent))
				body = [NSString stringWithFormat:@"%@: %@", sender, body];
			break;
		}
		case TDNotificationTypeKindNotificationTypeNewMessage: {
			NSDictionary *message = type[@"message"];
			if ([message isKindOfClass:[NSDictionary class]]) {
				chatId = [message[@"chat_id"] longLongValue];
				int64_t senderId = 0;
				NSDictionary *sender = message[@"sender_id"];
				if ([sender isKindOfClass:[NSDictionary class]])
					senderId = [sender[@"user_id"] longLongValue];
				NSString *name = senderId ? [self nameForUserId:senderId] : nil;
				if (![type[@"show_preview"] boolValue]) {
					title = @"Telegram";
					body = TGStr_PUSH_LOCKED_MESSAGE(@"");
				} else {
					NSDictionary *messageContent = message[@"content"];
					NSString *contentType =
						[messageContent isKindOfClass:[NSDictionary class]] &&
								[messageContent[@"@type"] isKindOfClass:[NSString class]]
							? messageContent[@"@type"]
							: @"";
					NSString *preview = [self previewTextForMessageContent:message[@"content"]
																   actorName:name];
					body = preview.length
						? preview
						: TGStr_PUSH_LOCKED_MESSAGE(@"");
					if (name.length && chatName.length && ![name isEqualToString:chatName] &&
						!TGNotifMessageContentIsSelfNarrating(contentType))
						body = [NSString stringWithFormat:@"%@: %@", name, body];
					else if (name.length && !chatName.length)
						title = name;
				}
			}
			break;
		}
		case TDNotificationTypeKindNotificationTypeNewSecretChat: {
			body = TGStr_PUSH_ENCRYPTION_REQUEST(@"");
			break;
		}
		case TDNotificationTypeKindNotificationTypeNewCall: {
			body = TGStr_Notification_CallIncoming();
			break;
		}
		default:
			break;
	}

	if (!body.length)
		return nil;
	return @{@"title" : title, @"body" : body, @"chatId" : @(chatId)};
}

@end
