#import "tg_screen_schema_header_tests.h"
#import <Foundation/Foundation.h>
#import "TGTableScreen.h"

TGTestOutcome TGScreenSchemaHeaderTestIntro(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *screen = [TGTableScreen screenWithTitle:@"Intro" copiedText:nil
		fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem,
			TGTableAppearKeep, 8, 1, 44)];
	TGTestExpectTrue(&outcome, screen.intro == nil, "a screen has no intro unless it gives one");

	screen.intro = @"Your clock follows the zone you pick.";
	TGTestExpectTrue(&outcome, [screen.intro isEqualToString:@"Your clock follows the zone you pick."],
		"an intro keeps its text for the table header");

	return outcome;
}
