#import "TGUpdateRoute.h"
#import "TDLib.h"
#import "TGDecodeFault.h"

int64_t TGChatIdOfChatUpdate(TDUpdate *update) {
	switch (update.kind) {
		case TDUpdateKindUpdateChatActionBar:
			return ((TDUpdateChatActionBar *)update).chatId;
		case TDUpdateKindUpdateChatBackground:
			return ((TDUpdateChatBackground *)update).chatId;
		case TDUpdateKindUpdateChatBlockList:
			return ((TDUpdateChatBlockList *)update).chatId;
		case TDUpdateKindUpdateChatDraftMessage:
			return ((TDUpdateChatDraftMessage *)update).chatId;
		case TDUpdateKindUpdateChatEmojiStatus:
			return ((TDUpdateChatEmojiStatus *)update).chatId;
		case TDUpdateKindUpdateChatHasProtectedContent:
			return ((TDUpdateChatHasProtectedContent *)update).chatId;
		case TDUpdateKindUpdateChatHasScheduledMessages:
			return ((TDUpdateChatHasScheduledMessages *)update).chatId;
		case TDUpdateKindUpdateChatIsMarkedAsUnread:
			return ((TDUpdateChatIsMarkedAsUnread *)update).chatId;
		case TDUpdateKindUpdateChatIsTranslatable:
			return ((TDUpdateChatIsTranslatable *)update).chatId;
		case TDUpdateKindUpdateChatLastMessage:
			return ((TDUpdateChatLastMessage *)update).chatId;
		case TDUpdateKindUpdateChatMessageAutoDeleteTime:
			return ((TDUpdateChatMessageAutoDeleteTime *)update).chatId;
		case TDUpdateKindUpdateChatMessageSender:
			return ((TDUpdateChatMessageSender *)update).chatId;
		case TDUpdateKindUpdateChatNotificationSettings:
			return ((TDUpdateChatNotificationSettings *)update).chatId;
		case TDUpdateKindUpdateChatPendingJoinRequests:
			return ((TDUpdateChatPendingJoinRequests *)update).chatId;
		case TDUpdateKindUpdateChatPermissions:
			return ((TDUpdateChatPermissions *)update).chatId;
		case TDUpdateKindUpdateChatPhoto:
			return ((TDUpdateChatPhoto *)update).chatId;
		case TDUpdateKindUpdateChatPosition:
			return ((TDUpdateChatPosition *)update).chatId;
		case TDUpdateKindUpdateChatReadInbox:
			return ((TDUpdateChatReadInbox *)update).chatId;
		case TDUpdateKindUpdateChatReadOutbox:
			return ((TDUpdateChatReadOutbox *)update).chatId;
		case TDUpdateKindUpdateChatTheme:
			return ((TDUpdateChatTheme *)update).chatId;
		case TDUpdateKindUpdateChatTitle:
			return ((TDUpdateChatTitle *)update).chatId;
		case TDUpdateKindUpdateChatUnreadMentionCount:
			return ((TDUpdateChatUnreadMentionCount *)update).chatId;
		case TDUpdateKindUpdateChatUnreadReactionCount:
			return ((TDUpdateChatUnreadReactionCount *)update).chatId;
		case TDUpdateKindUpdateChatVideoChat:
			return ((TDUpdateChatVideoChat *)update).chatId;
		case TDUpdateKindUpdateMessageIsPinned:
			return ((TDUpdateMessageIsPinned *)update).chatId;
		case TDUpdateKindUpdateMessageMentionRead:
			return ((TDUpdateMessageMentionRead *)update).chatId;
		case TDUpdateKindUpdateMessageUnreadReactions:
			return ((TDUpdateMessageUnreadReactions *)update).chatId;
		default:
			[TGDecodeFault reportTypeName:@"TDUpdate" source:TGDecodeSourceUpdate reason:@"update carries no chat id"];
			return 0;
	}
}

