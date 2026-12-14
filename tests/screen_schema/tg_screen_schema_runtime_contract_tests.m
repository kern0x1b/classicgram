#import "tg_screen_schema_runtime_contract_tests.h"
#import <UIKit/UIKit.h>
#import "TGTableScreen.h"
#import "TGTableScreenLayout.h"

static TGTableScreen *TGScreenSchemaRuntimeTestScreen(void) {
	return [TGTableScreen screenWithTitle:@"Title" copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearReload, 8, 1, 44)];
}

TGTestOutcome TGScreenSchemaRuntimeTestBackgroundDefaultsToNil(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *screen = TGScreenSchemaRuntimeTestScreen();
	TGTestExpectTrue(&outcome, screen.background == nil, "a screen has no background unless its spec sets one");
	UIColor *fallback = [UIColor whiteColor];
	TGTestExpectTrue(&outcome, TGTableScreenBackgroundColour(screen, fallback) == fallback,
		"without a background the table keeps the style's colour");
	return outcome;
}

TGTestOutcome TGScreenSchemaRuntimeTestBackgroundReplacesTheFallback(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *screen = TGScreenSchemaRuntimeTestScreen();
	screen.background = [UIColor clearColor];
	UIColor *fallback = [UIColor whiteColor];
	TGTestExpectTrue(&outcome, TGTableScreenBackgroundColour(screen, fallback) == [UIColor clearColor],
		"a clear background replaces the style's colour on the table");
	return outcome;
}
