#import "TGPremiumDerivation.h"
#import "TGStringTruncation.h"
#import "TGStrings.h"
#import "TGLocalization.h"
#import "TDLib.h"

static NSUInteger TGPremiumLength(id value) {
	return [value respondsToSelector:@selector(length)] ? [value length] : 0;
}

NSString *TGPremiumTag(NSString *type, NSString *prefix) {
	if (![type isKindOfClass:[NSString class]])
		return @"";
	if (TGPremiumLength(prefix) && TGPremiumLength(type) > TGPremiumLength(prefix) && [type hasPrefix:prefix]) {
		NSString *rest = [type substringFromIndex:TGPremiumLength(prefix)];
		if (!TGPremiumLength(rest))
			return @"";
		return TGStringWithFirstCharacterLowercased(rest);
	}
	return type;
}

NSString *TGPremiumFullType(NSString *tag, NSString *prefix) {
	if (![tag isKindOfClass:[NSString class]] || !TGPremiumLength(tag))
		return nil;
	if ([tag hasPrefix:prefix])
		return tag;
	return [prefix stringByAppendingString:TGStringWithFirstCharacterUppercased(tag)];
}

BOOL TGPremiumFeatureSupported(TDPremiumFeature *feature) {
	switch (feature.kind) {
		case TDPremiumFeatureKindPremiumFeatureCustomEmoji:
		case TDPremiumFeatureKindPremiumFeatureAnimatedProfilePhoto:
		case TDPremiumFeatureKindPremiumFeatureForumTopicIcon:
		case TDPremiumFeatureKindPremiumFeatureAppIcons:
		case TDPremiumFeatureKindPremiumFeatureUniqueStickers:
		case TDPremiumFeatureKindPremiumFeatureUniqueReactions:
		case TDPremiumFeatureKindPremiumFeatureUpgradedStories:
		case TDPremiumFeatureKindPremiumFeatureAccentColor:
		case TDPremiumFeatureKindPremiumFeatureBackgroundForBoth:
		case TDPremiumFeatureKindPremiumFeatureMessageEffects:
		case TDPremiumFeatureKindPremiumFeatureChecklists:
		case TDPremiumFeatureKindPremiumFeatureRealTimeChatTranslation:
		case TDPremiumFeatureKindPremiumFeatureTextComposition:
		case TDPremiumFeatureKindPremiumFeatureRichMessages:
		case TDPremiumFeatureKindPremiumFeatureDisabledAds:
			return NO;
		case TDPremiumFeatureKindPremiumFeatureIncreasedLimits:
		case TDPremiumFeatureKindPremiumFeatureIncreasedUploadFileSize:
		case TDPremiumFeatureKindPremiumFeatureImprovedDownloadSpeed:
		case TDPremiumFeatureKindPremiumFeatureVoiceRecognition:
		case TDPremiumFeatureKindPremiumFeatureAdvancedChatManagement:
		case TDPremiumFeatureKindPremiumFeatureProfileBadge:
		case TDPremiumFeatureKindPremiumFeatureEmojiStatus:
		case TDPremiumFeatureKindPremiumFeatureChatBoost:
		case TDPremiumFeatureKindPremiumFeatureSavedMessagesTags:
		case TDPremiumFeatureKindPremiumFeatureMessagePrivacy:
		case TDPremiumFeatureKindPremiumFeatureLastSeenTimes:
		case TDPremiumFeatureKindPremiumFeatureBusiness:
		case TDPremiumFeatureKindPremiumFeaturePaidMessages:
		case TDPremiumFeatureKindPremiumFeatureProtectPrivateChatContent:
		case TDPremiumFeatureKindUnknown:
			return YES;
	}
}