TGUpdateGroup TGUpdateGroupForKind(TDUpdateKind kind) {
	switch (kind) {
		case TDUpdateKindUnknown:
			return TGUpdateGroupNone;
		case TDUpdateKindUpdateAccentColors:
			return TGUpdateGroupAccentColors;
		case TDUpdateKindUpdateActiveNotifications:
			return TGUpdateGroupNotification;
		case TDUpdateKindUpdateAgeVerificationParameters:
			return TGUpdateGroupAgeVerificationParameters;
		case TDUpdateKindUpdateAnimatedEmojiMessageClicked:
			return TGUpdateGroupAnimatedEmojiMessageClicked;
		case TDUpdateKindUpdateAuthorizationState:
			return TGUpdateGroupAuthorizationState;
		case TDUpdateKindUpdateAutosaveSettings:
			return TGUpdateGroupAutosaveSettings;
		case TDUpdateKindUpdateAvailableMessageEffects:
			return TGUpdateGroupAvailableMessageEffects;
		case TDUpdateKindUpdateBasicGroup:
			return TGUpdateGroupBasicGroup;
		case TDUpdateKindUpdateCall:
			return TGUpdateGroupCall;
		case TDUpdateKindUpdateChatAction:
			return TGUpdateGroupChatAction;
		case TDUpdateKindUpdateChatActionBar:
			return TGUpdateGroupChatActionBar;
		case TDUpdateKindUpdateChatActiveStories:
			return TGUpdateGroupStory;
		case TDUpdateKindUpdateChatBackground:
			return TGUpdateGroupChatBackground;
		case TDUpdateKindUpdateChatBlockList:
			return TGUpdateGroupBlockList;
		case TDUpdateKindUpdateChatDraftMessage:
			return TGUpdateGroupChatState;
		case TDUpdateKindUpdateChatEmojiStatus:
			return TGUpdateGroupChatState;
		case TDUpdateKindUpdateChatFolders:
			return TGUpdateGroupChatFolders;
		case TDUpdateKindUpdateChatHasProtectedContent:
			return TGUpdateGroupChatHasProtectedContent;
		case TDUpdateKindUpdateChatHasScheduledMessages:
			return TGUpdateGroupChatHasScheduledMessages;
		case TDUpdateKindUpdateChatIsMarkedAsUnread:
			return TGUpdateGroupChatState;
		case TDUpdateKindUpdateChatIsTranslatable:
			return TGUpdateGroupChatState;
		case TDUpdateKindUpdateChatLastMessage:
			return TGUpdateGroupChatState;
		case TDUpdateKindUpdateChatMember:
			return TGUpdateGroupChatMember;
		case TDUpdateKindUpdateChatMessageAutoDeleteTime:
			return TGUpdateGroupMessageAutoDeleteTime;
		case TDUpdateKindUpdateChatMessageSender:
			return TGUpdateGroupChatMessageSender;
		case TDUpdateKindUpdateChatNotificationSettings:
			return TGUpdateGroupNotifyingChatState;
		case TDUpdateKindUpdateChatOnlineMemberCount:
			return TGUpdateGroupOnlineMemberCount;
		case TDUpdateKindUpdateChatPendingJoinRequests:
			return TGUpdateGroupPendingJoinRequests;
		case TDUpdateKindUpdateChatPermissions:
			return TGUpdateGroupChatPermissions;
		case TDUpdateKindUpdateChatPhoto:
			return TGUpdateGroupChatState;
		case TDUpdateKindUpdateChatPosition:
			return TGUpdateGroupChatState;
		case TDUpdateKindUpdateChatReadInbox:
			return TGUpdateGroupNotifyingChatState;
		case TDUpdateKindUpdateChatReadOutbox:
			return TGUpdateGroupChatState;
		case TDUpdateKindUpdateChatTheme:
			return TGUpdateGroupChatTheme;
		case TDUpdateKindUpdateChatTitle:
			return TGUpdateGroupChatState;
		case TDUpdateKindUpdateChatUnreadMentionCount:
			return TGUpdateGroupUnreadMentions;
		case TDUpdateKindUpdateChatUnreadReactionCount:
			return TGUpdateGroupUnreadReactions;
		case TDUpdateKindUpdateChatVideoChat:
			return TGUpdateGroupChatState;
		case TDUpdateKindUpdateConnectionState:
			return TGUpdateGroupConnectionState;
		case TDUpdateKindUpdateContactCloseBirthdays:
			return TGUpdateGroupContactCloseBirthdays;
		case TDUpdateKindUpdateDefaultBackground:
			return TGUpdateGroupDefaultBackground;
		case TDUpdateKindUpdateDefaultPaidReactionType:
			return TGUpdateGroupDefaultPaidReactionType;
		case TDUpdateKindUpdateDefaultReactionType:
			return TGUpdateGroupDefaultReactionType;
		case TDUpdateKindUpdateDeleteMessages:
			return TGUpdateGroupDeleteMessages;
		case TDUpdateKindUpdateDirectMessagesChatTopic:
			return TGUpdateGroupDirectMessagesChatTopic;
		case TDUpdateKindUpdateEmojiChatThemes:
			return TGUpdateGroupEmojiChatThemes;
		case TDUpdateKindUpdateFavoriteStickers:
			return TGUpdateGroupFavoriteStickers;
		case TDUpdateKindUpdateFile:
			return TGUpdateGroupFile;
		case TDUpdateKindUpdateFileAddedToDownloads:
			return TGUpdateGroupFileDownloads;
		case TDUpdateKindUpdateFileDownloads:
			return TGUpdateGroupFileDownloads;
		case TDUpdateKindUpdateFileRemovedFromDownloads:
			return TGUpdateGroupFileDownloads;
		case TDUpdateKindUpdateForumTopic:
			return TGUpdateGroupForumTopic;
		case TDUpdateKindUpdateForumTopicInfo:
			return TGUpdateGroupForumTopicInfo;
		case TDUpdateKindUpdateFreezeState:
			return TGUpdateGroupFreezeState;
		case TDUpdateKindUpdateGroupCall:
			return TGUpdateGroupGroupCall;
		case TDUpdateKindUpdateGroupCallParticipant:
			return TGUpdateGroupGroupCallParticipant;
		case TDUpdateKindUpdateHavePendingNotifications:
			return TGUpdateGroupNotification;
		case TDUpdateKindUpdateInstalledStickerSets:
			return TGUpdateGroupInstalledStickerSets;
		case TDUpdateKindUpdateMessageContent:
			return TGUpdateGroupMessageContent;
		case TDUpdateKindUpdateMessageContentOpened:
			return TGUpdateGroupMessageContent;
		case TDUpdateKindUpdateMessageEdited:
			return TGUpdateGroupMessageContent;
		case TDUpdateKindUpdateMessageFactCheck:
			return TGUpdateGroupMessageContent;
		case TDUpdateKindUpdateMessageInteractionInfo:
			return TGUpdateGroupMessageInteractionInfo;
		case TDUpdateKindUpdateMessageIsPinned:
			return TGUpdateGroupMessageIsPinned;
		case TDUpdateKindUpdateMessageMentionRead:
			return TGUpdateGroupUnreadMentions;
		case TDUpdateKindUpdateMessageSendFailed:
			return TGUpdateGroupMessageSendResult;
		case TDUpdateKindUpdateMessageSendSucceeded:
			return TGUpdateGroupMessageSendResult;
		case TDUpdateKindUpdateMessageSuggestedPostInfo:
			return TGUpdateGroupMessageContent;
		case TDUpdateKindUpdateMessageUnreadReactions:
			return TGUpdateGroupUnreadReactions;
		case TDUpdateKindUpdateNewCallSignalingData:
			return TGUpdateGroupCallSignalingData;
		case TDUpdateKindUpdateNewChat:
			return TGUpdateGroupNewChat;
		case TDUpdateKindUpdateNewMessage:
			return TGUpdateGroupNewMessage;
		case TDUpdateKindUpdateNotification:
			return TGUpdateGroupNotification;
		case TDUpdateKindUpdateNotificationGroup:
			return TGUpdateGroupNotification;
		case TDUpdateKindUpdateOption:
			return TGUpdateGroupOption;
		case TDUpdateKindUpdatePoll:
			return TGUpdateGroupPoll;
		case TDUpdateKindUpdateProfileAccentColors:
			return TGUpdateGroupProfileAccentColors;
		case TDUpdateKindUpdateQuickReplyShortcut:
			return TGUpdateGroupQuickReplyShortcut;
		case TDUpdateKindUpdateQuickReplyShortcutDeleted:
			return TGUpdateGroupQuickReplyShortcut;
		case TDUpdateKindUpdateQuickReplyShortcutMessages:
			return TGUpdateGroupQuickReplyShortcut;
		case TDUpdateKindUpdateQuickReplyShortcuts:
			return TGUpdateGroupQuickReplyShortcut;
		case TDUpdateKindUpdateReactionNotificationSettings:
			return TGUpdateGroupReactionNotificationSettings;
		case TDUpdateKindUpdateRecentStickers:
			return TGUpdateGroupRecentStickers;
		case TDUpdateKindUpdateSavedAnimations:
			return TGUpdateGroupSavedAnimations;
		case TDUpdateKindUpdateSavedMessagesTags:
			return TGUpdateGroupSavedMessages;
		case TDUpdateKindUpdateSavedMessagesTopic:
			return TGUpdateGroupSavedMessages;
		case TDUpdateKindUpdateSavedMessagesTopicCount:
			return TGUpdateGroupSavedMessages;
		case TDUpdateKindUpdateScopeNotificationSettings:
			return TGUpdateGroupNotifyingScopeSettings;
		case TDUpdateKindUpdateSecretChat:
			return TGUpdateGroupSecretChat;
		case TDUpdateKindUpdateServiceNotification:
			return TGUpdateGroupServiceNotification;
		case TDUpdateKindUpdateSpeechRecognitionTrial:
			return TGUpdateGroupSpeechRecognitionTrial;
		case TDUpdateKindUpdateStory:
			return TGUpdateGroupStory;
		case TDUpdateKindUpdateStoryDeleted:
			return TGUpdateGroupStory;
		case TDUpdateKindUpdateStoryListChatCount:
			return TGUpdateGroupStory;
		case TDUpdateKindUpdateStoryPostFailed:
			return TGUpdateGroupStory;
		case TDUpdateKindUpdateStoryPostSucceeded:
			return TGUpdateGroupStory;
		case TDUpdateKindUpdateStoryStealthMode:
			return TGUpdateGroupStory;
		case TDUpdateKindUpdateSupergroup:
			return TGUpdateGroupSupergroup;
		case TDUpdateKindUpdateSupergroupFullInfo:
			return TGUpdateGroupSupergroupFullInfo;
		case TDUpdateKindUpdateTermsOfService:
			return TGUpdateGroupTermsOfService;
		case TDUpdateKindUpdateTextCompositionStyles:
			return TGUpdateGroupTextCompositionStyles;
		case TDUpdateKindUpdateTrendingStickerSets:
			return TGUpdateGroupTrendingStickerSets;
		case TDUpdateKindUpdateUnconfirmedSession:
			return TGUpdateGroupUnconfirmedSession;
		case TDUpdateKindUpdateUnreadChatCount:
			return TGUpdateGroupUnreadChatCount;
		case TDUpdateKindUpdateUnreadMessageCount:
			return TGUpdateGroupNotifyingUnreadMessageCount;
		case TDUpdateKindUpdateUser:
			return TGUpdateGroupUser;
		case TDUpdateKindUpdateUserFullInfo:
			return TGUpdateGroupUserFullInfo;
		case TDUpdateKindUpdateUserStatus:
			return TGUpdateGroupUserStatus;
		case TDUpdateKindUpdateWebBrowserSettings:
			return TGUpdateGroupWebBrowserSettings;
		case TDUpdateKindUpdateActiveEmojiReactions:
		case TDUpdateKindUpdateActiveGiftAuctions:
		case TDUpdateKindUpdateActiveLiveLocationMessages:
		case TDUpdateKindUpdateAnimationSearchParameters:
		case TDUpdateKindUpdateApplicationRecaptchaVerificationRequired:
		case TDUpdateKindUpdateApplicationVerificationRequired:
		case TDUpdateKindUpdateAttachmentMenuBots:
		case TDUpdateKindUpdateBasicGroupFullInfo:
		case TDUpdateKindUpdateBusinessConnection:
		case TDUpdateKindUpdateBusinessMessageEdited:
		case TDUpdateKindUpdateBusinessMessagesDeleted:
		case TDUpdateKindUpdateChatAccentColors:
		case TDUpdateKindUpdateChatAddedToList:
		case TDUpdateKindUpdateChatAvailableReactions:
		case TDUpdateKindUpdateChatBoost:
		case TDUpdateKindUpdateChatBusinessBotManageBar:
		case TDUpdateKindUpdateChatDefaultDisableNotification:
		case TDUpdateKindUpdateChatHasWelcomeMessages:
		case TDUpdateKindUpdateChatJoinResult:
		case TDUpdateKindUpdateChatRemovedFromList:
		case TDUpdateKindUpdateChatReplyMarkup:
		case TDUpdateKindUpdateChatRevenueAmount:
		case TDUpdateKindUpdateChatUnreadPollVoteCount:
		case TDUpdateKindUpdateChatViewAsTopics:
		case TDUpdateKindUpdateChatWelcomeMessages:
		case TDUpdateKindUpdateCommunity:
		case TDUpdateKindUpdateCommunityFullInfo:
		case TDUpdateKindUpdateDiceEmojis:
		case TDUpdateKindUpdateFileDownload:
		case TDUpdateKindUpdateFileGenerationStart:
		case TDUpdateKindUpdateFileGenerationStop:
		case TDUpdateKindUpdateGiftAuctionState:
		case TDUpdateKindUpdateGramRevenueStatus:
		case TDUpdateKindUpdateGroupCallMessageLevels:
		case TDUpdateKindUpdateGroupCallMessageSendFailed:
		case TDUpdateKindUpdateGroupCallMessagesDeleted:
		case TDUpdateKindUpdateGroupCallParticipants:
		case TDUpdateKindUpdateGroupCallVerificationState:
		case TDUpdateKindUpdateLanguagePackStrings:
		case TDUpdateKindUpdateLiveStoryTopDonors:
		case TDUpdateKindUpdateManagedBot:
		case TDUpdateKindUpdateMessageContainsUnreadPollVotes:
		case TDUpdateKindUpdateMessageEphemeralContent:
		case TDUpdateKindUpdateMessageLiveLocationViewed:
		case TDUpdateKindUpdateMessageReaction:
		case TDUpdateKindUpdateMessageReactions:
		case TDUpdateKindUpdateMessageSendAcknowledged:
		case TDUpdateKindUpdateNewBusinessCallbackQuery:
		case TDUpdateKindUpdateNewBusinessMessage:
		case TDUpdateKindUpdateNewCallbackQuery:
		case TDUpdateKindUpdateNewChatJoinRequest:
		case TDUpdateKindUpdateNewChosenInlineResult:
		case TDUpdateKindUpdateNewCustomEvent:
		case TDUpdateKindUpdateNewCustomQuery:
		case TDUpdateKindUpdateNewGroupCallMessage:
		case TDUpdateKindUpdateNewGroupCallPaidReaction:
		case TDUpdateKindUpdateNewGuestQuery:
		case TDUpdateKindUpdateNewInlineCallbackQuery:
		case TDUpdateKindUpdateNewInlineQuery:
		case TDUpdateKindUpdateNewOauthRequest:
		case TDUpdateKindUpdateNewPreCheckoutQuery:
		case TDUpdateKindUpdateNewShippingQuery:
		case TDUpdateKindUpdateOwnedGramCount:
		case TDUpdateKindUpdateOwnedStarCount:
		case TDUpdateKindUpdatePaidMediaPurchased:
		case TDUpdateKindUpdatePendingMessage:
		case TDUpdateKindUpdatePollAnswer:
		case TDUpdateKindUpdateSavedNotificationSounds:
		case TDUpdateKindUpdateSpeedLimitNotification:
		case TDUpdateKindUpdateStakeDiceState:
		case TDUpdateKindUpdateStarRevenueStatus:
		case TDUpdateKindUpdateStickerSet:
		case TDUpdateKindUpdateStopMessageDraft:
		case TDUpdateKindUpdateSuggestedActions:
		case TDUpdateKindUpdateTopicMessageCount:
		case TDUpdateKindUpdateTrustedMiniAppBots:
		case TDUpdateKindUpdateUserPrivacySettingRules:
		case TDUpdateKindUpdateUserSubscription:
		case TDUpdateKindUpdateVideoPublished:
		case TDUpdateKindUpdateWebAppMessageSent:
			return TGUpdateGroupIgnored;
	}
}
