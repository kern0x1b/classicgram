#import "tg_screen_schema_row_accessory_tests.h"
#import <Foundation/Foundation.h>
#import "TGTableRow.h"

TGTestOutcome TGScreenSchemaRowAccessoryTestUnreadAndDismiss(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableRow *plain = [TGTableRow disclosureRowWithIdentifier:@"row" title:@"Title" detail:nil action:^{}];
	TGTestExpectTrue(&outcome, plain.unreadBadge == 0 && plain.dismissAction == nil,
		"a row starts with no unread badge and no dismiss accessory");

	TGTableRow *badged = [plain withUnreadBadge:4];
	TGTestExpectTrue(&outcome, badged.unreadBadge == 4,
		"a row takes the unread count its badge shows");

	__block BOOL dismissed = NO;
	TGTableRow *dismissable = [[TGTableRow disclosureRowWithIdentifier:@"row" title:@"Title" detail:nil action:^{}]
		dismissedWith:^{ dismissed = YES; }];
	TGTestExpectTrue(&outcome, dismissable.dismissAction != nil && dismissable.action != nil,
		"a dismissable row keeps its action beside the dismiss accessory");
	if (dismissable.dismissAction)
		dismissable.dismissAction();
	TGTestExpectTrue(&outcome, dismissed,
		"a dismiss accessory runs the dismiss action of its row");
	return outcome;
}