NSString *TGPremiumFeatureTitle(TDPremiumFeature *feature) {
	switch (feature.kind) {
		case TDPremiumFeatureKindPremiumFeatureIncreasedLimits:
			return TGStr_Premium_Feature_IncreasedLimits_Title();
		case TDPremiumFeatureKindPremiumFeatureIncreasedUploadFileSize:
			return TGStr_Premium_Feature_IncreasedUploadFileSize_Title();
		case TDPremiumFeatureKindPremiumFeatureImprovedDownloadSpeed:
			return TGStr_Premium_Feature_ImprovedDownloadSpeed_Title();
		case TDPremiumFeatureKindPremiumFeatureVoiceRecognition:
			return TGStr_Premium_Feature_VoiceRecognition_Title();
		case TDPremiumFeatureKindPremiumFeatureUniqueReactions:
			return TGStr_Premium_Feature_UniqueReactions_Title();
		case TDPremiumFeatureKindPremiumFeatureUniqueStickers:
			return TGStr_Premium_Feature_UniqueStickers_Title();
		case TDPremiumFeatureKindPremiumFeatureCustomEmoji:
			return TGStr_Premium_Feature_CustomEmoji_Title();
		case TDPremiumFeatureKindPremiumFeatureAdvancedChatManagement:
			return TGStr_Premium_Feature_AdvancedChatManagement_Title();
		case TDPremiumFeatureKindPremiumFeatureProfileBadge:
			return TGStr_Premium_Feature_ProfileBadge_Title();
		case TDPremiumFeatureKindPremiumFeatureEmojiStatus:
			return TGStr_Premium_Feature_EmojiStatus_Title();
		case TDPremiumFeatureKindPremiumFeatureAnimatedProfilePhoto:
			return TGStr_Premium_Feature_AnimatedProfilePhoto_Title();
		case TDPremiumFeatureKindPremiumFeatureForumTopicIcon:
			return TGStr_Premium_Feature_ForumTopicIcon_Title();
		case TDPremiumFeatureKindPremiumFeatureAppIcons:
			return TGStr_Premium_Feature_AppIcons_Title();
		case TDPremiumFeatureKindPremiumFeatureRealTimeChatTranslation:
			return TGStr_Premium_Feature_RealTimeChatTranslation_Title();
		case TDPremiumFeatureKindPremiumFeatureUpgradedStories:
			return TGStr_Premium_Feature_UpgradedStories_Title();
		case TDPremiumFeatureKindPremiumFeatureChatBoost:
			return TGStr_Premium_Feature_ChatBoost_Title();
		case TDPremiumFeatureKindPremiumFeatureAccentColor:
			return TGStr_Premium_Feature_AccentColor_Title();
		case TDPremiumFeatureKindPremiumFeatureBackgroundForBoth:
			return TGStr_Premium_Feature_BackgroundForBoth_Title();
		case TDPremiumFeatureKindPremiumFeatureSavedMessagesTags:
			return TGStr_Premium_Feature_SavedMessagesTags_Title();
		case TDPremiumFeatureKindPremiumFeatureMessagePrivacy:
			return TGStr_Premium_Feature_MessagePrivacy_Title();
		case TDPremiumFeatureKindPremiumFeatureLastSeenTimes:
			return TGStr_Premium_Feature_LastSeenTimes_Title();
		case TDPremiumFeatureKindPremiumFeatureBusiness:
			return TGStr_Premium_Feature_Business_Title();
		case TDPremiumFeatureKindPremiumFeatureMessageEffects:
			return TGStr_Premium_Feature_MessageEffects_Title();
		case TDPremiumFeatureKindPremiumFeatureChecklists:
			return TGStr_Premium_Feature_Checklists_Title();
		case TDPremiumFeatureKindPremiumFeaturePaidMessages:
			return TGStr_Premium_Feature_PaidMessages_Title();
		case TDPremiumFeatureKindPremiumFeatureProtectPrivateChatContent:
			return TGStr_Premium_Feature_ProtectPrivateChatContent_Title();
		case TDPremiumFeatureKindPremiumFeatureDisabledAds:
			return TGStr_Premium_Feature_DisabledAds_Title();
		case TDPremiumFeatureKindPremiumFeatureTextComposition:
			return TGStr_Premium_Feature_TextComposition_Title();
		case TDPremiumFeatureKindPremiumFeatureRichMessages:
			return TGStr_Premium_Feature_RichMessages_Title();
		case TDPremiumFeatureKindUnknown:
			return @"";
	}
}

