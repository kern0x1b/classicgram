#import "tg_screen_schema_edit_tests.h"
#import <Foundation/Foundation.h>
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"

static NSArray *TGScreenSchemaEditIdentifiers(TGTableSection *section) {
	NSMutableArray *identifiers = [NSMutableArray array];
	for (TGTableRow *row in section.rows)
		[identifiers addObject:row.identifier];
	return identifiers;
}

TGTestOutcome TGScreenSchemaEditTestMovesAndRemovesRows(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableSection *section = [TGTableSection sectionWithIdentifier:@"tiers" header:nil footer:nil];
	[section addRows:@[
		[TGTableRow valueRowWithIdentifier:@"a" title:@"A" detail:nil copyable:NO],
		[TGTableRow valueRowWithIdentifier:@"b" title:@"B" detail:nil copyable:NO],
		[TGTableRow valueRowWithIdentifier:@"c" title:@"C" detail:nil copyable:NO]
	]];
	[section moveRowFromIndex:0 toIndex:2];
	NSArray *moved = @[ @"b", @"c", @"a" ];
	TGTestExpectTrue(&outcome, [TGScreenSchemaEditIdentifiers(section) isEqualToArray:moved],
		"a row moved to a later index lands there after the rows behind it shift up");
	[section moveRowFromIndex:2 toIndex:0];
	NSArray *restored = @[ @"a", @"b", @"c" ];
	TGTestExpectTrue(&outcome, [TGScreenSchemaEditIdentifiers(section) isEqualToArray:restored],
		"a row moved to an earlier index lands there and the rows in between shift down");
	[section removeRowAtIndex:1];
	NSArray *remaining = @[ @"a", @"c" ];
	TGTestExpectTrue(&outcome, [TGScreenSchemaEditIdentifiers(section) isEqualToArray:remaining],
		"a removed row leaves the rows around it in order");

	return outcome;
}

TGTestOutcome TGScreenSchemaEditTestEditableScreen(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *screen = [TGTableScreen screenWithTitle:@"Edit" copiedText:nil
		fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem,
			TGTableAppearKeep, 8, 1, 44)];
	TGTestExpectTrue(&outcome, !screen.editable, "a screen is not editable unless it says so");
	screen.editable = YES;
	TGTestExpectTrue(&outcome, screen.editable, "an editable screen keeps its flag");

	return outcome;
}
