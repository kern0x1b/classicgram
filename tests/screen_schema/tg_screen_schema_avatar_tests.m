#import "tg_screen_schema_avatar_tests.h"
#import <Foundation/Foundation.h>
#import "TGTableRow.h"

TGTestOutcome TGScreenSchemaAvatarTestRowWithAction(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableRow *row = [TGTableRow avatarRowWithIdentifier:@"bot" title:@"Name" subtitle:@"@name" userId:42 action:^{}];
	TGTestExpectTrue(&outcome, row.kind == TGTableRowKindAvatar && [row.identifier isEqualToString:@"bot"],
		"an avatar row has the avatar kind and its identifier");
	TGTestExpectTrue(&outcome, [row.title isEqualToString:@"Name"] && [row.detail isEqualToString:@"@name"],
		"an avatar row carries its name as the title and its username as the detail");
	TGTestExpectEqualInteger(&outcome, (NSInteger)row.avatarUserId, 42, "an avatar row keeps the user whose photo it shows");
	TGTestExpectTrue(&outcome, row.action != nil && row.enabled, "an avatar row with an action is enabled and runs it");
	return outcome;
}

TGTestOutcome TGScreenSchemaAvatarTestRowWithoutAction(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableRow *row = [TGTableRow avatarRowWithIdentifier:@"bot" title:@"Name" subtitle:nil userId:7 action:nil];
	TGTestExpectTrue(&outcome, row.action == nil && row.detail == nil && row.kind == TGTableRowKindAvatar,
		"an avatar row without a subtitle or action has neither");
	TGTestExpectEqualInteger(&outcome, (NSInteger)row.avatarUserId, 7, "an avatar row without an action keeps its user");
	return outcome;
}