NSString *TGPremiumFeatureSubtitle(TDPremiumFeature *feature) {
	switch (feature.kind) {
		case TDPremiumFeatureKindPremiumFeatureIncreasedLimits:
			return TGStr_Premium_Feature_IncreasedLimits_Subtitle();
		case TDPremiumFeatureKindPremiumFeatureIncreasedUploadFileSize:
			return TGStr_Premium_Feature_IncreasedUploadFileSize_Subtitle();
		case TDPremiumFeatureKindPremiumFeatureImprovedDownloadSpeed:
			return TGStr_Premium_Feature_ImprovedDownloadSpeed_Subtitle();
		case TDPremiumFeatureKindPremiumFeatureVoiceRecognition:
			return TGStr_Premium_Feature_VoiceRecognition_Subtitle();
		case TDPremiumFeatureKindPremiumFeatureUniqueReactions:
			return TGStr_Premium_Feature_UniqueReactions_Subtitle();
		case TDPremiumFeatureKindPremiumFeatureUniqueStickers:
			return TGStr_Premium_Feature_UniqueStickers_Subtitle();
		case TDPremiumFeatureKindPremiumFeatureCustomEmoji:
			return TGStr_Premium_Feature_CustomEmoji_Subtitle();
		case TDPremiumFeatureKindPremiumFeatureAdvancedChatManagement:
			return TGStr_Premium_Feature_AdvancedChatManagement_Subtitle();
		case TDPremiumFeatureKindPremiumFeatureProfileBadge:
			return TGStr_Premium_Feature_ProfileBadge_Subtitle();
		case TDPremiumFeatureKindPremiumFeatureEmojiStatus:
			return TGStr_Premium_Feature_EmojiStatus_Subtitle();
		case TDPremiumFeatureKindPremiumFeatureAnimatedProfilePhoto:
			return TGStr_Premium_Feature_AnimatedProfilePhoto_Subtitle();
		case TDPremiumFeatureKindPremiumFeatureForumTopicIcon:
			return TGStr_Premium_Feature_ForumTopicIcon_Subtitle();
		case TDPremiumFeatureKindPremiumFeatureAppIcons:
			return TGStr_Premium_Feature_AppIcons_Subtitle();
		case TDPremiumFeatureKindPremiumFeatureRealTimeChatTranslation:
			return TGStr_Premium_Feature_RealTimeChatTranslation_Subtitle();
		case TDPremiumFeatureKindPremiumFeatureUpgradedStories:
			return TGStr_Premium_Feature_UpgradedStories_Subtitle();
		case TDPremiumFeatureKindPremiumFeatureChatBoost:
			return TGStr_Premium_Feature_ChatBoost_Subtitle();
		case TDPremiumFeatureKindPremiumFeatureAccentColor:
			return TGStr_Premium_Feature_AccentColor_Subtitle();
		case TDPremiumFeatureKindPremiumFeatureBackgroundForBoth:
			return TGStr_Premium_Feature_BackgroundForBoth_Subtitle();
		case TDPremiumFeatureKindPremiumFeatureSavedMessagesTags:
			return TGStr_Premium_Feature_SavedMessagesTags_Subtitle();
		case TDPremiumFeatureKindPremiumFeatureMessagePrivacy:
			return TGStr_Premium_Feature_MessagePrivacy_Subtitle();
		case TDPremiumFeatureKindPremiumFeatureLastSeenTimes:
			return TGStr_Premium_Feature_LastSeenTimes_Subtitle();
		case TDPremiumFeatureKindPremiumFeatureBusiness:
			return TGStr_Premium_Feature_Business_Subtitle();
		case TDPremiumFeatureKindPremiumFeatureMessageEffects:
			return TGStr_Premium_Feature_MessageEffects_Subtitle();
		case TDPremiumFeatureKindPremiumFeatureChecklists:
			return TGStr_Premium_Feature_Checklists_Subtitle();
		case TDPremiumFeatureKindPremiumFeaturePaidMessages:
			return TGStr_Premium_Feature_PaidMessages_Subtitle();
		case TDPremiumFeatureKindPremiumFeatureProtectPrivateChatContent:
			return TGStr_Premium_Feature_ProtectPrivateChatContent_Subtitle();
		case TDPremiumFeatureKindPremiumFeatureDisabledAds:
			return TGStr_Premium_Feature_DisabledAds_Subtitle();
		case TDPremiumFeatureKindPremiumFeatureTextComposition:
			return TGStr_Premium_Feature_TextComposition_Subtitle();
		case TDPremiumFeatureKindPremiumFeatureRichMessages:
			return TGStr_Premium_Feature_RichMessages_Subtitle();
		case TDPremiumFeatureKindUnknown:
			return @"";
	}
}

