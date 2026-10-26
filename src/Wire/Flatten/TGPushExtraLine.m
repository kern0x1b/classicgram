#import "TGPushExtraLine.h"

#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGFlattenValues.h"
#import "TDPushMessageContent.h"

static NSString *TGPushExtraString(NSDictionary *content, NSString *key) {
	id value = content[key];
	return [value isKindOfClass:NSString.class] ? value : @"";
}

static NSInteger TGPushExtraCount(NSDictionary *content, NSString *key) {
	id value = content[key];
	return [value isKindOfClass:NSNumber.class] ? TGFlattenInteger(value) : 0;
}

static NSString *TGPushExtraActor(NSString *actorName) {
	return TGFlattenLength(actorName) ? actorName
							: TGStr_Notification_UnknownUserListLowercase();
}

static NSString *TGPushExtraDistance(NSInteger metres) {
	return metres >= 1000 ? [NSString stringWithFormat:@"%.1f km", metres / 1000.0]
						  : [NSString stringWithFormat:@"%ld m", (long) metres];
}

BOOL TGPushExtraLineIsSelfNarrating(NSString *type) {
	static NSSet *narrating = nil;
	if (!narrating)
		narrating = [[NSSet alloc] initWithObjects:@"pushMessageContentHidden",
			@"pushMessageContentPaidMedia", @"pushMessageContentPremiumGiftCode",
			@"pushMessageContentGiveaway", @"pushMessageContentGift",
			@"pushMessageContentUpgradedGift", @"pushMessageContentStory",
			@"pushMessageContentInviteVideoChatParticipants",
			@"pushMessageContentChatSetBackground", @"pushMessageContentChatSetTheme",
			@"pushMessageContentRecurringPayment",
			@"pushMessageContentProximityAlertTriggered",
			@"pushMessageContentChecklistTasksAdded", @"pushMessageContentChecklistTasksDone",
			@"pushMessageContentPollOptionAdded", nil];
	return TGFlattenLength(type) && [narrating containsObject:type];
}

NSString *TGPushExtraLine(NSDictionary *content, NSString *actorName) {
	if (![content isKindOfClass:NSDictionary.class])
		return nil;
	NSString *type = TGFlattenStringOf(TGFlattenDictOf(content)[@"@type"]);
	if (![type isKindOfClass:NSString.class])
		return nil;
	NSString *actor = TGPushExtraActor(actorName);

	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentHidden)
		return TGStr_PUSH_LOCKED_MESSAGE(@"");

	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentPaidMedia) {
		NSInteger stars = TGPushExtraCount(content, @"star_count");
		return TGStr_Notification_PaidPost(actor, TGStr_Notification_StarsCount(stars));
	}

	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentPremiumGiftCode) {
		NSInteger months = TGPushExtraCount(content, @"month_count");
		return TGStr_Notification_PremiumGift_Sent(actor, TGStr_MessageTimer_Months(months));
	}

	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentGiveaway)
		return TGStr_Notification_GiveawayStarted(actor);

	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentGift) {
		NSInteger stars = TGPushExtraCount(content, @"star_count");
		if (stars > 0)
			return TGStr_Notification_StarsGift_Sent(actor, TGStr_Notification_StarsCount(stars));
		return TGStr_Notification_Gift_Sent(actor);
	}

	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentUpgradedGift) {
		if (TGFlattenBool(TGFlattenDictOf(content)[@"is_upgrade"]))
			return TGStr_Notification_StarsGift_Upgrade(actor);
		return TGStr_Notification_Gift_Sent(actor);
	}

	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentStory) {
		if (TGFlattenBool(TGFlattenDictOf(content)[@"is_mention"]))
			return TGStr_Notification_StoryMention(actor);
		return TGStr_Notification_StoryShared(actor);
	}

	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentInviteVideoChatParticipants) {
		if (TGFlattenBool(TGFlattenDictOf(content)[@"is_current_user"]))
			return TGStr_Notification_VideoChatInvitedYou(actor);
		return TGStr_Notification_VideoChatInvitedOthers(actor);
	}

	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentChatSetBackground) {
		if (TGFlattenBool(TGFlattenDictOf(content)[@"is_same"]))
			return TGStr_Notification_SameWallpaper(actor);
		return TGStr_Notification_ChangedWallpaper(actor);
	}

	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentChatSetTheme) {
		NSString *theme = TGPushExtraString(content, @"name");
		if (!TGFlattenLength(theme))
			return TGStr_Notification_DisabledTheme(actor);
		return TGStr_Notification_ChangedTheme(actor, theme);
	}

	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentRecurringPayment)
		return TGStr_Notification_RecurringPayment(TGPushExtraString(content, @"amount"));

	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentSuggestProfilePhoto)
		return TGStr_Notification_SuggestedProfilePhoto();

	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentSuggestBirthdate)
		return TGStr_Notification_SuggestBirthdate();

	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentProximityAlertTriggered)
		return TGStr_Notification_ProximityReachedYou(actor, TGPushExtraDistance(TGPushExtraCount(content, @"distance")));

	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentChecklistTasksAdded)
		return TGStr_Notification_ChecklistTasksAdded(actor, TGStr_Notification_TodoTasks(TGPushExtraCount(content, @"task_count")));

	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentChecklistTasksDone)
		return TGStr_Notification_TodoMultipleCompleted(actor, TGStr_Notification_TodoTasks(TGPushExtraCount(content, @"task_count")));

	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentPollOptionAdded)
		return TGStr_Notification_PollAddedOption(actor, TGPushExtraString(content, @"text"));

	return nil;
}
