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
