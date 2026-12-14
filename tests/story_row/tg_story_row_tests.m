#import "tg_story_row_tests.h"
#import "TDFixtures.h"
#import "TDLib.h"
#import "../../src/Model/TGStoryRow.h"
#import "../../src/TDLibClient/TGStoryDerivation.h"

static TDStory *TGStoryRowTestStory(NSDictionary *raw) {
	NSMutableDictionary *typed = [NSMutableDictionary dictionaryWithDictionary:raw ?: @{}];
	typed[@"@type"] = @"story";
	return [TDStory objectWithJSON:typed];
}

TGTestOutcome TGStoryRowTestKeepsIdentityAndDate(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGStoryRow *row = [[TGStoryRow alloc] initWithStory:TGStoryRowTestStory(@{
		@"id" : @7,
		@"poster_chat_id" : @2001,
		@"date" : @1700000000,
	})];

	TGTestExpectEqualLongLong(&outcome, row.storyId, 7, "a story keeps its id");
	TGTestExpectEqualLongLong(&outcome, row.chatId, 2001, "a story keeps its poster chat");
	TGTestExpectEqualInteger(&outcome, row.date, 1700000000, "a story keeps its date");
	TGTestExpectEqualInteger(&outcome, row.caption.length, 0, "a story without a caption has an empty caption");

	return outcome;
}

TGTestOutcome TGStoryRowTestKindFollowsContent(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGStoryRow *photo = [[TGStoryRow alloc] initWithStory:TGStoryRowTestStory(@{
		@"id" : @1,
		@"content" : TDFixtureJSON(@"storyContentPhoto", @{ @"photo" : @{} }),
	})];
	TGStoryRow *video = [[TGStoryRow alloc] initWithStory:TGStoryRowTestStory(@{
		@"id" : @2,
		@"content" : TDFixtureJSON(@"storyContentVideo", @{}),
	})];
	TGStoryRow *live = [[TGStoryRow alloc] initWithStory:TGStoryRowTestStory(@{
		@"id" : @3,
		@"content" : TDFixtureJSON(@"storyContentLive", @{}),
	})];

	TGTestExpectTrue(&outcome, photo.contentKind == TDStoryContentKindStoryContentPhoto,
			"a photo story keeps the photo content kind");
	TGTestExpectTrue(&outcome, video.contentKind == TDStoryContentKindStoryContentVideo,
			"a video story keeps the video content kind");
	TGTestExpectTrue(&outcome, live.contentKind == TDStoryContentKindStoryContentLive,
			"a live story keeps the live content kind");

	return outcome;
}

TGTestOutcome TGStoryRowTestDropsStoriesWithoutId(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectEqualInteger(&outcome,
			[TGStoryRow rowsOfStories:@[ TGStoryRowTestStory(@{ @"poster_chat_id" : @2001 }) ]].count, 0,
			"a story with no id must not become a row");
	TGTestExpectEqualInteger(&outcome, [TGStoryRow rowsOfStories:nil].count, 0,
			"a missing story list must yield no rows");

	return outcome;
}

TGTestOutcome TGStoryRowTestKeepsAlbumPermission(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
			[TGStoryRow rowsOfStories:@[ TGStoryRowTestStory(@{ @"id" : @7, @"can_be_added_to_album" : @YES }) ]].firstObject.canAddToAlbum,
			"a story that can join an album keeps the permission");
	TGTestExpectTrue(&outcome,
			![TGStoryRow rowsOfStories:@[ TGStoryRowTestStory(@{ @"id" : @7, @"can_be_added_to_album" : @NO }) ]].firstObject.canAddToAlbum,
			"a story that cannot join an album keeps the refusal");

	return outcome;
}

TGTestOutcome TGStoryRowTestPrivacyUserIdLists(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDStory *selected = TGStoryRowTestStory(@{
		@"id" : @1,
		@"privacy_settings" : TDFixtureJSON(@"storyPrivacySettingsSelectedUsers", @{ @"user_ids" : @[ @1001, @1002 ] }),
	});
	TDStory *contacts = TGStoryRowTestStory(@{
		@"id" : @2,
		@"privacy_settings" : TDFixtureJSON(@"storyPrivacySettingsContacts", @{ @"except_user_ids" : @[ @3003 ] }),
	});

	TGTestExpectEqualInteger(&outcome, [TGStoryPrivacySelectedUserIdsOf(selected) count], 2,
			"selected users must be listed for a selected-users story");
	TGTestExpectEqualInteger(&outcome, [TGStoryPrivacyExceptUserIdsOf(contacts) count], 1,
			"excepted users must be listed for a contacts story");
	TGTestExpectEqualInteger(&outcome, [TGStoryPrivacySelectedUserIdsOf(contacts) count], 0,
			"a contacts story has no selected users");

	return outcome;
}
