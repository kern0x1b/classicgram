#import "TGPushExtraLine.h"

#import "TGLocalization.h"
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
							: TGL(@"Notification.UnknownUserListLowercase", @"someone");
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
		return [NSString stringWithFormat:
					TGL(@"PUSH_LOCKED_MESSAGE", @"You have a new message%1$@"), @""];

	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentPaidMedia) {
		NSInteger stars = TGPushExtraCount(content, @"star_count");
		return [NSString stringWithFormat:TGL(@"Notification.PaidPost",
									@"%@ sent you a paid post for %@"),
			actor,
			TGLPlural(@"Notification.StarsCount", stars, @"%lld Star", @"%lld Stars")];
	}

	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentPremiumGiftCode) {
		NSInteger months = TGPushExtraCount(content, @"month_count");
		return [NSString stringWithFormat:TGL(@"Notification.PremiumGift.Sent",
									@"%@ sent you a gift for %@"),
			actor, TGLPlural(@"MessageTimer.Months", months, @"%ld month", @"%ld months")];
	}

	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentGiveaway)
		return [NSString stringWithFormat:
					TGL(@"Notification.GiveawayStarted",
						@"%@ just started a giveaway of Telegram Premium subscriptions for its followers."
						 "for its followers."),
			actor];

	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentGift) {
		NSInteger stars = TGPushExtraCount(content, @"star_count");
		if (stars > 0)
			return [NSString stringWithFormat:TGL(@"Notification.StarsGift.Sent",
										@"%@ sent you a gift for %@"),
				actor,
				TGLPlural(@"Notification.StarsCount", stars, @"%lld Star", @"%lld Stars")];
		return [NSString stringWithFormat:TGL(@"Notification.Gift.Sent",
									@"%@ sent you a gift"),
			actor];
	}

	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentUpgradedGift) {
		if (TGFlattenBool(TGFlattenDictOf(content)[@"is_upgrade"]))
			return [NSString stringWithFormat:TGL(@"Notification.StarsGift.Upgrade",
										@"%@ turned a gift into a unique collectible"),
				actor];
		return [NSString stringWithFormat:TGL(@"Notification.Gift.Sent",
									@"%@ sent you a gift"),
			actor];
	}

	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentStory) {
		if (TGFlattenBool(TGFlattenDictOf(content)[@"is_mention"]))
			return [NSString stringWithFormat:TGL(@"Notification.StoryMention",
										@"%@ mentioned you in a story"),
				actor];
		return [NSString stringWithFormat:TGL(@"Notification.StoryShared",
									@"%@ shared a story with you"),
			actor];
	}

	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentInviteVideoChatParticipants) {
		if (TGFlattenBool(TGFlattenDictOf(content)[@"is_current_user"]))
			return [NSString stringWithFormat:TGL(@"Notification.VideoChatInvitedYou",
										@"%@ invited you to a video chat"),
				actor];
		return [NSString stringWithFormat:TGL(@"Notification.VideoChatInvitedOthers",
									@"%@ invited participants to a video chat"),
			actor];
	}

	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentChatSetBackground) {
		if (TGFlattenBool(TGFlattenDictOf(content)[@"is_same"]))
			return [NSString stringWithFormat:TGL(@"Notification.SameWallpaper",
										@"%@ set the same wallpaper for this chat"),
				actor];
		return [NSString stringWithFormat:TGL(@"Notification.ChangedWallpaper",
									@"%@ set a new wallpaper for this chat"),
			actor];
	}

	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentChatSetTheme) {
		NSString *theme = TGPushExtraString(content, @"name");
		if (!TGFlattenLength(theme))
			return [NSString stringWithFormat:TGL(@"Notification.DisabledTheme",
										@"%@ disabled chat theme"),
				actor];
		return [NSString stringWithFormat:TGL(@"Notification.ChangedTheme",
									@"%@ changed chat theme to %@"),
			actor, theme];
	}

	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentRecurringPayment)
		return [NSString stringWithFormat:TGL(@"Notification.RecurringPayment",
									@"You were charged %@"),
			TGPushExtraString(content, @"amount")];

	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentSuggestProfilePhoto)
		return TGL(@"Notification.SuggestedProfilePhoto", @"Suggested Profile Photo");

	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentSuggestBirthdate)
		return TGL(@"Notification.SuggestBirthdate", @"Suggested Date of Birth");

	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentProximityAlertTriggered)
		return [NSString stringWithFormat:TGL(@"Notification.ProximityReachedYou",
									@"%@ is now within %@ from you"),
			actor, TGPushExtraDistance(TGPushExtraCount(content, @"distance"))];

	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentChecklistTasksAdded)
		return [NSString stringWithFormat:TGL(@"Notification.ChecklistTasksAdded",
									@"%@ added %@ to the checklist"),
			actor,
			TGLPlural(@"Notification.TodoTasks", TGPushExtraCount(content, @"task_count"),
				@"%ld task", @"%ld tasks")];

	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentChecklistTasksDone)
		return [NSString stringWithFormat:TGL(@"Notification.TodoMultipleCompleted",
									@"%@ marked %@ as done."),
			actor,
			TGLPlural(@"Notification.TodoTasks", TGPushExtraCount(content, @"task_count"),
				@"%ld task", @"%ld tasks")];

	if (TDPushMessageContentKindForTypeName(type) == TDPushMessageContentKindPushMessageContentPollOptionAdded)
		return [NSString stringWithFormat:TGL(@"Notification.PollAddedOption",
									@"%@ added the poll option \"%@\""),
			actor, TGPushExtraString(content, @"text")];

	return nil;
}
