#import "tg_screen_schema_checked_tests.h"
#import <Foundation/Foundation.h>
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableScreenLayout.h"
#import "TGTableSection.h"

static TGTableScreen *TGScreenSchemaCheckedScreen(BOOL checked) {
	TGTableScreen *screen = [TGTableScreen screenWithTitle:@"Pick" copiedText:nil
		fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem,
			TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section = [TGTableSection sectionWithIdentifier:@"zones" header:nil footer:nil];
	[section addRow:[[TGTableRow valueRowWithIdentifier:@"utc" title:@"UTC" detail:nil copyable:NO] checkedWhen:checked]];
	[section addRow:[TGTableRow valueRowWithIdentifier:@"cet" title:@"CET" detail:nil copyable:NO]];
	[screen addSection:section];
	return screen;
}

TGTestOutcome TGScreenSchemaCheckedTestRow(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableRow *row = [TGTableRow valueRowWithIdentifier:@"utc" title:@"UTC" detail:nil copyable:NO];
	TGTestExpectTrue(&outcome, !row.checked, "a row has no checkmark unless it is marked");
	TGTableRow *marked = [row checkedWhen:YES];
	TGTestExpectTrue(&outcome, marked == row && row.checked, "marking a row returns the same row with its checkmark");

	return outcome;
}

TGTestOutcome TGScreenSchemaCheckedTestChangesWhenCheckedChanges(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *before = TGScreenSchemaCheckedScreen(NO);
	TGTableScreen *same = TGScreenSchemaCheckedScreen(NO);
	TGTableScreen *after = TGScreenSchemaCheckedScreen(YES);
	NSArray *removed = nil;
	NSArray *inserted = nil;
	NSArray *changed = nil;
	TGTestExpectTrue(&outcome, TGTableScreenRowChanges(before, same, &removed, &inserted, &changed)
		&& changed.count == 0, "a row with the same checkmark is not reloaded");
	TGTestExpectTrue(&outcome, TGTableScreenRowChanges(before, after, &removed, &inserted, &changed)
		&& changed.count == 1, "a row whose checkmark changed is reloaded in place");

	return outcome;
}
