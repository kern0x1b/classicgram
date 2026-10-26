#import "tg_screen_schema_subtitle_tests.h"
#import <Foundation/Foundation.h>
#import "TGTableRow.h"

TGTestOutcome TGScreenSchemaSubtitleTestRowWithAction(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableRow *row = [TGTableRow subtitleRowWithIdentifier:@"row" title:@"Title" subtitle:@"Detail" action:^{}];
	TGTestExpectTrue(&outcome, row.kind == TGTableRowKindSubtitle && [row.identifier isEqualToString:@"row"],
		"a subtitle row has the subtitle kind and its identifier");
	TGTestExpectTrue(&outcome, [row.title isEqualToString:@"Title"] && [row.detail isEqualToString:@"Detail"],
		"a subtitle row carries its title, and its subtitle as the detail");
	TGTestExpectTrue(&outcome, row.action != nil && row.enabled, "a subtitle row with an action is enabled and runs it");
	return outcome;
}

TGTestOutcome TGScreenSchemaSubtitleTestRowWithoutAction(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableRow *row = [TGTableRow subtitleRowWithIdentifier:@"row" title:@"Title" subtitle:@"Detail" action:nil];
	TGTestExpectTrue(&outcome, row.action == nil && row.kind == TGTableRowKindSubtitle,
		"a subtitle row without an action is a static subtitle row");
	return outcome;
}
