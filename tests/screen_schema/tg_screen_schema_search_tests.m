#import "tg_screen_schema_search_tests.h"
#import <Foundation/Foundation.h>
#import "TGTableScreen.h"

TGTestOutcome TGScreenSchemaSearchTestQueries(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *screen = [TGTableScreen screenWithTitle:@"Search" copiedText:nil
		fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem,
			TGTableAppearKeep, 8, 1, 44)];
	TGTestExpectTrue(&outcome, screen.searchChanged == nil, "a screen has no search unless it names one");

	__block NSString *query = nil;
	screen.searchPlaceholder = @"Search members";
	screen.searchChanged = ^(NSString *text) { query = text; };
	screen.searchChanged(@"ann");
	TGTestExpectTrue(&outcome, [query isEqualToString:@"ann"] && [screen.searchPlaceholder isEqualToString:@"Search members"],
		"a search reports each query to its block and keeps its placeholder");

	return outcome;
}