NSString *TGPremiumBusinessTitle(TDBusinessFeature *feature) {
	switch (feature.kind) {
		case TDBusinessFeatureKindBusinessFeatureLocation:
			return TGStr_Premium_Business_Feature_Location_Title();
		case TDBusinessFeatureKindBusinessFeatureOpeningHours:
			return TGStr_Premium_Business_Feature_OpeningHours_Title();
		case TDBusinessFeatureKindBusinessFeatureQuickReplies:
			return TGStr_Premium_Business_Feature_QuickReplies_Title();
		case TDBusinessFeatureKindBusinessFeatureGreetingMessage:
			return TGStr_Premium_Business_Feature_GreetingMessage_Title();
		case TDBusinessFeatureKindBusinessFeatureAwayMessage:
			return TGStr_Premium_Business_Feature_AwayMessage_Title();
		case TDBusinessFeatureKindBusinessFeatureAccountLinks:
			return TGStr_Premium_Business_Feature_AccountLinks_Title();
		case TDBusinessFeatureKindBusinessFeatureStartPage:
			return TGStr_Premium_Business_Feature_StartPage_Title();
		case TDBusinessFeatureKindBusinessFeatureBots:
			return TGStr_Premium_Business_Feature_Bots_Title();
		case TDBusinessFeatureKindBusinessFeatureEmojiStatus:
			return TGStr_Premium_Business_Feature_EmojiStatus_Title();
		case TDBusinessFeatureKindBusinessFeatureChatFolderTags:
			return TGStr_Premium_Business_Feature_ChatFolderTags_Title();
		case TDBusinessFeatureKindBusinessFeatureUpgradedStories:
			return TGStr_Premium_Business_Feature_UpgradedStories_Title();
		case TDBusinessFeatureKindUnknown:
			return @"";
	}
}

NSString *TGPremiumBusinessSubtitle(TDBusinessFeature *feature) {
	switch (feature.kind) {
		case TDBusinessFeatureKindBusinessFeatureLocation:
			return TGStr_Premium_Business_Feature_Location_Subtitle();
		case TDBusinessFeatureKindBusinessFeatureOpeningHours:
			return TGStr_Premium_Business_Feature_OpeningHours_Subtitle();
		case TDBusinessFeatureKindBusinessFeatureQuickReplies:
			return TGStr_Premium_Business_Feature_QuickReplies_Subtitle();
		case TDBusinessFeatureKindBusinessFeatureGreetingMessage:
			return TGStr_Premium_Business_Feature_GreetingMessage_Subtitle();
		case TDBusinessFeatureKindBusinessFeatureAwayMessage:
			return TGStr_Premium_Business_Feature_AwayMessage_Subtitle();
		case TDBusinessFeatureKindBusinessFeatureAccountLinks:
			return TGStr_Premium_Business_Feature_AccountLinks_Subtitle();
		case TDBusinessFeatureKindBusinessFeatureStartPage:
			return TGStr_Premium_Business_Feature_StartPage_Subtitle();
		case TDBusinessFeatureKindBusinessFeatureBots:
			return TGStr_Premium_Business_Feature_Bots_Subtitle();
		case TDBusinessFeatureKindBusinessFeatureEmojiStatus:
			return TGStr_Premium_Business_Feature_EmojiStatus_Subtitle();
		case TDBusinessFeatureKindBusinessFeatureChatFolderTags:
			return TGStr_Premium_Business_Feature_ChatFolderTags_Subtitle();
		case TDBusinessFeatureKindBusinessFeatureUpgradedStories:
			return TGStr_Premium_Business_Feature_UpgradedStories_Subtitle();
		case TDBusinessFeatureKindUnknown:
			return @"";
	}
}

