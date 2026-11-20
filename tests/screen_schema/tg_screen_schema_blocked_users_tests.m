#import "tg_screen_schema_blocked_users_tests.h"
#import <Foundation/Foundation.h>
#import "TGBlockedSender.h"
#import "TGBlockedUsersFields.h"
#import "TGStrings.h"

static TGBlockedSender *TGScreenSchemaBlockedSender(int64_t senderId, BOOL isChat, NSString *name, NSString *username) {
	return [[TGBlockedSender alloc] initWithSenderId:senderId isChat:isChat name:name username:username];
}

TGTestOutcome TGScreenSchemaBlockedUsersTestScreen(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGBlockedSender *chat = TGScreenSchemaBlockedSender(7, YES, nil, nil);
	TGTestExpectTrue(&outcome, [TGBlockedUsersTitle(chat) isEqualToString:TGStr_User_DeletedAccount()],
		"a sender with no name reads as a deleted account, not as a blank row");
	TGTestExpectTrue(&outcome, [TGBlockedUsersDetail(chat) isEqualToString:TGStr_Conversation_InfoGroup()],
		"a chat is labelled as a group");

	return outcome;
}

TGTestOutcome TGScreenSchemaBlockedUsersTestNames(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGBlockedSender *named = TGScreenSchemaBlockedSender(7, NO, @"Alice", @"alice");
	TGTestExpectTrue(&outcome, [TGBlockedUsersTitle(named) isEqualToString:@"Alice"], "a named sender keeps its name");
	TGTestExpectTrue(&outcome, [TGBlockedUsersDetail(named) isEqualToString:@"@alice"],
		"a user is labelled with its username");

	return outcome;
}

TGTestOutcome TGScreenSchemaBlockedUsersTestUnblock(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGBlockedSender *plain = TGScreenSchemaBlockedSender(8, NO, @"Bob", nil);
	TGTestExpectTrue(&outcome, [TGBlockedUsersDetail(plain) isEqualToString:@""],
		"a sender with no group flag and no username has an empty detail");

	return outcome;
}
