#import "tg_flatten_story_tests.h"
#import "TDFixtures.h"
#import <Foundation/Foundation.h>
#import "../../src/TDLibClient/TGStoryDerivation.h"
#import "../../src/TDLibClient/TGStoryItem.h"
#import "../../src/TDLibClient/TGStoryAlbumItem.h"
#import "TDStory.h"
#import "TDStoryAlbum.h"
#import "TDLib.h"
#import "TDMessageSender.h"
#import "TDReactionType.h"

static TDStory *TGStoryTestStoryObject(NSDictionary *raw) {
	NSMutableDictionary *typed = [NSMutableDictionary dictionaryWithDictionary:raw ?: @{}];
	typed[@"@type"] = @"story";
	return [TDStory objectWithJSON:typed];
}

static TGStoryItem *TGStoryTestItem(NSDictionary *raw) {
	return [TGStoryItem itemWithStory:TGStoryTestStoryObject(raw)];
}

static NSArray *TGStoryTestItems(NSArray *list) {
	NSMutableArray *stories = [NSMutableArray array];
	for (id one in list) {
		TDStory *story = [one isKindOfClass:[NSDictionary class]] ? [TDStory objectWithJSON:one] : nil;
		if (story)
			[stories addObject:story];
	}
	return [TGStoryItem itemsWithStories:stories];
}

static TGStoryAlbumItem *TGStoryTestAlbum(NSDictionary *raw) {
	return [TGStoryAlbumItem itemWithAlbum:[TDStoryAlbum objectWithJSON:raw]];
}

static int64_t TGStoryTestSenderId(NSDictionary *raw) {
	return TGStorySenderIdOf([TDMessageSender objectWithJSON:raw]);
}

static NSString *TGStoryTestReactionEmoji(NSDictionary *raw) {
	return TGStoryReactionEmojiOf([TDReactionType objectWithJSON:raw]);
}

TGTestOutcome TGFlattenStoryTestFlattensPhotoStory(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *raw = TDFixtureJSON(@"story", @{
		@"id" : @777,
		@"poster_chat_id" : @2001,
		@"poster_id" : TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @1001}),
		@"date" : @1700000000,
		@"caption" : TDFixtureJSON(@"formattedText", @{ @"text" : @"hi there"}),
		@"content" : TDFixtureJSON(@"storyContentPhoto", @{
			@"photo" : TDFixtureJSON(@"photo", @{
				@"sizes" : @[
					TDFixtureJSON(@"photoSize", @{ @"photo" : TDFixtureJSON(@"file", @{ @"id" : @55})}),
					TDFixtureJSON(@"photoSize", @{ @"photo" : TDFixtureJSON(@"file", @{ @"id" : @66})}),
				],
			}),
		}),
		@"privacy_settings" : TDFixtureJSON(@"storyPrivacySettingsEveryone", @{ @"except_user_ids" : @[]}),
	});

	TGStoryItem *item = TGStoryTestItem(raw);

	TGTestExpectTrue(&outcome, item != nil,
			"a well-formed photo story must become an item, not nil");
	TGTestExpectEqualInteger(&outcome, item.identifier, 777,
			"a story's identifier must round-trip");
	TGTestExpectTrue(&outcome, item.kind == TGStoryItemKindPhoto,
			"a storyContentPhoto must become the photo kind");
	TGTestExpectEqualLongLong(&outcome, item.chatId, 2001,
			"a story's chat id must be its poster chat id");
	TGTestExpectEqualInteger(&outcome, item.date, 1700000000,
			"a story's date must round-trip");
	TGTestExpectTrue(&outcome, [item.caption isEqualToString:@"hi there"],
			"a story's caption text must round-trip");

	return outcome;
}

TGTestOutcome TGFlattenStoryTestFlattensVideoStory(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *raw = TDFixtureJSON(@"story", @{
		@"id" : @778,
		@"poster_chat_id" : @2001,
		@"poster_id" : TDFixtureJSON(@"messageSenderChat", @{ @"chat_id" : @3001}),
		@"date" : @1700000001,
		@"content" : TDFixtureJSON(@"storyContentVideo", @{
			@"video" : TDFixtureJSON(@"storyVideo", @{
				@"video" : TDFixtureJSON(@"file", @{ @"id" : @88}),
				@"duration" : @9.5,
				@"width" : @1080,
				@"height" : @1920,
				@"thumbnail" : TDFixtureJSON(@"thumbnail", @{ @"file" : TDFixtureJSON(@"file", @{ @"id" : @89})}),
			}),
		}),
	});

	TGStoryItem *item = TGStoryTestItem(raw);

	TGTestExpectTrue(&outcome, item.kind == TGStoryItemKindVideo,
			"a storyContentVideo must become the video kind");
	TGTestExpectEqualInteger(&outcome, item.identifier, 778,
			"a video story's identifier must round-trip");

	return outcome;
}

