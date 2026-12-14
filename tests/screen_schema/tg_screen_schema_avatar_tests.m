#import "tg_screen_schema_avatar_tests.h"
#import <Foundation/Foundation.h>
#import "TGTableRow.h"
#import "tg_test_row_image_source.h"

TGTestOutcome TGScreenSchemaAvatarTestRowWithAction(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableRow *row = [[TGTableRow subtitleRowWithIdentifier:@"bot" title:@"Name" subtitle:@"@name" action:^{}]
		withImageSource:[TGTestRowImageSource sourceWithIdentifier:42]];
	TGTestExpectTrue(&outcome, row.kind == TGTableRowKindSubtitle && [row.identifier isEqualToString:@"bot"],
		"an avatar row is a subtitle row with its identifier");
	TGTestExpectTrue(&outcome, [row.title isEqualToString:@"Name"] && [row.detail isEqualToString:@"@name"],
		"an avatar row carries its name as the title and its username as the detail");
	TGTestExpectTrue(&outcome, row.imageSource == [TGTestRowImageSource sourceWithIdentifier:42],
		"an avatar row keeps the source of the user whose photo it shows");
	TGTestExpectTrue(&outcome, row.action != nil && row.enabled, "an avatar row with an action is enabled and runs it");
	return outcome;
}

TGTestOutcome TGScreenSchemaAvatarTestRowWithoutAction(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableRow *row = [[TGTableRow subtitleRowWithIdentifier:@"bot" title:@"Name" subtitle:nil action:nil]
		withImageSource:[TGTestRowImageSource sourceWithIdentifier:7]];
	TGTestExpectTrue(&outcome, row.action == nil && row.detail == nil && row.kind == TGTableRowKindSubtitle,
		"an avatar row without a subtitle or action has neither");
	TGTestExpectTrue(&outcome, row.imageSource == [TGTestRowImageSource sourceWithIdentifier:7],
		"an avatar row without an action keeps its user");
	return outcome;
}
