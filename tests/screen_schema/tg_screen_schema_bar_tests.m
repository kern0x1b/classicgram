#import "tg_screen_schema_bar_tests.h"
#import <Foundation/Foundation.h>
#import "TGTableScreen.h"
#import "TGTableBarItem.h"

TGTestOutcome TGScreenSchemaBarTestItems(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *screen = [TGTableScreen screenWithTitle:@"Bar" copiedText:nil
		fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem,
			TGTableAppearKeep, 8, 1, 44)];
	TGTestExpectTrue(&outcome, screen.rightBarItems.count == 0 && screen.leftBarItems.count == 0,
		"a screen has no bar items unless it names them");

	__block NSUInteger rightCalls = 0;
	TGTableBarItem *save = [TGTableBarItem barItem];
	save.title = @"Save";
	save.action = ^{ rightCalls++; };
	screen.rightBarItems = @[ save ];
	((TGTableBarItem *)screen.rightBarItems[0]).action();
	TGTestExpectTrue(&outcome, screen.rightBarItems.count == 1 && [((TGTableBarItem *)screen.rightBarItems[0]).title isEqualToString:@"Save"] && rightCalls == 1,
		"a right bar item keeps its title and runs its action");

	__block NSUInteger leftCalls = 0;
	TGTableBarItem *cancel = [TGTableBarItem barItem];
	cancel.title = @"Cancel";
	cancel.action = ^{ leftCalls++; };
	screen.leftBarItems = @[ cancel ];
	((TGTableBarItem *)screen.leftBarItems[0]).action();
	TGTestExpectTrue(&outcome, screen.leftBarItems.count == 1 && [((TGTableBarItem *)screen.leftBarItems[0]).title isEqualToString:@"Cancel"] && leftCalls == 1,
		"a left bar item keeps its title and runs its action");

	return outcome;
}