TGTestOutcome TGFlattenStoryTestFlattensLiveStory(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *raw = TDFixtureJSON(@"story", @{
		@"id" : @779,
		@"poster_chat_id" : @2001,
		@"content" : TDFixtureJSON(@"storyContentLive", @{}),
	});

	TGStoryItem *item = TGStoryTestItem(raw);

	TGTestExpectTrue(&outcome, item.kind == TGStoryItemKindLive,
			"a storyContentLive must become the live kind");

	return outcome;
}

TGTestOutcome TGFlattenStoryTestMissingIdReturnsNil(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGStoryTestItem(nil) == nil,
			"a nil raw story must become nil, not crash");
	TGTestExpectTrue(&outcome, TGStoryTestItem(@{@"poster_chat_id" : @2001}) == nil,
			"a story dictionary with no id must become nil");

	return outcome;
}

TGTestOutcome TGFlattenStoryTestArrayDropsInvalidEntries(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *list = @[
		TDFixtureJSON(@"story", @{ @"id" : @900, @"content" : TDFixtureJSON(@"storyContentLive", @{})}),
		@{@"poster_chat_id" : @2001},
		@"garbage",
		TDFixtureJSON(@"story", @{ @"id" : @901, @"content" : TDFixtureJSON(@"storyContentLive", @{})}),
	];

	NSArray *items = TGStoryTestItems(list);

	TGTestExpectEqualInteger(&outcome, items.count, 2,
			"entries missing an id or of the wrong type must be dropped from the item array");
	TGTestExpectEqualInteger(&outcome, ((TGStoryItem *)items[0]).identifier, 900,
			"surviving entries must keep their original relative order");
	TGTestExpectEqualInteger(&outcome, ((TGStoryItem *)items[1]).identifier, 901,
			"the second surviving entry must follow the first");

	NSArray *empty = TGStoryTestItems(nil);
	TGTestExpectEqualInteger(&outcome, empty.count, 0,
			"a nil list must become an empty array, not crash");

	return outcome;
}

TGTestOutcome TGFlattenStoryTestAlbumFlattensValid(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGStoryAlbumItem *album = TGStoryTestAlbum(TDFixtureJSON(@"storyAlbum", @{ @"id" : @55, @"name" : @"Trips"}));

	TGTestExpectEqualInteger(&outcome, album.identifier, 55,
			"a story album's id must round-trip");
	TGTestExpectTrue(&outcome, [album.name isEqualToString:@"Trips"],
			"a story album's name must round-trip");

	return outcome;
}

TGTestOutcome TGFlattenStoryTestAlbumMissingIdReturnsNil(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGStoryTestAlbum(@{@"name" : @"Untitled"}) == nil,
			"a story album with no id must become nil, not fabricate one");
	TGTestExpectTrue(&outcome, TGStoryTestAlbum(nil) == nil,
			"a nil raw album must become nil, not crash");

	return outcome;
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

TGTestOutcome TGFlattenStoryTestFlattenCarriesTheAlbumPermission(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGStoryItem *allowed = TGStoryTestItem(@{
		@"id" : @7,
		@"can_be_added_to_album" : @YES,
		@"can_be_deleted" : @YES
	});
	TGTestExpectTrue(&outcome, allowed.canAddToAlbum,
			"a story the server says may be added to an album says so on the item");

	TGStoryItem *refused = TGStoryTestItem(@{@"id" : @7, @"can_be_added_to_album" : @NO});
	TGTestExpectTrue(&outcome, !refused.canAddToAlbum,
			"a story that may not be added to an album must not offer the action");

	TGStoryItem *silent = TGStoryTestItem(@{@"id" : @7});
	TGTestExpectTrue(&outcome, !silent.canAddToAlbum,
			"a story with no permission reads as not allowed");

	return outcome;
}
