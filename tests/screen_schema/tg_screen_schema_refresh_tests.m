#import "tg_screen_schema_refresh_tests.h"
#import <Foundation/Foundation.h>
#import "TGTableScreen.h"

TGTestOutcome TGScreenSchemaRefreshTestAction(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *screen = [TGTableScreen screenWithTitle:@"Refresh" copiedText:nil
		fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem,
			TGTableAppearKeep, 8, 1, 44)];
	TGTestExpectTrue(&outcome, screen.refreshAction == nil, "a screen cannot be refreshed unless it names an action");

	__block NSInteger pulls = 0;
	screen.refreshAction = ^{ pulls++; };
	screen.refreshAction();
	screen.refreshAction();
	TGTestExpectTrue(&outcome, pulls == 2, "a refresh runs its action each time the table is pulled down");

	return outcome;
}
