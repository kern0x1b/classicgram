#import "tg_screen_schema_invite_friends_tests.h"
#import <Foundation/Foundation.h>
#import "TGInviteFriendFields.h"

TGTestOutcome TGScreenSchemaInviteFriendsTestShape(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *named = @{@"first_name": @"John", @"last_name": @"Smith", @"phone": @"123"};
	TGTestExpectTrue(&outcome, [TGInviteFriendName(named) isEqualToString:@"John Smith"], "a contact with a name is titled with its full name");
	TGTestExpectTrue(&outcome, [TGInviteFriendDetail(named) isEqualToString:@"+123"], "a contact's phone is the subtitle");

	NSDictionary *unnamed = @{@"first_name": @"", @"last_name": @"", @"phone": @"456"};
	TGTestExpectTrue(&outcome, [TGInviteFriendName(unnamed) isEqualToString:@"+456"], "a contact without a name falls back to its phone");

	NSDictionary *empty = @{};
	TGTestExpectTrue(&outcome, [TGInviteFriendName(empty) isEqualToString:@"+"], "a contact with no details has the phone fallback");
	TGTestExpectTrue(&outcome, [TGInviteFriendDetail(empty) isEqualToString:@""], "a contact without a phone has an empty subtitle");
	return outcome;
}

TGTestOutcome TGScreenSchemaInviteFriendsTestSelection(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *withPhone = @{@"phone": @"123"};
	NSDictionary *withoutPhone = @{@"phone": @""};
	TGTestExpectTrue(&outcome, [TGInviteFriendPhone(withPhone) isEqualToString:@"123"], "a contact's phone is read as it is");
	TGTestExpectTrue(&outcome, TGInviteFriendHasPhone(withPhone) && !TGInviteFriendNoPhone(withPhone), "a contact with a phone has a selectable row");
	TGTestExpectTrue(&outcome, !TGInviteFriendHasPhone(withoutPhone) && TGInviteFriendNoPhone(withoutPhone), "a contact without a phone has a plain row");
	TGTestExpectTrue(&outcome, !TGInviteFriendHasPhone(@{}), "a contact with no phone has a plain row");
	return outcome;
}
