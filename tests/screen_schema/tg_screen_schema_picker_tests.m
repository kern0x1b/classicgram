#import "tg_screen_schema_picker_tests.h"
#import <Foundation/Foundation.h>
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"

TGTestOutcome TGScreenSchemaPickerTestRevealsChecked(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *screen = [TGTableScreen screenWithTitle:@"Zones" copiedText:nil
		fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem,
			TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section = [TGTableSection sectionWithIdentifier:@"zones" header:nil footer:nil];
	TGTableRow *utc = [[TGTableRow valueRowWithIdentifier:@"utc" title:@"UTC" detail:nil copyable:NO] checkedWhen:YES];
	[section addRow:[TGTableRow valueRowWithIdentifier:@"cet" title:@"CET" detail:nil copyable:NO]];
	[section addRow:utc];
	[screen addSection:section];
	TGTestExpectTrue(&outcome, !screen.revealsChecked, "a screen does not scroll to its checked row unless it says so");
	screen.revealsChecked = YES;
	TGTestExpectTrue(&outcome, screen.revealsChecked && [section.rows[1] checked] && ![section.rows[0] checked],
		"a picker keeps its reveal flag and the checkmark on the row that is checked");

	return outcome;
}
