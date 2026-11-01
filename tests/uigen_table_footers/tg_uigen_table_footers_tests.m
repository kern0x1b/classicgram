#import "tg_uigen_table_footers_tests.h"

#import "UGTableScreen.h"
#import "UGTableScreenLayout.h"
#import "UGTableSection.h"

static UGTableScreen *TGUIGenTableFootersScreen(NSString *footer) {
	UGTableFidelity fidelity = UGTableFidelityMake(UGTableSeparatorSystem, UGTableAlignmentSystem, UGTableLinkHighlightSystem, UGTableAppearKeep, 8, 1, 44);
	UGTableScreen *screen = [UGTableScreen screenWithTitle:@"" copiedText:nil fidelity:fidelity];
	[screen addSection:[UGTableSection sectionWithIdentifier:@"section1" header:nil footer:footer]];
	return screen;
}

TGTestOutcome TGUIGenTableFootersTestAPlainFooterChangeIsNotUpdatedInPlace(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	UGTableScreen *before = TGUIGenTableFootersScreen(@"Loading");
	UGTableScreen *after = TGUIGenTableFootersScreen(@"2 close friends");
	TGTestExpectTrue(&outcome, !UGTableScreenFootersInPlace(before, after, UGTableStylePlain),
			"a plain table cannot move a footer's text in place, so a changed footer draws the table again");

	UGTableScreen *twoBefore = TGUIGenTableFootersScreen(@"Same");
	[twoBefore addSection:[UGTableSection sectionWithIdentifier:@"section2" header:nil footer:@"Loading"]];
	UGTableScreen *twoAfter = TGUIGenTableFootersScreen(@"Same");
	[twoAfter addSection:[UGTableSection sectionWithIdentifier:@"section2" header:nil footer:@"Failed"]];
	TGTestExpectTrue(&outcome, !UGTableScreenFootersInPlace(twoBefore, twoAfter, UGTableStylePlain),
			"a change in a later section of a plain table draws the table again too");

	return outcome;
}

TGTestOutcome TGUIGenTableFootersTestAGroupedFooterChangeIsUpdatedInPlace(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	UGTableScreen *before = TGUIGenTableFootersScreen(@"Loading");
	UGTableScreen *after = TGUIGenTableFootersScreen(@"2 close friends");
	TGTestExpectTrue(&outcome, UGTableScreenFootersInPlace(before, after, UGTableStyleGrouped),
			"a grouped table moves a changed footer through its footer view, so the rows keep their state");

	return outcome;
}

TGTestOutcome TGUIGenTableFootersTestAnUnchangedPlainFooterNeedsNoRedraw(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	UGTableScreen *before = TGUIGenTableFootersScreen(@"Loading");
	UGTableScreen *after = TGUIGenTableFootersScreen(@"Loading");
	TGTestExpectTrue(&outcome, UGTableScreenFootersInPlace(before, after, UGTableStylePlain),
			"a plain table whose footers read the same on both screens needs no redraw for them");

	return outcome;
}
