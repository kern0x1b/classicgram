#import "tg_flatten_story_tests.h"
#import "TDFixtures.h"
#import <Foundation/Foundation.h>
#import "../../src/TDLibClient/TGStoryDerivation.h"
#import "TDStory.h"
#import "TDStoryArea.h"
#import "TDMessageSender.h"
#import "TDReactionType.h"

static int64_t TGStoryTestSenderId(NSDictionary *raw) {
	return TGStorySenderIdOf([TDMessageSender objectWithJSON:raw]);
}

static NSString *TGStoryTestReactionEmoji(NSDictionary *raw) {
	return TGStoryReactionEmojiOf([TDReactionType objectWithJSON:raw]);
}

static NSNumber *TGStoryTestPhotoId(NSDictionary *photo) {
	NSDictionary *content = TDFixtureJSON(@"storyContentPhoto", @{ @"photo" : photo ?: @{}});
	return TGStoryPhotoFileIdOf([TDStory objectWithJSON:@{@"@type" : @"story", @"id" : @1, @"content" : content}]);
}

TGTestOutcome TGFlattenStoryTestErrorTextFloodWaitBoundaries(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
			[TGStoryErrorText(@"FLOOD_WAIT_59")
					isEqualToString:@"Too many attempts. Try again in 59 seconds."],
			"59 seconds must stay in the seconds bucket");
	TGTestExpectTrue(&outcome,
			[TGStoryErrorText(@"FLOOD_WAIT_60")
					isEqualToString:@"Too many attempts. Try again in 60 seconds."],
			"exactly 60 seconds must still report in seconds, not round up to a minute");
	TGTestExpectTrue(&outcome,
			[TGStoryErrorText(@"FLOOD_WAIT_61")
					isEqualToString:@"Too many attempts. Try again in 1 minutes."],
			"61 seconds must cross into the minutes bucket");
	TGTestExpectTrue(&outcome,
			[TGStoryErrorText(@"FLOOD_WAIT_3599")
					isEqualToString:@"Too many attempts. Try again in 59 minutes."],
			"3599 seconds must still report in minutes, not hours");
	TGTestExpectTrue(&outcome,
			[TGStoryErrorText(@"FLOOD_WAIT_3600")
					isEqualToString:@"Too many attempts. Try again in 60 minutes."],
			"exactly 3600 seconds must still report in minutes, not round up to an hour");
	TGTestExpectTrue(&outcome,
			[TGStoryErrorText(@"FLOOD_WAIT_3601")
					isEqualToString:@"Too many attempts. Try again in 1 hours."],
			"3601 seconds must cross into the hours bucket");

	return outcome;
}

TGTestOutcome TGFlattenStoryTestErrorTextKnownCodes(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
			[TGStoryErrorText(@"STORY_SEND_FLOOD_WEEKLY_5")
					isEqualToString:@"The weekly story limit has been reached."],
			"a STORY_SEND_FLOOD_WEEKLY_ prefixed code must map to the weekly limit text");
	TGTestExpectTrue(&outcome,
			[TGStoryErrorText(@"STORY_SEND_FLOOD_MONTHLY_5")
					isEqualToString:@"The monthly story limit has been reached."],
			"a STORY_SEND_FLOOD_MONTHLY_ prefixed code must map to the monthly limit text");
	TGTestExpectTrue(&outcome,
			[TGStoryErrorText(@"STORIES_TOO_MUCH")
					isEqualToString:@"Too many active stories. Delete one first."],
			"STORIES_TOO_MUCH must map to the active-story-limit text");
	TGTestExpectTrue(&outcome,
			[TGStoryErrorText(@"PREMIUM_ACCOUNT_REQUIRED")
					isEqualToString:@"This needs Telegram Premium."],
			"PREMIUM_ACCOUNT_REQUIRED must map to the Premium-required text");
	TGTestExpectTrue(&outcome,
			[TGStoryErrorText(@"STORY_PERIOD_INVALID")
					isEqualToString:@"That expiry needs Telegram Premium. Post for 24 hours instead."],
			"STORY_PERIOD_INVALID must map to the expiry-needs-Premium text");
	TGTestExpectTrue(&outcome,
			[TGStoryErrorText(@"BOOSTS_REQUIRED")
					isEqualToString:@"This channel needs more boosts before it can post stories."],
			"BOOSTS_REQUIRED must map to the boosts-needed text");
	TGTestExpectTrue(&outcome,
			[TGStoryErrorText(@"CHAT_ADMIN_REQUIRED")
					isEqualToString:@"You are not allowed to post stories here."],
			"CHAT_ADMIN_REQUIRED must map to the not-allowed text");
	TGTestExpectTrue(&outcome,
			[TGStoryErrorText(@"CHAT_WRITE_FORBIDDEN")
					isEqualToString:@"You are not allowed to post stories here."],
			"CHAT_WRITE_FORBIDDEN must map to the same not-allowed text as CHAT_ADMIN_REQUIRED");
	TGTestExpectTrue(&outcome,
			[TGStoryErrorText(@"PHOTO_INVALID_DIMENSIONS")
					isEqualToString:@"Telegram rejected that picture."],
			"PHOTO_INVALID_DIMENSIONS must map to the picture-rejected text");
	TGTestExpectTrue(&outcome,
			[TGStoryErrorText(@"VIDEO_FILE_INVALID")
					isEqualToString:@"Telegram rejected that video. Stories need a short MP4."],
			"VIDEO_FILE_INVALID must map to the video-rejected text");
	TGTestExpectTrue(&outcome,
			[TGStoryErrorText(@"VIDEO_CONTENT_TYPE_INVALID")
					isEqualToString:@"Telegram rejected that video. Stories need a short MP4."],
			"any VIDEO_ prefixed code must map to the same video-rejected text");
	TGTestExpectTrue(&outcome,
			[TGStoryErrorText(@"Request timeout")
					isEqualToString:@"The connection dropped before the story went out."],
			"a bare \"Request timeout\" message must map to the connection-dropped text");

	return outcome;
}

