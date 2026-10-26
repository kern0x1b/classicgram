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
