#import "tg_story_helpers_tests.h"
#import "../../src/Companions/TGStoryHelpers.h"
#import "../../src/Companions/TGStoryPoster.h"
#import "TDChatActiveStories.h"

static TDChatActiveStories *TGStoryHelpersTestActive(NSArray *storyIds, BOOL archived, NSInteger order) {
	NSMutableArray *stories = [NSMutableArray array];
	for (NSNumber *storyId in storyIds)
		[stories addObject:@{
			@"@type" : @"storyInfo",
			@"story_id" : storyId,
			@"date" : @0,
			@"is_for_close_friends" : @NO,
			@"is_live" : @NO,
		}];
	return [TDChatActiveStories objectWithJSON:@{
		@"@type" : @"chatActiveStories",
		@"chat_id" : @77,
		@"list" : @{@"@type" : archived ? @"storyListArchive" : @"storyListMain"},
		@"order" : @(order),
		@"can_be_archived" : @NO,
		@"max_read_story_id" : @0,
		@"stories" : stories,
	}];
}

TGTestOutcome TGStoryHelpersTestAgeTextIsEmptyWithoutADate(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [TGStoryAgeText(0) isEqualToString:@""],
			"a story with no date shows no age rather than the epoch");
	TGTestExpectTrue(&outcome, [TGStoryAgeText(-1) isEqualToString:@""],
			"a negative date is no date");
	TGTestExpectTrue(&outcome, TGStoryAgeText((int)time(NULL)).length > 0,
			"a story posted now has an age to show");

	return outcome;
}

TGTestOutcome TGStoryHelpersTestPosterEntryCarriesEveryStoryId(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGStoryPoster *entry = [TGStoryPoster posterForChatId:77 title:@"Ada" active:TGStoryHelpersTestActive(@[ @3, @5, @8 ], NO, 9)];
	TGTestExpectTrue(&outcome, entry != nil, "a poster with stories has an entry");
	TGTestExpectTrue(&outcome, entry.chatId == 77, "the entry keeps the chat id");
	TGTestExpectTrue(&outcome, [entry.title isEqualToString:@"Ada"], "the entry keeps the title");
	TGTestExpectTrue(&outcome, entry.order == 9, "the entry keeps the server's order");
	TGTestExpectTrue(&outcome,
			[entry.storyIds isEqualToArray:(@[ @3, @5, @8 ])],
			"every story id is carried, in the order the server sent them");

	return outcome;
}

TGTestOutcome TGStoryHelpersTestPosterEntryRefusesArchivedAndEmptyPosters(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
			[TGStoryPoster posterForChatId:77 title:@"Ada" active:TGStoryHelpersTestActive(@[ @3 ], YES, 0)] == nil,
			"an archived poster never reaches the tray");
	TGTestExpectTrue(&outcome, [TGStoryPoster posterForChatId:77 title:@"Ada" active:TGStoryHelpersTestActive(@[], NO, 0)] == nil,
			"a poster with no stories has no entry");
	TGTestExpectTrue(&outcome, [TGStoryPoster posterForChatId:77 title:@"Ada" active:nil] == nil,
			"a nil active-stories reply has no entry");

	return outcome;
}