TGTestOutcome TGFlattenStoryTestErrorTextUnknownMessagePassesThrough(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
			[TGStoryErrorText(@"SOME_FUTURE_ERROR_CODE")
					isEqualToString:@"SOME_FUTURE_ERROR_CODE"],
			"an unrecognised error message must pass through verbatim rather than being swallowed");

	return outcome;
}

TGTestOutcome TGFlattenStoryTestErrorTextMissingMessageUsesDefault(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
			[TGStoryErrorText(@"") isEqualToString:@"The story could not be posted."],
			"an error dictionary with no message must fall back to the generic posting-failed text");
	TGTestExpectTrue(&outcome,
			[TGStoryErrorText(nil) isEqualToString:@"The story could not be posted."],
			"a nil error must fall back to the generic posting-failed text, not crash");

	return outcome;
}

static TDCanPostStoryResult *TGFlattenStoryLimitResultNamed(NSString *typeName) {
	return [TDCanPostStoryResult objectWithJSON:TDFixtureJSON(typeName, @{})];
}

TGTestOutcome TGFlattenStoryTestLimitReasonKnownVariants(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
			[TGStoryLimitReason(TGFlattenStoryLimitResultNamed(@"canPostStoryResultPremiumNeeded"))
					isEqualToString:@"Posting more stories requires Telegram Premium."],
			"canPostStoryResultPremiumNeeded must map to the Premium-needed text");
	TGTestExpectTrue(&outcome,
			[TGStoryLimitReason(TGFlattenStoryLimitResultNamed(@"canPostStoryResultBoostNeeded"))
					isEqualToString:@"This channel needs more boosts before it can post stories."],
			"canPostStoryResultBoostNeeded must map to the boosts-needed text");
	TGTestExpectTrue(&outcome,
			[TGStoryLimitReason(TGFlattenStoryLimitResultNamed(@"canPostStoryResultActiveStoryLimitExceeded"))
					isEqualToString:@"Too many active stories. Delete one first."],
			"canPostStoryResultActiveStoryLimitExceeded must map to the active-limit text");
	TGTestExpectTrue(&outcome,
			[TGStoryLimitReason(TGFlattenStoryLimitResultNamed(@"canPostStoryResultWeeklyLimitExceeded"))
					isEqualToString:@"The weekly story limit has been reached."],
			"canPostStoryResultWeeklyLimitExceeded must map to the weekly-limit text");
	TGTestExpectTrue(&outcome,
			[TGStoryLimitReason(TGFlattenStoryLimitResultNamed(@"canPostStoryResultMonthlyLimitExceeded"))
					isEqualToString:@"The monthly story limit has been reached."],
			"canPostStoryResultMonthlyLimitExceeded must map to the monthly-limit text");
	TGTestExpectTrue(&outcome,
			[TGStoryLimitReason(TGFlattenStoryLimitResultNamed(@"canPostStoryResultLiveStoryIsActive"))
					isEqualToString:@"A live story is still running."],
			"canPostStoryResultLiveStoryIsActive must map to the live-story-running text");

	return outcome;
}

