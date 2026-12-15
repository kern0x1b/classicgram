#import "tg_story_forward_tests.h"
#import "TDFixtures.h"
#import "TDLib.h"
#import "../../src/TDLibClient/TGStoryForward.h"

TGTestOutcome TGStoryForwardTestKeepsMessageForward(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDPublicForward *forward = [TDPublicForward objectWithJSON:TDFixtureJSON(@"publicForwardMessage", @{
		@"message" : TDFixtureJSON(@"message", @{ @"chat_id" : @4004, @"date" : @1700000100 }),
	})];
	NSArray<TGStoryForward *> *models = [TGStoryForward forwardsOfPublicForwards:@[ forward ]];

	TGTestExpectEqualInteger(&outcome, models.count, 1, "a message forward becomes one row");
	TGTestExpectEqualLongLong(&outcome, models.firstObject.chatId, 4004, "a message forward keeps its chat");
	TGTestExpectEqualInteger(&outcome, models.firstObject.date, 1700000100, "a message forward keeps its date");
	TGTestExpectTrue(&outcome, !models.firstObject.isStory, "a message forward is not a story");

	return outcome;
}

TGTestOutcome TGStoryForwardTestKeepsStoryForward(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDPublicForward *forward = [TDPublicForward objectWithJSON:TDFixtureJSON(@"publicForwardStory", @{
		@"story" : TDFixtureJSON(@"story", @{ @"id" : @9, @"poster_chat_id" : @5005, @"date" : @1700000200 }),
	})];
	NSArray<TGStoryForward *> *models = [TGStoryForward forwardsOfPublicForwards:@[ forward ]];

	TGTestExpectEqualInteger(&outcome, models.count, 1, "a story forward becomes one row");
	TGTestExpectEqualLongLong(&outcome, models.firstObject.storyId, 9, "a story forward keeps the story id");
	TGTestExpectEqualLongLong(&outcome, models.firstObject.chatId, 5005, "a story forward keeps the poster chat");
	TGTestExpectTrue(&outcome, models.firstObject.isStory, "a story forward is a story");

	return outcome;
}

TGTestOutcome TGStoryForwardTestDropsEmptyForwards(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDPublicForward *storyWithoutId = [TDPublicForward objectWithJSON:TDFixtureJSON(@"publicForwardStory", @{
		@"story" : TDFixtureJSON(@"story", @{ @"poster_chat_id" : @5005 }),
	})];
	TGTestExpectEqualInteger(&outcome, [TGStoryForward forwardsOfPublicForwards:@[ storyWithoutId ]].count, 0,
			"a story forward with no story id must not become a row");
	TGTestExpectEqualInteger(&outcome, [TGStoryForward forwardsOfPublicForwards:nil].count, 0,
			"a missing forward list must yield no rows");

	return outcome;
}
