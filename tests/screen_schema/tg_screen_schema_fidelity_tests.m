#import "tg_screen_schema_fidelity_tests.h"
#import <Foundation/Foundation.h>
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableScreenLayout.h"

static TGTableScreen *TGScreenSchemaFidelityScreen(TGTableSeparatorStyle separator, TGTableAlignmentStyle alignment,
	TGTableLinkHighlightStyle linkHighlight, TGTableAppearStyle appear) {
	return [TGTableScreen screenWithTitle:@"F" copiedText:nil fidelity:TGTableFidelityMake(separator, alignment, linkHighlight, appear, 8, 1, 44)];
}

TGTestOutcome TGScreenSchemaFidelityTestSeparatorSetting(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *grouped = TGScreenSchemaFidelityScreen(TGTableSeparatorGrouped, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearReload);
	TGTableScreen *system = TGScreenSchemaFidelityScreen(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearReload);
	TGTestExpectTrue(&outcome, grouped.fidelity.separator == TGTableSeparatorGrouped, "the factory keeps the grouped separator setting");
	TGTestExpectTrue(&outcome, TGTableScreenUsesGroupedSeparator(grouped), "a grouped separator setting draws the grouped separator");
	TGTestExpectTrue(&outcome, !TGTableScreenUsesGroupedSeparator(system), "a system separator setting keeps the system separator");

	return outcome;
}

TGTestOutcome TGScreenSchemaFidelityTestLeadingTextSparesPlates(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *leading = TGScreenSchemaFidelityScreen(TGTableSeparatorSystem, TGTableAlignmentLeading, TGTableLinkHighlightSystem, TGTableAppearKeep);
	TGTableScreen *system = TGScreenSchemaFidelityScreen(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep);
	TGTestExpectTrue(&outcome, leading.fidelity.alignment == TGTableAlignmentLeading, "the factory keeps the leading alignment setting");

	TGTestExpectTrue(&outcome, TGTableScreenAlignsTextLeading(leading, TGTableRowKindValue), "a value row text is aligned leading");
	TGTestExpectTrue(&outcome, TGTableScreenAlignsTextLeading(leading, TGTableRowKindDisclosure), "a disclosure row text is aligned leading");
	TGTestExpectTrue(&outcome, TGTableScreenAlignsTextLeading(leading, TGTableRowKindSwitch), "a switch row text is aligned leading");
	TGTestExpectTrue(&outcome, TGTableScreenAlignsTextLeading(leading, TGTableRowKindLink), "a link row text is aligned leading");
	TGTestExpectTrue(&outcome, !TGTableScreenAlignsTextLeading(leading, TGTableRowKindAction), "an action plate keeps its centred text");
	TGTestExpectTrue(&outcome, !TGTableScreenAlignsTextLeading(leading, TGTableRowKindDestructiveAction), "a destructive plate keeps its centred text");
	TGTestExpectTrue(&outcome, !TGTableScreenAlignsTextLeading(system, TGTableRowKindValue), "a system alignment keeps the system alignment");

	return outcome;
}

TGTestOutcome TGScreenSchemaFidelityTestWhiteLinkOnlyOnLinks(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *white = TGScreenSchemaFidelityScreen(TGTableSeparatorSystem, TGTableAlignmentLeading, TGTableLinkHighlightWhite, TGTableAppearReload);
	TGTableScreen *system = TGScreenSchemaFidelityScreen(TGTableSeparatorSystem, TGTableAlignmentLeading, TGTableLinkHighlightSystem, TGTableAppearReload);
	TGTestExpectTrue(&outcome, white.fidelity.linkHighlight == TGTableLinkHighlightWhite, "the factory keeps the white link highlight setting");

	TGTestExpectTrue(&outcome, TGTableScreenHighlightsLinkWhite(white, TGTableRowKindLink), "a link row highlights its text white");
	TGTestExpectTrue(&outcome, !TGTableScreenHighlightsLinkWhite(white, TGTableRowKindValue), "a value row keeps the system highlight");
	TGTestExpectTrue(&outcome, !TGTableScreenHighlightsLinkWhite(white, TGTableRowKindDisclosure), "a disclosure row keeps the system highlight");
	TGTestExpectTrue(&outcome, !TGTableScreenHighlightsLinkWhite(white, TGTableRowKindDestructiveAction), "a destructive plate keeps the system highlight");
	TGTestExpectTrue(&outcome, !TGTableScreenHighlightsLinkWhite(system, TGTableRowKindLink), "a link row keeps the system highlight when the setting says so");

	return outcome;
}

TGTestOutcome TGScreenSchemaFidelityTestAppearOnlyWhenStated(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *reload = TGScreenSchemaFidelityScreen(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearReload);
	TGTableScreen *keep = TGScreenSchemaFidelityScreen(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep);
	TGTestExpectTrue(&outcome, reload.fidelity.appear == TGTableAppearReload, "the factory keeps the reload on appear setting");
	TGTestExpectTrue(&outcome, TGTableScreenReloadsOnAppear(reload), "a screen that says reload rebuilds on appear");
	TGTestExpectTrue(&outcome, !TGTableScreenReloadsOnAppear(keep), "a screen that says keep is not rebuilt on appear");

	return outcome;
}
