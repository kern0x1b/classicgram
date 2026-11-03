#import "TGPremiumDerivation.h"
#import "TGStringTruncation.h"
#import "TGStrings.h"
#import "TGLocalization.h"
#import "TDLib.h"

NSString *TGPremiumFeatureTag(TDPremiumFeature *feature) {
	return TGPremiumTag(feature.typeName, @"premiumFeature");
}

NSString *TGPremiumBusinessFeatureTag(TDBusinessFeature *feature) {
	return TGPremiumTag(feature.typeName, @"businessFeature");
}

NSString *TGPremiumLimitTag(TDPremiumLimit *limit) {
	return TGPremiumTag(limit.type.typeName, @"premiumLimitType");
}

static NSUInteger TGPremiumLength(id value) {
	return [value respondsToSelector:@selector(length)] ? [value length] : 0;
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

NSString *TGPremiumHumanize(NSString *tag) {
	if (![tag isKindOfClass:[NSString class]] || !TGPremiumLength(tag))
		return @"";
	NSMutableString *out = [NSMutableString stringWithCapacity:TGPremiumLength(tag) + 8];
	NSInteger i = 0;
	for (i = 0; i < TGPremiumLength(tag); i++) {
		unichar c = [tag characterAtIndex:i];
		if (c >= 'A' && c <= 'Z') {
			if (TGPremiumLength(out))
				[out appendString:@" "];
			[out appendFormat:@"%C", (unichar)(TGPremiumLength(out) ? c + 32 : c)];
		} else {
			if (!TGPremiumLength(out) && c >= 'a' && c <= 'z')
				c = (unichar)(c - 32);
			[out appendFormat:@"%C", c];
		}
	}
	return out;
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

BOOL TGPremiumFeatureSupported(NSString *tag) {
	static NSSet *unsupported = nil;
	if (!unsupported)
		unsupported = [[NSSet alloc] initWithObjects:
				@"customEmoji", @"animatedProfilePhoto",
			@"forumTopicIcon", @"appIcons", @"uniqueStickers",
			@"uniqueReactions", @"upgradedStories", @"accentColor",
			@"backgroundForBoth", @"messageEffects", @"checklists",
			@"realTimeChatTranslation", @"richMessages",
			@"textComposition", @"disabledAds", nil];
	return ![unsupported containsObject:tag];
}

NSString *TGPremiumFeatureTitle(NSString *tag) {
	static NSDictionary *table = nil;
	if (!table)
		table = [[NSDictionary alloc] initWithObjectsAndKeys:
				^NSString * { return TGStr_Premium_Feature_IncreasedLimits_Title(); }, @"increasedLimits",
			^NSString * { return TGStr_Premium_Feature_IncreasedUploadFileSize_Title(); }, @"increasedUploadFileSize",
			^NSString * { return TGStr_Premium_Feature_ImprovedDownloadSpeed_Title(); }, @"improvedDownloadSpeed",
			^NSString * { return TGStr_Premium_Feature_VoiceRecognition_Title(); }, @"voiceRecognition",
			^NSString * { return TGStr_Premium_Feature_UniqueReactions_Title(); }, @"uniqueReactions",
			^NSString * { return TGStr_Premium_Feature_UniqueStickers_Title(); }, @"uniqueStickers",
			^NSString * { return TGStr_Premium_Feature_CustomEmoji_Title(); }, @"customEmoji",
			^NSString * { return TGStr_Premium_Feature_AdvancedChatManagement_Title(); }, @"advancedChatManagement",
			^NSString * { return TGStr_Premium_Feature_ProfileBadge_Title(); }, @"profileBadge",
			^NSString * { return TGStr_Premium_Feature_EmojiStatus_Title(); }, @"emojiStatus",
			^NSString * { return TGStr_Premium_Feature_AnimatedProfilePhoto_Title(); }, @"animatedProfilePhoto",
			^NSString * { return TGStr_Premium_Feature_ForumTopicIcon_Title(); }, @"forumTopicIcon",
			^NSString * { return TGStr_Premium_Feature_AppIcons_Title(); }, @"appIcons",
			^NSString * { return TGStr_Premium_Feature_RealTimeChatTranslation_Title(); }, @"realTimeChatTranslation",
			^NSString * { return TGStr_Premium_Feature_UpgradedStories_Title(); }, @"upgradedStories",
			^NSString * { return TGStr_Premium_Feature_ChatBoost_Title(); }, @"chatBoost",
			^NSString * { return TGStr_Premium_Feature_AccentColor_Title(); }, @"accentColor",
			^NSString * { return TGStr_Premium_Feature_BackgroundForBoth_Title(); }, @"backgroundForBoth",
			^NSString * { return TGStr_Premium_Feature_SavedMessagesTags_Title(); }, @"savedMessagesTags",
			^NSString * { return TGStr_Premium_Feature_MessagePrivacy_Title(); }, @"messagePrivacy",
			^NSString * { return TGStr_Premium_Feature_LastSeenTimes_Title(); }, @"lastSeenTimes",
			^NSString * { return TGStr_Premium_Feature_Business_Title(); }, @"business",
			^NSString * { return TGStr_Premium_Feature_MessageEffects_Title(); }, @"messageEffects",
			^NSString * { return TGStr_Premium_Feature_Checklists_Title(); }, @"checklists",
			^NSString * { return TGStr_Premium_Feature_PaidMessages_Title(); }, @"paidMessages",
			^NSString * { return TGStr_Premium_Feature_ProtectPrivateChatContent_Title(); }, @"protectPrivateChatContent",
			^NSString * { return TGStr_Premium_Feature_DisabledAds_Title(); }, @"disabledAds",
			^NSString * { return TGStr_Premium_Feature_TextComposition_Title(); }, @"textComposition",
			^NSString * { return TGStr_Premium_Feature_RichMessages_Title(); }, @"richMessages",
			^NSString * { return TGStr_Premium_Feature_PromotionAnimation_Title(); }, @"promotionAnimation",
			nil];
	NSString * (^provider)(void) = [table objectForKey:tag];
	if (!provider)
		return TGPremiumHumanize(tag);
	return provider();
}

NSString *TGPremiumBusinessTitle(NSString *tag) {
	static NSDictionary *table = nil;
	if (!table)
		table = [[NSDictionary alloc] initWithObjectsAndKeys:
				^NSString * { return TGStr_Premium_Business_Feature_Location_Title(); }, @"location",
			^NSString * { return TGStr_Premium_Business_Feature_OpeningHours_Title(); }, @"openingHours",
			^NSString * { return TGStr_Premium_Business_Feature_QuickReplies_Title(); }, @"quickReplies",
			^NSString * { return TGStr_Premium_Business_Feature_GreetingMessage_Title(); }, @"greetingMessage",
			^NSString * { return TGStr_Premium_Business_Feature_AwayMessage_Title(); }, @"awayMessage",
			^NSString * { return TGStr_Premium_Business_Feature_AccountLinks_Title(); }, @"accountLinks",
			^NSString * { return TGStr_Premium_Business_Feature_StartPage_Title(); }, @"startPage",
			^NSString * { return TGStr_Premium_Business_Feature_Bots_Title(); }, @"bots",
			^NSString * { return TGStr_Premium_Business_Feature_EmojiStatus_Title(); }, @"emojiStatus",
			^NSString * { return TGStr_Premium_Business_Feature_ChatFolderTags_Title(); }, @"chatFolderTags",
			^NSString * { return TGStr_Premium_Business_Feature_UpgradedStories_Title(); }, @"upgradedStories",
			^NSString * { return TGStr_Premium_Business_Feature_PromotionAnimation_Title(); }, @"promotionAnimation",
			nil];
	NSString * (^provider)(void) = [table objectForKey:tag];
	if (!provider)
		return TGPremiumHumanize(tag);
	return provider();
}

NSString *TGPremiumLimitTitle(NSString *tag) {
	static NSDictionary *table = nil;
	if (!table)
		table = [[NSDictionary alloc] initWithObjectsAndKeys:
				^NSString * { return TGStr_Premium_Limit_SupergroupCount_Title(); }, @"supergroupCount",
			^NSString * { return TGStr_Premium_Limit_PinnedChatCount_Title(); }, @"pinnedChatCount",
			^NSString * { return TGStr_Premium_Limit_CreatedPublicChatCount_Title(); }, @"createdPublicChatCount",
			^NSString * { return TGStr_Premium_Limit_SavedAnimationCount_Title(); }, @"savedAnimationCount",
			^NSString * { return TGStr_Premium_Limit_FavoriteStickerCount_Title(); }, @"favoriteStickerCount",
			^NSString * { return TGStr_Premium_Limit_ChatFolderCount_Title(); }, @"chatFolderCount",
			^NSString * { return TGStr_Premium_Limit_ChatFolderChosenChatCount_Title(); }, @"chatFolderChosenChatCount",
			^NSString * { return TGStr_Premium_Limit_PinnedArchivedChatCount_Title(); }, @"pinnedArchivedChatCount",
			^NSString * { return TGStr_Premium_Limit_PinnedSavedMessagesTopicCount_Title(); }, @"pinnedSavedMessagesTopicCount",
			^NSString * { return TGStr_Premium_Limit_MessageTextLength_Title(); }, @"messageTextLength",
			^NSString * { return TGStr_Premium_Limit_CaptionLength_Title(); }, @"captionLength",
			^NSString * { return TGStr_Premium_Limit_BioLength_Title(); }, @"bioLength",
			^NSString * { return TGStr_Premium_Limit_ChatFolderInviteLinkCount_Title(); }, @"chatFolderInviteLinkCount",
			^NSString * { return TGStr_Premium_Limit_ShareableChatFolderCount_Title(); }, @"shareableChatFolderCount",
			^NSString * { return TGStr_Premium_Limit_ActiveStoryCount_Title(); }, @"activeStoryCount",
			^NSString * { return TGStr_Premium_Limit_WeeklyPostedStoryCount_Title(); }, @"weeklyPostedStoryCount",
			^NSString * { return TGStr_Premium_Limit_MonthlyPostedStoryCount_Title(); }, @"monthlyPostedStoryCount",
			^NSString * { return TGStr_Premium_Limit_StoryCaptionLength_Title(); }, @"storyCaptionLength",
			^NSString * { return TGStr_Premium_Limit_StorySuggestedReactionAreaCount_Title(); }, @"storySuggestedReactionAreaCount",
			^NSString * { return TGStr_Premium_Limit_SimilarChatCount_Title(); }, @"similarChatCount",
			^NSString * { return TGStr_Premium_Limit_OwnedBotCount_Title(); }, @"ownedBotCount",
			^NSString * { return TGStr_Premium_Limit_CustomTextCompositionStyleCount_Title(); }, @"customTextCompositionStyleCount",
			nil];
	NSString * (^provider)(void) = [table objectForKey:tag];
	if (!provider)
		return TGPremiumHumanize(tag);
	return provider();
}

NSString *TGPremiumFeatureSubtitle(NSString *tag) {
	static NSDictionary *table = nil;
	if (!table)
		table = [[NSDictionary alloc] initWithObjectsAndKeys:
				^NSString * { return TGStr_Premium_Feature_IncreasedLimits_Subtitle(); }, @"increasedLimits",
			^NSString * { return TGStr_Premium_Feature_IncreasedUploadFileSize_Subtitle(); }, @"increasedUploadFileSize",
			^NSString * { return TGStr_Premium_Feature_ImprovedDownloadSpeed_Subtitle(); }, @"improvedDownloadSpeed",
			^NSString * { return TGStr_Premium_Feature_VoiceRecognition_Subtitle(); }, @"voiceRecognition",
			^NSString * { return TGStr_Premium_Feature_UniqueReactions_Subtitle(); }, @"uniqueReactions",
			^NSString * { return TGStr_Premium_Feature_UniqueStickers_Subtitle(); }, @"uniqueStickers",
			^NSString * { return TGStr_Premium_Feature_CustomEmoji_Subtitle(); }, @"customEmoji",
			^NSString * { return TGStr_Premium_Feature_AdvancedChatManagement_Subtitle(); }, @"advancedChatManagement",
			^NSString * { return TGStr_Premium_Feature_ProfileBadge_Subtitle(); }, @"profileBadge",
			^NSString * { return TGStr_Premium_Feature_EmojiStatus_Subtitle(); }, @"emojiStatus",
			^NSString * { return TGStr_Premium_Feature_AnimatedProfilePhoto_Subtitle(); }, @"animatedProfilePhoto",
			^NSString * { return TGStr_Premium_Feature_ForumTopicIcon_Subtitle(); }, @"forumTopicIcon",
			^NSString * { return TGStr_Premium_Feature_AppIcons_Subtitle(); }, @"appIcons",
			^NSString * { return TGStr_Premium_Feature_RealTimeChatTranslation_Subtitle(); }, @"realTimeChatTranslation",
			^NSString * { return TGStr_Premium_Feature_UpgradedStories_Subtitle(); }, @"upgradedStories",
			^NSString * { return TGStr_Premium_Feature_ChatBoost_Subtitle(); }, @"chatBoost",
			^NSString * { return TGStr_Premium_Feature_AccentColor_Subtitle(); }, @"accentColor",
			^NSString * { return TGStr_Premium_Feature_BackgroundForBoth_Subtitle(); }, @"backgroundForBoth",
			^NSString * { return TGStr_Premium_Feature_SavedMessagesTags_Subtitle(); }, @"savedMessagesTags",
			^NSString * { return TGStr_Premium_Feature_MessagePrivacy_Subtitle(); }, @"messagePrivacy",
			^NSString * { return TGStr_Premium_Feature_LastSeenTimes_Subtitle(); }, @"lastSeenTimes",
			^NSString * { return TGStr_Premium_Feature_Business_Subtitle(); }, @"business",
			^NSString * { return TGStr_Premium_Feature_MessageEffects_Subtitle(); }, @"messageEffects",
			^NSString * { return TGStr_Premium_Feature_Checklists_Subtitle(); }, @"checklists",
			^NSString * { return TGStr_Premium_Feature_PaidMessages_Subtitle(); }, @"paidMessages",
			^NSString * { return TGStr_Premium_Feature_ProtectPrivateChatContent_Subtitle(); }, @"protectPrivateChatContent",
			^NSString * { return TGStr_Premium_Feature_DisabledAds_Subtitle(); }, @"disabledAds",
			^NSString * { return TGStr_Premium_Feature_TextComposition_Subtitle(); }, @"textComposition",
			^NSString * { return TGStr_Premium_Feature_RichMessages_Subtitle(); }, @"richMessages",
			nil];
	NSString * (^provider)(void) = [table objectForKey:tag];
	if (!provider)
		return @"";
	return provider();
}

NSString *TGPremiumBusinessSubtitle(NSString *tag) {
	static NSDictionary *table = nil;
	if (!table)
		table = [[NSDictionary alloc] initWithObjectsAndKeys:
				^NSString * { return TGStr_Premium_Business_Feature_Location_Subtitle(); }, @"location",
			^NSString * { return TGStr_Premium_Business_Feature_OpeningHours_Subtitle(); }, @"openingHours",
			^NSString * { return TGStr_Premium_Business_Feature_QuickReplies_Subtitle(); }, @"quickReplies",
			^NSString * { return TGStr_Premium_Business_Feature_GreetingMessage_Subtitle(); }, @"greetingMessage",
			^NSString * { return TGStr_Premium_Business_Feature_AwayMessage_Subtitle(); }, @"awayMessage",
			^NSString * { return TGStr_Premium_Business_Feature_AccountLinks_Subtitle(); }, @"accountLinks",
			^NSString * { return TGStr_Premium_Business_Feature_StartPage_Subtitle(); }, @"startPage",
			^NSString * { return TGStr_Premium_Business_Feature_Bots_Subtitle(); }, @"bots",
			^NSString * { return TGStr_Premium_Business_Feature_EmojiStatus_Subtitle(); }, @"emojiStatus",
			^NSString * { return TGStr_Premium_Business_Feature_ChatFolderTags_Subtitle(); }, @"chatFolderTags",
			^NSString * { return TGStr_Premium_Business_Feature_UpgradedStories_Subtitle(); }, @"upgradedStories",
			nil];
	NSString * (^provider)(void) = [table objectForKey:tag];
	if (!provider)
		return @"";
	return provider();
}

int32_t TGPremiumPrizeMonths(TDGiveawayPrize *prize) {
	return [prize isKindOfClass:[TDGiveawayPrizePremium class]] ? ((TDGiveawayPrizePremium *)prize).monthCount : 0;
}

int64_t TGPremiumPrizeStars(TDGiveawayPrize *prize) {
	return [prize isKindOfClass:[TDGiveawayPrizeStars class]] ? ((TDGiveawayPrizeStars *)prize).starCount : 0;
}
