#import "tg_screen_schema_text_tests.h"
#import <Foundation/Foundation.h>
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableScreenLayout.h"
#import "TGTableSection.h"

static TGTableScreen *TGScreenSchemaTextScreen(NSString *text) {
	TGTableScreen *screen = [TGTableScreen screenWithTitle:@"Text" copiedText:nil
		fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem,
			TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section = [TGTableSection sectionWithIdentifier:@"fields" header:nil footer:nil];
	[section addRow:[TGTableRow textRowWithIdentifier:@"name" title:@"Name" text:text placeholder:nil
		numeric:NO secure:NO changed:nil]];
	[screen addSection:section];
	return screen;
}

TGTestOutcome TGScreenSchemaTextTestRow(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	__block NSString *received = nil;
	TGTableRow *row = [TGTableRow textRowWithIdentifier:@"name" title:@"Name" text:@"Ann" placeholder:@"Your name"
		numeric:NO secure:NO changed:^(NSString *text) { received = text; }];
	TGTestExpectTrue(&outcome, row.kind == TGTableRowKindText && [row.textValue isEqualToString:@"Ann"]
		&& [row.placeholder isEqualToString:@"Your name"],
		"a text row keeps its text and its placeholder");
	TGTestExpectTrue(&outcome, !row.numericText && !row.secureText && row.action == nil,
		"a text row is a plain keyboard, not secure, and is not an action");
	row.textChanged(@"Bob");
	TGTestExpectTrue(&outcome, [received isEqualToString:@"Bob"], "a text row reports each edit to its change block");

	TGTableRow *pin = [TGTableRow textRowWithIdentifier:@"pin" title:@"PIN" text:nil placeholder:nil
		numeric:YES secure:YES changed:nil];
	TGTestExpectTrue(&outcome, pin.numericText && pin.secureText, "a text row takes a number pad and a secure flag");

	return outcome;
}

TGTestOutcome TGScreenSchemaTextTestChangesWhenTextChanges(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *before = TGScreenSchemaTextScreen(@"Ann");
	TGTableScreen *same = TGScreenSchemaTextScreen(@"Ann");
	TGTableScreen *after = TGScreenSchemaTextScreen(@"Bob");
	NSArray *removed = nil;
	NSArray *inserted = nil;
	NSArray *changed = nil;
	TGTestExpectTrue(&outcome, TGTableScreenRowChanges(before, same, &removed, &inserted, &changed)
		&& changed.count == 0, "a text row with the same text is not reloaded");
	TGTestExpectTrue(&outcome, TGTableScreenRowChanges(before, after, &removed, &inserted, &changed)
		&& changed.count == 1, "a text row whose text changed is reloaded in place");

	return outcome;
}

static TGTableScreen *TGScreenSchemaTextChainScreen(BOOL returnsToNext) {
	TGTableScreen *screen = [TGTableScreen screenWithTitle:@"Text" copiedText:nil
		fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem,
			TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section = [TGTableSection sectionWithIdentifier:@"fields" header:nil footer:nil];
	TGTableRow *row = [TGTableRow textRowWithIdentifier:@"name" title:@"Name" text:@"Ann" placeholder:nil
		numeric:NO secure:NO changed:nil];
	[section addRow:returnsToNext ? [row returningToNext] : row];
	[screen addSection:section];
	return screen;
}

TGTestOutcome TGScreenSchemaTextTestChainingFlags(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableRow *plain = [TGTableRow textRowWithIdentifier:@"name" title:@"Name" text:nil placeholder:nil
		numeric:NO secure:NO changed:nil];
	TGTestExpectTrue(&outcome, !plain.emailText && plain.textLimit == 0 && !plain.returnsToNext
		&& !plain.fillsRow && !plain.focusesOnShow && plain.submitAction == nil,
		"a text row has no email keyboard, limit, return chaining, full width, focus or submit until it asks for them");

	__block BOOL submitted = NO;
	TGTableRow *chained = [[[[[TGTableRow textRowWithIdentifier:@"mail" title:@"Mail" text:nil placeholder:nil
		numeric:NO secure:NO changed:nil] emailKeyboard] limitedToLength:32] returningToNext] fillingRow];
	[chained submittingWith:^{ submitted = YES; }];
	TGTestExpectTrue(&outcome, chained.emailText && chained.textLimit == 32 && chained.returnsToNext
		&& chained.fillsRow, "each text row option sets its own flag");
	chained.submitAction();
	TGTestExpectTrue(&outcome, submitted, "a submit block runs when its text row is submitted");

	return outcome;
}

TGTestOutcome TGScreenSchemaTextTestChangesWhenChainingChanges(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *before = TGScreenSchemaTextChainScreen(NO);
	TGTableScreen *same = TGScreenSchemaTextChainScreen(NO);
	TGTableScreen *after = TGScreenSchemaTextChainScreen(YES);
	NSArray *removed = nil;
	NSArray *inserted = nil;
	NSArray *changed = nil;
	TGTestExpectTrue(&outcome, TGTableScreenRowChanges(before, same, &removed, &inserted, &changed)
		&& changed.count == 0, "a text row with the same return key is not reloaded");
	TGTestExpectTrue(&outcome, TGTableScreenRowChanges(before, after, &removed, &inserted, &changed)
		&& changed.count == 1, "a text row whose return key changed is reloaded in place");

	return outcome;
}
