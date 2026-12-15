#import "tg_debug_scheme_tests.h"
#import "../../src/App/TGDebugScheme.h"

TGTestOutcome TGDebugSchemeTestPicksTheSchemeOfTheHarnessEntry(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *types = @[
		@{ @"CFBundleURLName" : @"com.example.other", @"CFBundleURLSchemes" : @[ @"tgother" ] },
		@{ @"CFBundleURLName" : @"com.kern0x1b.telegram.devrun", @"CFBundleURLSchemes" : @[ @"telegramdev" ] },
	];

	TGTestExpectTrue(&outcome, [TGDebugURLSchemeFromURLTypes(types) isEqualToString:@"telegramdev"],
			"the scheme is read from the entry named for the harness, not from the first entry in the list");

	return outcome;
}

TGTestOutcome TGDebugSchemeTestFirstSchemeOfTheEntryWins(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *types = @[
		@{ @"CFBundleURLName" : @"com.kern0x1b.telegram.devrun",
		   @"CFBundleURLSchemes" : @[ @"telegramdemo", @"telegramdev" ] },
	];

	TGTestExpectTrue(&outcome, [TGDebugURLSchemeFromURLTypes(types) isEqualToString:@"telegramdemo"],
			"an entry with several schemes gives its first one, the one the Info.plist lists first");

	return outcome;
}

TGTestOutcome TGDebugSchemeTestNoHarnessEntryGivesNil(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *types = @[
		@{ @"CFBundleURLName" : @"com.example.other", @"CFBundleURLSchemes" : @[ @"tgother" ] },
	];

	TGTestExpectTrue(&outcome, TGDebugURLSchemeFromURLTypes(types) == nil,
			"a bundle with no harness entry has no debug scheme, so no URL is routed to the harness");

	return outcome;
}

TGTestOutcome TGDebugSchemeTestMissingOrEmptyTypesGiveNil(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGDebugURLSchemeFromURLTypes(nil) == nil,
			"a bundle without CFBundleURLTypes gives no debug scheme and does not crash");
	TGTestExpectTrue(&outcome, TGDebugURLSchemeFromURLTypes(@[]) == nil,
			"an empty CFBundleURLTypes gives no debug scheme");

	return outcome;
}

TGTestOutcome TGDebugSchemeTestEntryWithoutSchemesGivesNil(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *types = @[
		@{ @"CFBundleURLName" : @"com.kern0x1b.telegram.devrun" },
		@{ @"CFBundleURLName" : @"com.kern0x1b.telegram.devrun", @"CFBundleURLSchemes" : @"telegramdev" },
	];

	TGTestExpectTrue(&outcome, TGDebugURLSchemeFromURLTypes(types) == nil,
			"a harness entry without a schemes array, or with a schemes value that is not an array, gives no scheme");

	return outcome;
}