NSString *TGPremiumLimitTitle(TDPremiumLimitType *type) {
	switch (type.kind) {
		case TDPremiumLimitTypeKindPremiumLimitTypeSupergroupCount:
			return TGStr_Premium_Limit_SupergroupCount_Title();
		case TDPremiumLimitTypeKindPremiumLimitTypePinnedChatCount:
			return TGStr_Premium_Limit_PinnedChatCount_Title();
		case TDPremiumLimitTypeKindPremiumLimitTypeCreatedPublicChatCount:
			return TGStr_Premium_Limit_CreatedPublicChatCount_Title();
		case TDPremiumLimitTypeKindPremiumLimitTypeSavedAnimationCount:
			return TGStr_Premium_Limit_SavedAnimationCount_Title();
		case TDPremiumLimitTypeKindPremiumLimitTypeFavoriteStickerCount:
			return TGStr_Premium_Limit_FavoriteStickerCount_Title();
		case TDPremiumLimitTypeKindPremiumLimitTypeChatFolderCount:
			return TGStr_Premium_Limit_ChatFolderCount_Title();
		case TDPremiumLimitTypeKindPremiumLimitTypeChatFolderChosenChatCount:
			return TGStr_Premium_Limit_ChatFolderChosenChatCount_Title();
		case TDPremiumLimitTypeKindPremiumLimitTypePinnedArchivedChatCount:
			return TGStr_Premium_Limit_PinnedArchivedChatCount_Title();
		case TDPremiumLimitTypeKindPremiumLimitTypePinnedSavedMessagesTopicCount:
			return TGStr_Premium_Limit_PinnedSavedMessagesTopicCount_Title();
		case TDPremiumLimitTypeKindPremiumLimitTypeMessageTextLength:
			return TGStr_Premium_Limit_MessageTextLength_Title();
		case TDPremiumLimitTypeKindPremiumLimitTypeCaptionLength:
			return TGStr_Premium_Limit_CaptionLength_Title();
		case TDPremiumLimitTypeKindPremiumLimitTypeBioLength:
			return TGStr_Premium_Limit_BioLength_Title();
		case TDPremiumLimitTypeKindPremiumLimitTypeChatFolderInviteLinkCount:
			return TGStr_Premium_Limit_ChatFolderInviteLinkCount_Title();
		case TDPremiumLimitTypeKindPremiumLimitTypeShareableChatFolderCount:
			return TGStr_Premium_Limit_ShareableChatFolderCount_Title();
		case TDPremiumLimitTypeKindPremiumLimitTypeActiveStoryCount:
			return TGStr_Premium_Limit_ActiveStoryCount_Title();
		case TDPremiumLimitTypeKindPremiumLimitTypeWeeklyPostedStoryCount:
			return TGStr_Premium_Limit_WeeklyPostedStoryCount_Title();
		case TDPremiumLimitTypeKindPremiumLimitTypeMonthlyPostedStoryCount:
			return TGStr_Premium_Limit_MonthlyPostedStoryCount_Title();
		case TDPremiumLimitTypeKindPremiumLimitTypeStoryCaptionLength:
			return TGStr_Premium_Limit_StoryCaptionLength_Title();
		case TDPremiumLimitTypeKindPremiumLimitTypeStorySuggestedReactionAreaCount:
			return TGStr_Premium_Limit_StorySuggestedReactionAreaCount_Title();
		case TDPremiumLimitTypeKindPremiumLimitTypeSimilarChatCount:
			return TGStr_Premium_Limit_SimilarChatCount_Title();
		case TDPremiumLimitTypeKindPremiumLimitTypeOwnedBotCount:
			return TGStr_Premium_Limit_OwnedBotCount_Title();
		case TDPremiumLimitTypeKindPremiumLimitTypeCustomTextCompositionStyleCount:
			return TGStr_Premium_Limit_CustomTextCompositionStyleCount_Title();
		case TDPremiumLimitTypeKindUnknown:
			return @"";
	}
}

double TGPremiumBoostProgress(double currentLevelBoostCount, double nextLevelBoostCount, double boostCount) {
	double progress = 1.0;
	if (nextLevelBoostCount > currentLevelBoostCount)
		progress = (boostCount - currentLevelBoostCount) / (nextLevelBoostCount - currentLevelBoostCount);
	if (progress < 0.0)
		progress = 0.0;
	if (progress > 1.0)
		progress = 1.0;
	return progress;
}

BOOL TGPremiumBoostSlotIsReassignable(int64_t currentlyBoostedChatId, int64_t cooldownUntilDate, NSTimeInterval now) {
	return currentlyBoostedChatId != 0 && (NSTimeInterval)cooldownUntilDate <= now;
}

int32_t TGPremiumPrizeMonths(TDGiveawayPrize *prize) {
	return [prize isKindOfClass:[TDGiveawayPrizePremium class]] ? ((TDGiveawayPrizePremium *)prize).monthCount : 0;
}

int64_t TGPremiumPrizeStars(TDGiveawayPrize *prize) {
	return [prize isKindOfClass:[TDGiveawayPrizeStars class]] ? ((TDGiveawayPrizeStars *)prize).starCount : 0;
}
