#import "tg_screen_schema_blocked_users_tests.h"
#import <Foundation/Foundation.h>
#import "TGBlockedSender.h"
#import "TGBlockedUsersDataSource.h"
#import "TGBlockedUsersScreen.h"
#import "TGStrings.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"

static TGBlockedUsersDataSource *TGScreenSchemaBlockedUsersSource(NSArray *senders) {
	TGBlockedUsersDataSource *source = [[TGBlockedUsersDataSource alloc] init];
	source.senders = [senders mutableCopy];
	source.loaded = YES;
	return source;
}

static TGBlockedSender *TGScreenSchemaBlockedSender(int64_t senderId, BOOL isChat, NSString *name, NSString *username) {
	return [[TGBlockedSender alloc] initWithSenderId:senderId isChat:isChat name:name username:username];
}

TGTestOutcome TGScreenSchemaBlockedUsersTestScreen(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGBlockedUsersDataSource *loading = [[TGBlockedUsersDataSource alloc] init];
	loading.senders = [NSMutableArray array];
	TGTableScreen *screen = TGBlockedUsersScreenBuild(loading);
	TGTestExpectTrue(&outcome, [screen.title isEqualToString:TGStr_Settings_BlockedUsers()],
		"the blocked users screen is titled with the official title");
	TGTestExpectTrue(&outcome, [loading isLoading] && ![loading loadFailedNotice],
		"a list that has not loaded is loading, not failed");

	TGBlockedUsersDataSource *failed = [[TGBlockedUsersDataSource alloc] init];
	failed.senders = [NSMutableArray array];
	failed.loaded = NO;
	failed.loadFailed = YES;
	TGTestExpectTrue(&outcome, ![failed isLoading] && [failed loadFailedNotice],
		"a list that failed before any sender arrived shows the failure, not the loading footer");

	NSArray *one = @[ TGScreenSchemaBlockedSender(7, NO, @"Alice", nil) ];
	TGBlockedUsersDataSource *partial = TGScreenSchemaBlockedUsersSource(one);
	partial.loadFailed = YES;
	TGTestExpectTrue(&outcome, ![partial isLoading] && ![partial loadFailedNotice],
		"a failed reload keeps the senders already shown and hides the failure notice");

	return outcome;
}

TGTestOutcome TGScreenSchemaBlockedUsersTestNames(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *senders = @[ TGScreenSchemaBlockedSender(7, NO, @"Alice", @"alice"), TGScreenSchemaBlockedSender(8, YES, nil, nil) ];
	NSArray *rows = [TGScreenSchemaBlockedUsersSource(senders) senderRows];
	TGTestExpectTrue(&outcome, rows.count == 2, "each blocked sender is one row");
	TGTableRow *named = rows.count ? rows[0] : nil;
	TGTableRow *nameless = rows.count > 1 ? rows[1] : nil;
	TGTestExpectTrue(&outcome, [named.title isEqualToString:@"Alice"], "a named sender keeps its name");
	TGTestExpectTrue(&outcome, [nameless.title isEqualToString:TGStr_User_DeletedAccount()],
		"a sender with no name reads as a deleted account, not as a blank row");

	return outcome;
}

TGTestOutcome TGScreenSchemaBlockedUsersTestUnblock(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *senders = @[ TGScreenSchemaBlockedSender(7, NO, @"Alice", nil), TGScreenSchemaBlockedSender(8, NO, @"Bob", nil) ];
	TGBlockedUsersDataSource *source = TGScreenSchemaBlockedUsersSource(senders);
	__block TGBlockedSender *unblocked = nil;
	source.onUnblock = ^(TGBlockedSender *sender) {
		unblocked = sender;
	};
	[source unblockSenderAt:0];
	TGTestExpectTrue(&outcome, source.senders.count == 1, "unblocking a sender removes its row");
	TGTestExpectTrue(&outcome, unblocked.senderId == 7,
		"unblocking reports the sender that was removed");
	TGTestExpectTrue(&outcome, [((TGBlockedSender *)source.senders[0]).name isEqualToString:@"Bob"],
		"the senders after the removed one keep their place");

	[source unblockSenderAt:5];
	TGTestExpectTrue(&outcome, source.senders.count == 1, "an index past the end removes nothing");

	return outcome;
}
