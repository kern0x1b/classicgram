#import "tg_screen_schema_status_tests.h"
#import <Foundation/Foundation.h>
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableScreenLayout.h"
#import "TGTableSection.h"

static TGTableScreen *TGScreenSchemaStatusScreen(BOOL loading) {
	TGTableScreen *screen = [TGTableScreen screenWithTitle:@"Status" copiedText:nil
		fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem,
			TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section = [TGTableSection sectionWithIdentifier:@"posters" header:nil footer:@"Ready"];
	section.loading = loading;
	section.loadingFooter = @"Loading";
	[section addRow:[TGTableRow valueRowWithIdentifier:@"ann" title:@"Ann" detail:nil copyable:NO]];
	[screen addSection:section];
	return screen;
}

TGTestOutcome TGScreenSchemaStatusTestEffectiveFooter(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableSection *section = [TGTableSection sectionWithIdentifier:@"posters" header:nil footer:@"Ready"];
	TGTestExpectTrue(&outcome, [section.effectiveFooter isEqualToString:@"Ready"], "a section without a state shows its footer");
	section.loading = YES;
	section.loadingFooter = @"Loading";
	TGTestExpectTrue(&outcome, [section.effectiveFooter isEqualToString:@"Loading"], "a loading section shows its loading footer");
	section.loading = NO;
	section.loadFailed = YES;
	section.loadFailedFooter = @"Failed";
	TGTestExpectTrue(&outcome, [section.effectiveFooter isEqualToString:@"Failed"], "a failed section shows its error footer");
	section.loadFailed = NO;
	section.emptyFooter = @"Empty";
	TGTestExpectTrue(&outcome, [section.effectiveFooter isEqualToString:@"Empty"], "an empty section shows its empty footer");
	[section addRow:[TGTableRow valueRowWithIdentifier:@"ann" title:@"Ann" detail:nil copyable:NO]];
	TGTestExpectTrue(&outcome, [section.effectiveFooter isEqualToString:@"Ready"], "a section with rows goes back to its footer");

	return outcome;
}

TGTestOutcome TGScreenSchemaStatusTestFooterChangeReloads(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *idle = TGScreenSchemaStatusScreen(NO);
	TGTableScreen *loading = TGScreenSchemaStatusScreen(YES);
	NSArray *removed = nil;
	NSArray *inserted = nil;
	NSArray *changed = nil;
	TGTestExpectTrue(&outcome, !TGTableScreenRowChanges(idle, loading, &removed, &inserted, &changed),
		"a section whose footer changed with its loading state is reloaded, not diffed by rows");

	return outcome;
}
