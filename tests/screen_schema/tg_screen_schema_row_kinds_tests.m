#import "tg_screen_schema_row_kinds_tests.h"
#import <Foundation/Foundation.h>
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableScreenLayout.h"
#import "TGTableSection.h"

TGTestOutcome TGScreenSchemaTestLinkRows(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableRow *accent = [TGTableRow linkRowWithIdentifier:@"l" title:@"L" tone:TGTableRowToneAccent action:^{}];
	TGTableRow *info = [TGTableRow linkRowWithIdentifier:@"m" title:@"M" tone:TGTableRowToneInfo action:^{}];
	TGTestExpectTrue(&outcome, accent.kind == TGTableRowKindLink && accent.tone == TGTableRowToneAccent,
		"a link row keeps its kind and its accent tone");
	TGTestExpectTrue(&outcome, info.kind == TGTableRowKindLink && info.tone == TGTableRowToneInfo,
		"a link row keeps its info tone");
	TGTestExpectTrue(&outcome, accent.enabled && accent.action != nil, "a link row is enabled and keeps its action");
	TGTestExpectTrue(&outcome, !TGTableRowIsPlate(TGTableRowKindLink), "a link row is text, not a plate");
	TGTestExpectTrue(&outcome, !TGTableRowHasDisclosure(TGTableRowKindLink), "a link row shows no chevron");
	TGTestExpectEqualDouble(&outcome, TGTableScreenRowHeight(TGTableRowKindLink, 45, 44), 44, 0.0001, "a link row is 44 points");
	TGTestExpectTrue(&outcome, TGTableScreenSelectionForRow(accent) == TGTableScreenSelectionRun, "a link row runs its action on selection");

	accent.enabled = NO;
	TGTestExpectTrue(&outcome, TGTableScreenSelectionForRow(accent) == TGTableScreenSelectionNone, "a disabled link row selects nothing");
	return outcome;
}

static TGTableScreen *TGScreenSchemaRichFooterScreen(NSAttributedString *footer) {
	TGTableScreen *screen = [TGTableScreen screenWithTitle:@"S" copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section = [TGTableSection sectionWithIdentifier:@"s" header:nil footer:nil];
	section.richFooter = footer;
	[section addRow:[TGTableRow valueRowWithIdentifier:@"u" title:@"U" detail:@"1" copyable:NO]];
	[screen addSection:section];
	return screen;
}

TGTestOutcome TGScreenSchemaTestRichFooterChanges(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSAttributedString *terms = [[NSAttributedString alloc] initWithString:@"Terms of Service"];
	NSAttributedString *same = [[NSAttributedString alloc] initWithString:@"Terms of Service"];
	NSAttributedString *privacy = [[NSAttributedString alloc] initWithString:@"Privacy"];

	TGTestExpectTrue(&outcome, !TGTableScreenRichFootersChanged(TGScreenSchemaRichFooterScreen(terms), TGScreenSchemaRichFooterScreen(same)),
		"a rich footer with the same text is not a change");
	TGTestExpectTrue(&outcome, TGTableScreenRichFootersChanged(TGScreenSchemaRichFooterScreen(terms), TGScreenSchemaRichFooterScreen(privacy)),
		"a rich footer whose text changed is a change");
	TGTestExpectTrue(&outcome, TGTableScreenRichFootersChanged(TGScreenSchemaRichFooterScreen(nil), TGScreenSchemaRichFooterScreen(terms)),
		"a rich footer that appears is a change");
	TGTestExpectTrue(&outcome, TGTableScreenRichFootersChanged(TGScreenSchemaRichFooterScreen(terms), TGScreenSchemaRichFooterScreen(nil)),
		"a rich footer that goes is a change");
	return outcome;
}

TGTestOutcome TGScreenSchemaTestRemoveActionAndAlwaysRedrawnSwitches(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableRow *value = [TGTableRow valueRowWithIdentifier:@"v" title:@"V" detail:@"1" copyable:NO];
	TGTestExpectTrue(&outcome, value.removeAction == nil, "a row is not removable unless it says how");
	__block BOOL removed = NO;
	value.removeAction = ^{
		removed = YES;
	};
	TGTestExpectTrue(&outcome, value.removeAction != nil, "a row with a remove action is removable");
	value.removeAction();
	TGTestExpectTrue(&outcome, removed, "the remove action runs when it is called");

	TGTestExpectTrue(&outcome, TGTableRowIsAlwaysRedrawn(TGTableRowKindSwitch), "a switch row is always drawn again on a rebuild");
	TGTestExpectTrue(&outcome, !TGTableRowIsAlwaysRedrawn(TGTableRowKindValue)
		&& !TGTableRowIsAlwaysRedrawn(TGTableRowKindDisclosure)
		&& !TGTableRowIsAlwaysRedrawn(TGTableRowKindAction)
		&& !TGTableRowIsAlwaysRedrawn(TGTableRowKindDestructiveAction)
		&& !TGTableRowIsAlwaysRedrawn(TGTableRowKindLink),
		"every other row kind is drawn again only when its content changes");

	TGTableScreen *before = [TGTableScreen screenWithTitle:@"S" copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *beforeSection = [TGTableSection sectionWithIdentifier:@"s" header:nil footer:nil];
	[beforeSection addRow:[TGTableRow switchRowWithIdentifier:@"t" title:@"T" on:YES changed:^(BOOL __unused on) {}]];
	[beforeSection addRow:[TGTableRow valueRowWithIdentifier:@"u" title:@"U" detail:@"1" copyable:NO]];
	[before addSection:beforeSection];

	TGTableScreen *after = [TGTableScreen screenWithTitle:@"S" copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *afterSection = [TGTableSection sectionWithIdentifier:@"s" header:nil footer:nil];
	[afterSection addRow:[TGTableRow switchRowWithIdentifier:@"t" title:@"T" on:YES changed:^(BOOL __unused on) {}]];
	[afterSection addRow:[TGTableRow valueRowWithIdentifier:@"u" title:@"U" detail:@"1" copyable:NO]];
	[after addSection:afterSection];

	NSArray *changed = TGTableScreenChangedIndexPaths(before, after);
	TGTestExpectEqualInteger(&outcome, changed.count, 1, "an unchanged switch is redrawn on a rebuild and an unchanged value row is not");
	TGTestExpectTrue(&outcome, changed.count == 1 && [changed.firstObject indexAtPosition:0] == 0 && [changed.firstObject indexAtPosition:1] == 0,
		"the redrawn path is the switch row");
	return outcome;
}
