#import "TGClient+ChatState.h"
#import "TGNotificationException.h"
#import "TGPreferences.h"
#import "TGDisappearingMedia.h"
#import "TGClient+Notifications.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient+Private.h"
#import "TGAccountManager.h"
#import "TGArchiveChatListSettings.h"
#import "TGMessagePreview.h"
#import "TGNotificationPushText.h"
#import "TDLib.h"
#import "TGClient+TypedAnswer.h"
#import "TGChatNotificationDraft.h"
#import "TGReactionNotificationDraft.h"
#import "TGScopeNotificationDraft.h"

NSString *const TGScopeNotificationSettingsDidChangeNotification =
	@"TGScopeNotificationSettingsDidChangeNotification";

const NSInteger kNotificationMuteForever = INT32_MAX;

static NSString *TGNotifActorOrSomeone(NSString *actor) {
	return actor.length ? actor : TGStr_Premium_GiftedTitle_Someone();
}

static TDFormattedText *TGNotifCaption(TDMessageContent *content) {
	switch (content.kind) {
		case TDMessageContentKindMessagePhoto:
			return ((TDMessagePhoto *)content).caption;
		case TDMessageContentKindMessageVideo:
			return ((TDMessageVideo *)content).caption;
		case TDMessageContentKindMessageAnimation:
			return ((TDMessageAnimation *)content).caption;
		case TDMessageContentKindMessageVoiceNote:
			return ((TDMessageVoiceNote *)content).caption;
		case TDMessageContentKindMessageDocument:
			return ((TDMessageDocument *)content).caption;
		case TDMessageContentKindMessageAudio:
			return ((TDMessageAudio *)content).caption;
		case TDMessageContentKindMessageText:
		case TDMessageContentKindMessageRichMessage:
		case TDMessageContentKindMessagePaidMedia:
		case TDMessageContentKindMessageSticker:
		case TDMessageContentKindMessageVideoNote:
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
		case TDMessageContentKindMessageChatChangeTitle:
		case TDMessageContentKindMessageChatChangePhoto:
		case TDMessageContentKindMessageChatDeletePhoto:
		case TDMessageContentKindMessageChatOwnerLeft:
		case TDMessageContentKindMessageChatOwnerChanged:
		case TDMessageContentKindMessageChatHasProtectedContentToggled:
		case TDMessageContentKindMessageChatHasProtectedContentDisableRequested:
		case TDMessageContentKindMessageChatAddMembers:
		case TDMessageContentKindMessageChatJoinByLink:
		case TDMessageContentKindMessageChatJoinByRequest:
		case TDMessageContentKindMessageChatJoinFromCommunity:
		case TDMessageContentKindMessageChatDeleteMember:
		case TDMessageContentKindMessageChatAddedToCommunity:
		case TDMessageContentKindMessageChatRemovedFromCommunity:
		case TDMessageContentKindMessageChatUpgradeTo:
		case TDMessageContentKindMessageChatUpgradeFrom:
		case TDMessageContentKindMessagePinMessage:
		case TDMessageContentKindMessageScreenshotTaken:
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
			return nil;
	}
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

- (void)notificationExceptionsForScope:(NSString *)scope
						  compareSound:(BOOL)compareSound
							completion:(void (^_Nullable)(NSArray<TGNotificationException *> *chats, TDError *_Nullable error))completion {
	__weak typeof(self) weakSelf = self;
	void (^done)(NSArray *chatIds, TDError *error) = ^(NSArray *chatIds, TDError *error) {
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
						   [rows addObject:[TGNotificationException chatExceptionWithChatId:chatId.longLongValue
																					  title:chat.title
																					  muted:draft.muted
																				showPreview:draft.showPreview
																				customSound:!draft.useDefaultSound]];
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
	};
	TDNotificationSettingsScope *typed = nil;
	if (scope.length) {
		typed = TGNotificationSettingsScopeNamed(scope);
		if (!typed) {
			done(@[], TGNotificationScopeFailure(scope, @"is unknown"));
			return;
		}
	}
	[self sendFunction:[[TDGetChatNotificationSettingsExceptions alloc] initWithScope:typed compareSound:compareSound]
		typedCompletion:^(TDChats *chats, TDError *error) {
			if (error) {
				done(@[], error);
				return;
			}
			done(chats.chatIds, nil);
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

NSString *const TGReactionNotificationStorySourceKey = @"TGStoryReactionSource";

- (TGReactionNotificationDraft *)reactionNotificationSettings {
	NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
	TGReactionNotificationDraft *draft = [TGReactionNotificationDraft initialState];
	NSString *messageSource = [TGPreferences reactionMessageSource];
	if (messageSource.length)
		draft.messageSource = [TGReactionNotificationDraft sourceKindForName:messageSource];
	NSString *storySource = [defaults stringForKey:[TGAccountManager defaultsKey:TGReactionNotificationStorySourceKey]];
	if (storySource.length)
		draft.storySource = [TGReactionNotificationDraft sourceKindForName:storySource];
	NSString *pollVoteSource = [TGPreferences reactionPollVoteSource];
	if (pollVoteSource.length)
		draft.pollVoteSource = [TGReactionNotificationDraft sourceKindForName:pollVoteSource];
	draft.soundId = [TGPreferences reactionNotificationSoundId];
	draft.showPreview = [TGPreferences reactionNotificationPreview];
	return draft;
}

- (void)rememberReactionNotificationSettings:(TGReactionNotificationDraft *)draft {
	NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
	[TGPreferences setReactionMessageSource:[TGReactionNotificationDraft nameForSourceKind:draft.messageSource]];
	[defaults setObject:[TGReactionNotificationDraft nameForSourceKind:draft.storySource]
				 forKey:[TGAccountManager defaultsKey:TGReactionNotificationStorySourceKey]];
	[TGPreferences setReactionPollVoteSource:[TGReactionNotificationDraft nameForSourceKind:draft.pollVoteSource]];
	[TGPreferences setReactionNotificationPreview:draft.showPreview];
	[TGPreferences setReactionNotificationSoundId:draft.soundId];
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

- (void)savedNotificationSoundsWithCompletion:(void (^_Nullable)(NSArray *sounds, TDError *_Nullable error))completion {
	[self sendFunction:[[TDGetSavedNotificationSounds alloc] init]
		typedCompletion:^(TDNotificationSounds *result, TDError *error) {
			if (completion)
				completion(result.notificationSounds, error);
		}];
}

- (void)addSavedNotificationSoundAtPath:(NSString *)path
							 completion:(void (^_Nullable)(TDNotificationSound *sound, TDError *_Nullable error))completion {
	[self sendFunction:[[TDAddSavedNotificationSound alloc] initWithSound:[[TDInputFileLocal alloc] initWithPath:path]]
		typedCompletion:^(TDNotificationSound *sound, TDError *error) {
			if (completion)
				completion(sound, error);
		}];
}

- (void)removeSavedNotificationSound:(long long)soundId
						  completion:(nullable void (^)(TDError *error))completion {
	[self sendFunction:[[TDRemoveSavedNotificationSound alloc] initWithNotificationSoundId:soundId]
		typedCompletion:^(TDOk *ok, TDError *error) {
			if (completion)
				completion(error);
		}];
}

#pragma mark - archive settings

- (void)archiveChatListSettingsWithCompletion:(void (^_Nullable)(TDArchiveChatListSettings *settings, TDError *_Nullable error))completion {
	[self sendFunction:[[TDGetArchiveChatListSettings alloc] init]
		typedCompletion:^(TDArchiveChatListSettings *settings, TDError *error) {
			if (completion)
				completion(settings, error);
		}];
}

- (void)setArchiveChatListFlag:(TGArchiveChatListFlag)flag
							on:(BOOL)on
					completion:(nullable void (^)(TDError *error))completion {
	__weak typeof(self) weakSelf = self;
	[self archiveChatListSettingsWithCompletion:^(TDArchiveChatListSettings *current, TDError *error) {
		if (error) {
			if (completion)
				completion(error);
			return;
		}
		[weakSelf sendFunction:[[TDSetArchiveChatListSettings alloc] initWithSettings:TGArchiveChatListSettingsWithFlag(current, flag, on)]
			   typedCompletion:^(TDOk *ok, TDError *setError) {
				   if (completion)
					   completion(setError);
			   }];
	}];
}

#pragma mark - local alerts

- (void)removeNotificationGroup:(NSInteger)groupId
			 upToNotificationId:(NSInteger)maxNotificationId {
	NSInteger max = maxNotificationId;
	if (max > INT32_MAX || max < 0)
		max = INT32_MAX;
	[self sendFunction:[[TDRemoveNotificationGroup alloc] initWithNotificationGroupId:(int32_t)groupId maxNotificationId:(int32_t)max]
			completion:nil];
}

- (NSString *)previewTextForMessageContent:(TDMessageContent *)content actorName:(NSString *)actorName {
	if (!content)
		return @"";
	TDMessageContentKind kind = content.kind;

	if (kind == TDMessageContentKindMessageText)
		return ((TDMessageText *)content).text.text ?: @"";

	NSString *disappearingLabel = TGMediaContentDisappears(content)
		? TGDisappearingMediaLabel(content)
		: nil;
	if (disappearingLabel)
		return disappearingLabel;

	NSString *captionText = TGNotifCaption(content).text ?: @"";
	if (captionText.length)
		return captionText;

	if (kind == TDMessageContentKindMessagePhoto)
		return TGStr_Message_Photo();
	if (kind == TDMessageContentKindMessageVideo)
		return TGStr_Message_Video();
	if (kind == TDMessageContentKindMessageAnimation)
		return TGStr_Message_Animation();
	if (kind == TDMessageContentKindMessageVoiceNote)
		return TGStr_Message_Audio();
	if (kind == TDMessageContentKindMessageVideoNote)
		return TGStr_Message_VideoMessage();
	if (kind == TDMessageContentKindMessageSticker) {
		NSString *emoji = ((TDMessageSticker *)content).sticker.emoji ?: @"";
		return emoji.length
			? TGStr_Message_StickerText(emoji)
			: TGStr_Message_Sticker();
	}
	if (kind == TDMessageContentKindMessageAnimatedEmoji) {
		NSString *emoji = ((TDMessageAnimatedEmoji *)content).emoji;
		return emoji.length ? emoji : TGStr_Message_Emoji();
	}
	if (kind == TDMessageContentKindMessageDocument) {
		NSString *name = ((TDMessageDocument *)content).document.fileName ?: @"";
		return name.length ? name : TGStr_Message_File();
	}
	if (kind == TDMessageContentKindMessageAudio) {
		NSString *title = ((TDMessageAudio *)content).audio.title ?: @"";
		return title.length ? title : TGStr_SharedMedia_CategoryOther();
	}
	if (kind == TDMessageContentKindMessageContact)
		return TGStr_Message_Contact();
	if (kind == TDMessageContentKindMessageVenue || kind == TDMessageContentKindMessageLocation)
		return TGStr_Message_Location();
	if (kind == TDMessageContentKindMessagePoll) {
		NSString *text = ((TDMessagePoll *)content).poll.question.text ?: @"";
		return text.length ? text : TGStr_Watch_Message_Poll();
	}
	if (kind == TDMessageContentKindMessageGame)
		return TGStr_Message_Game();
	if (kind == TDMessageContentKindMessageInvoice)
		return TGStr_Watch_Message_Invoice();
	if (kind == TDMessageContentKindMessageCall)
		return TGStr_Conversation_Call();
	if (kind == TDMessageContentKindMessageScreenshotTaken)
		return TGStr_Notification_SecretChatMessageScreenshot(TGNotifActorOrSomeone(actorName));
	if (kind == TDMessageContentKindMessageChatAddMembers)
		return TGStr_Notification_Invited(TGNotifActorOrSomeone(actorName), TGStr_Notification_UnknownUserListLowercase());
	if (kind == TDMessageContentKindMessageChatDeleteMember)
		return TGStr_Notification_LeftChat(TGNotifActorOrSomeone(actorName));
	if (kind == TDMessageContentKindMessageChatJoinByLink)
		return TGStr_Notification_JoinedGroupByLink(TGNotifActorOrSomeone(actorName));
	if (kind == TDMessageContentKindMessageChatJoinByRequest)
		return TGStr_Notification_JoinedGroupByRequest(TGNotifActorOrSomeone(actorName));
	if (kind == TDMessageContentKindMessageChatChangeTitle) {
		NSString *title = ((TDMessageChatChangeTitle *)content).title;
		return TGStr_Notification_ChangedGroupName(TGNotifActorOrSomeone(actorName), title);
	}
	if (kind == TDMessageContentKindMessageChatChangePhoto)
		return TGStr_Notification_ChangedGroupPhoto(TGNotifActorOrSomeone(actorName));
	if (kind == TDMessageContentKindMessagePinMessage)
		return TGStr_Message_PinnedGenericMessage(TGNotifActorOrSomeone(actorName));

	NSString *kindLabel = TGMessageContentKindLabel(content);
	if (kindLabel.length)
		return kindLabel;

	return TGStr_PUSH_LOCKED_MESSAGE(@"");
}

- (NSString *)titleForChatId:(int64_t)chatId {
	if (!chatId)
		return nil;
	NSString *title = [self chatForId:chatId].title;
	if (title.length)
		return title;
	return [self nameForUserId:chatId];
}

- (int32_t)forumTopicIdForNotification:(TDNotification *)notification {
	return TGNotificationForumTopicId(notification);
}

@end