TGTestOutcome TGFlattenStoryTestLimitReasonUnknownFallsBackToGenericText(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
			[TGStoryLimitReason(TGFlattenStoryLimitResultNamed(@"canPostStoryResultSomeFutureVariant"))
					isEqualToString:@"Stories cannot be posted right now."],
			"an unrecognised limit reason must fall back to the generic cannot-post text");
	TGTestExpectTrue(&outcome,
			[TGStoryLimitReason(nil) isEqualToString:@"Stories cannot be posted right now."],
			"a nil limit reason type must fall back to the generic cannot-post text, not crash");

	return outcome;
}

TGTestOutcome TGFlattenStoryTestReactionEmojiExtractsAndFallsBack(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
			[TGStoryTestReactionEmoji(TDFixtureJSON(@"reactionTypeEmoji", @{ @"emoji" : @"\U0001F44D"}))
					isEqualToString:@"\U0001F44D"],
			"a reactionTypeEmoji dictionary's emoji must round-trip");
	TGTestExpectTrue(&outcome,
			[TGStoryTestReactionEmoji(nil) isEqualToString:@""],
			"a nil reaction type must return an empty string, not crash");
	TGTestExpectTrue(&outcome,
			[TGStoryTestReactionEmoji(@{}) isEqualToString:@""],
			"a reaction type with no emoji key must return an empty string");

	return outcome;
}

TGTestOutcome TGFlattenStoryTestSenderIdHandlesUserAndChat(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectEqualLongLong(&outcome,
			TGStoryTestSenderId(TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @1001})), 1001,
			"a messageSenderUser dictionary must expose its user_id as the sender id");
	TGTestExpectEqualLongLong(&outcome,
			TGStoryTestSenderId(TDFixtureJSON(@"messageSenderChat", @{ @"chat_id" : @3001})), 3001,
			"a messageSenderChat dictionary must expose its chat_id as the sender id");
	TGTestExpectEqualLongLong(&outcome, TGStoryTestSenderId(nil), 0,
			"a nil sender must resolve to zero, not crash");
	TGTestExpectEqualLongLong(&outcome, TGStoryTestSenderId(@{}), 0,
			"a sender dictionary with neither a recognised type nor an id must resolve to zero");

	return outcome;
}


static TDStory *TGStoryTestStoryObject(NSDictionary *raw) {
	NSMutableDictionary *typed = [NSMutableDictionary dictionaryWithDictionary:raw ?: @{}];
	typed[@"@type"] = @"story";
	return [TDStory objectWithJSON:typed];
}

TGTestOutcome TGFlattenStoryTestFlattenExposesPrivacyUserIdLists(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDStory *selected = TGStoryTestStoryObject(TDFixtureJSON(@"story", @{
		@"id" : @901,
		@"poster_chat_id" : @2001,
		@"poster_id" : TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @1001}),
		@"content" : TDFixtureJSON(@"storyContentLive", @{}),
		@"privacy_settings" : TDFixtureJSON(@"storyPrivacySettingsSelectedUsers", @{
			@"user_ids" : @[@11, @12],
		}),
	}));
	TGTestExpectEqualInteger(&outcome, TGStoryPrivacySelectedUserIdsOf(selected).count, 2,
			"a storyPrivacySettingsSelectedUsers story must expose its user_ids as the selected ids");
	TGTestExpectEqualInteger(&outcome, TGStoryPrivacyExceptUserIdsOf(selected).count, 0,
			"a storyPrivacySettingsSelectedUsers story must expose no excluded ids, not crash");

	TDStory *contacts = TGStoryTestStoryObject(TDFixtureJSON(@"story", @{
		@"id" : @902,
		@"poster_chat_id" : @2001,
		@"poster_id" : TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @1001}),
		@"content" : TDFixtureJSON(@"storyContentLive", @{}),
		@"privacy_settings" : TDFixtureJSON(@"storyPrivacySettingsContacts", @{
			@"except_user_ids" : @[@21],
		}),
	}));
	TGTestExpectEqualInteger(&outcome, TGStoryPrivacyExceptUserIdsOf(contacts).count, 1,
			"a storyPrivacySettingsContacts story must expose its except_user_ids as the excluded ids");
	TGTestExpectEqualInteger(&outcome, TGStoryPrivacySelectedUserIdsOf(contacts).count, 0,
			"a storyPrivacySettingsContacts story must expose no selected ids, not crash");

	return outcome;
}
