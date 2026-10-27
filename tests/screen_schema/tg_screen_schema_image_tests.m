#import "tg_screen_schema_image_tests.h"
#import <Foundation/Foundation.h>
#import "TGTableRow.h"

TGTestOutcome TGScreenSchemaImageTestRow(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableRow *row = [TGTableRow imageRowWithIdentifier:@"logo" title:@"Name" subtitle:@"Detail" image:nil action:^{}];
	TGTestExpectTrue(&outcome, row.kind == TGTableRowKindImage && [row.identifier isEqualToString:@"logo"],
		"an image row has the image kind and its identifier");
	TGTestExpectTrue(&outcome, [row.title isEqualToString:@"Name"] && [row.detail isEqualToString:@"Detail"],
		"an image row carries its title and its subtitle as the detail");
	TGTestExpectTrue(&outcome, row.action != nil && row.enabled, "an image row with an action is enabled and runs it");
	return outcome;
}

TGTestOutcome TGScreenSchemaImageTestDestructiveTitle(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableRow *plain = [[TGTableRow imageRowWithIdentifier:@"call" title:@"Missed" subtitle:@"Today" image:nil action:nil]
		destructiveTitleWhen:NO];
	TGTestExpectTrue(&outcome, plain.tone == TGTableRowToneNormal, "a row whose title is not destructive keeps the normal tone");

	TGTableRow *missed = [[TGTableRow imageRowWithIdentifier:@"call" title:@"Missed" subtitle:@"Today" image:nil action:nil]
		destructiveTitleWhen:YES];
	TGTestExpectTrue(&outcome, missed.tone == TGTableRowToneDestructive, "a destructive title sets the destructive tone");
	TGTestExpectTrue(&outcome, [missed.title isEqualToString:@"Missed"] && [missed.detail isEqualToString:@"Today"],
		"a destructive title keeps the row's title and subtitle");

	TGTableRow *muted = [[TGTableRow imageRowWithIdentifier:@"call" title:@"Missed" subtitle:@"Today" image:nil action:nil]
		withTitleTone:TGTableRowToneMuted];
	TGTestExpectTrue(&outcome, muted.tone == TGTableRowToneMuted, "a row takes any title tone it is given");
	return outcome;
}
