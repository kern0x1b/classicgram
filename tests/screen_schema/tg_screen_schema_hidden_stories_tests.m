#import "tg_screen_schema_hidden_stories_tests.h"
#import <Foundation/Foundation.h>
#import "TGHiddenStoriesDataSource.h"
#import "TGHiddenStoriesScreen.h"
#import "TGStrings.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"

static TGHiddenStoriesDataSource *TGScreenSchemaHiddenStoriesSource(NSArray *posters) {
	TGHiddenStoriesDataSource *source = [[TGHiddenStoriesDataSource alloc] init];
	source.posters = [posters mutableCopy];
	source.loaded = YES;
	return source;
}

TGTestOutcome TGScreenSchemaHiddenStoriesTestScreen(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGHiddenStoriesDataSource *loading = [[TGHiddenStoriesDataSource alloc] init];
	loading.posters = [NSMutableArray array];
	TGTableScreen *screen = TGHiddenStoriesScreenBuild(loading);
	TGTestExpectTrue(&outcome, [screen.title isEqualToString:TGStr_Story_Privacy_HideMyStoriesFrom()],
		"the hidden stories screen is titled with the official title");
	TGTestExpectTrue(&outcome, [loading isLoading] && ![loading loadFailed],
		"a screen whose posters have not loaded is loading, not failed");

	TGHiddenStoriesDataSource *failed = [[TGHiddenStoriesDataSource alloc] init];
	failed.posters = [NSMutableArray array];
	failed.loaded = YES;
	failed.loadFailed = YES;
	TGTestExpectTrue(&outcome, ![failed isLoading] && [failed loadFailed],
		"a screen whose posters did not load is failed, not loading");

	return outcome;
}

TGTestOutcome TGScreenSchemaHiddenStoriesTestNames(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *posters = @[ @{ @"name" : @"Alice", @"id" : @55, @"isChat" : @YES }, @{ @"id" : @56 } ];
	NSArray *rows = [TGScreenSchemaHiddenStoriesSource(posters) posterRows];
	TGTestExpectTrue(&outcome, rows.count == 2, "each hidden poster is one row");
	TGTableRow *named = rows.count ? rows[0] : nil;
	TGTableRow *nameless = rows.count > 1 ? rows[1] : nil;
	TGTestExpectTrue(&outcome, [named.title isEqualToString:@"Alice"], "a named poster keeps its name");
	TGTestExpectTrue(&outcome, [nameless.title isEqualToString:TGStr_User_DeletedAccount()],
		"a poster with no name reads as a deleted account, not as a blank row");

	return outcome;
}
