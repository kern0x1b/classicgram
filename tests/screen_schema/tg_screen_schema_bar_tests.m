#import "tg_screen_schema_bar_tests.h"
#import <Foundation/Foundation.h>
#import "TGTableScreen.h"

TGTestOutcome TGScreenSchemaBarTestItems(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *screen = [TGTableScreen screenWithTitle:@"Bar" copiedText:nil
		fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem,
			TGTableAppearKeep, 8, 1, 44)];
	TGTestExpectTrue(&outcome, screen.rightBarAction == nil && screen.leftBarAction == nil,
		"a screen has no bar items unless it names them");

	__block NSUInteger rightCalls = 0;
	screen.rightBarTitle = @"Save";
	screen.rightBarAction = ^{ rightCalls++; };
	screen.rightBarAction();
	TGTestExpectTrue(&outcome, [screen.rightBarTitle isEqualToString:@"Save"] && rightCalls == 1,
		"a right bar item keeps its title and runs its action");

	__block NSUInteger leftCalls = 0;
	screen.leftBarTitle = @"Cancel";
	screen.leftBarAction = ^{ leftCalls++; };
	screen.leftBarAction();
	TGTestExpectTrue(&outcome, [screen.leftBarTitle isEqualToString:@"Cancel"] && leftCalls == 1,
		"a left bar item keeps its title and runs its action");

	return outcome;
}
