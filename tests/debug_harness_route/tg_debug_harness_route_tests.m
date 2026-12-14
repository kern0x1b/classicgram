#import "tg_debug_harness_route_tests.h"
#import "../../src/App/TGDebugHarnessRoute.h"

static TGDebugHarnessRoute TGRouteForText(NSString *text) {
	return TGDebugHarnessRouteForURL([NSURL URLWithString:text], @"telegramdev");
}

TGTestOutcome TGDebugHarnessRouteTestOpensTheStickersScreen(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
		TGRouteForText(@"telegramdev://stickers") == TGDebugHarnessRouteOpenStickers,
		"telegramdev://stickers opens the stickers screen");
	TGTestExpectTrue(&outcome,
		TGRouteForText(@"telegramdev://stickers/") == TGDebugHarnessRouteOpenStickers,
		"a trailing slash does not add an argument to the stickers screen");

	return outcome;
}

TGTestOutcome TGDebugHarnessRouteTestRejectsUnknownHostsCaseAndExtraSegments(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
		TGRouteForText(@"telegramdev://unknown") == TGDebugHarnessRouteNone,
		"an unknown host has no action");
	TGTestExpectTrue(&outcome,
		TGRouteForText(@"telegramdev://STICKERS") == TGDebugHarnessRouteNone,
		"the command host is case sensitive");
	TGTestExpectTrue(&outcome,
		TGRouteForText(@"telegramdev://Stickers") == TGDebugHarnessRouteNone,
		"a capitalized command host is not recognized");
	TGTestExpectTrue(&outcome,
		TGRouteForText(@"telegramdev://stickers/trending") == TGDebugHarnessRouteNone,
		"the stickers screen takes no extra segment");
	TGTestExpectTrue(&outcome,
		TGRouteForText(@"telegramdev://stickers/1/2") == TGDebugHarnessRouteNone,
		"two extra segments do not open the stickers screen");
	TGTestExpectTrue(&outcome,
		TGRouteForText(@"https://stickers") == TGDebugHarnessRouteNone,
		"the stickers screen is only reachable over the debug scheme");
	TGTestExpectTrue(&outcome,
		TGRouteForText(@"telegramdev://") == TGDebugHarnessRouteNone,
		"a debug URL without a host has no action");

	return outcome;
}

TGTestOutcome TGDebugHarnessRouteTestKeepsEveryExistingCommand(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
		TGRouteForText(@"telegramdev://tab/2") == TGDebugHarnessRouteCommand,
		"the tab command keeps its action");
	TGTestExpectTrue(&outcome,
		TGRouteForText(@"telegramdev://chatindex/3") == TGDebugHarnessRouteCommand,
		"the chatindex command keeps its action");
	TGTestExpectTrue(&outcome,
		TGRouteForText(@"telegramdev://touch/10/20") == TGDebugHarnessRouteCommand,
		"the touch command keeps its action");
	TGTestExpectTrue(&outcome,
		TGRouteForText(@"telegramdev://tap/1/2") == TGDebugHarnessRouteCommand,
		"the row tap command keeps its action");
	TGTestExpectTrue(&outcome,
		TGRouteForText(@"telegramdev://clearpositions") == TGDebugHarnessRouteCommand,
		"the clearpositions command keeps its action");

	return outcome;
}
