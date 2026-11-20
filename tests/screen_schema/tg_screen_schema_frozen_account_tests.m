#import "tg_screen_schema_frozen_account_tests.h"
#import <Foundation/Foundation.h>
#import "TGFrozenAccountBridge.h"
#import "TGFrozenAccountContent.h"
#import "TGFrozenAccountController.h"
#import "TGTableFormat.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"

static const long long kTGScreenSchemaFrozenDeletion = 1798761600;
static const long long kTGScreenSchemaFrozenLaterDeletion = 1801440000;

static NSString *TGScreenSchemaFrozenFooter(long long deletion) {
	return [NSString stringWithFormat:@"Appeal before %@, or your account will be deleted.",
		TGTableFormatDate(deletion, @"missing")];
}

@interface TGScreenSchemaStubFrozenAccountBridge : NSObject <TGFrozenAccountBridge>
@property (nonatomic, assign) BOOL hasLink;
@property (nonatomic, assign) long long deletion;
@property (nonatomic, strong) NSMutableArray *calls;
@end

@implementation TGScreenSchemaStubFrozenAccountBridge

- (TGFrozenAccountContent *)content {
	TGFrozenAccountContent *content = [[TGFrozenAccountContent alloc] init];
	content.deletionDate = self.deletion;
	content.hasAppealLink = self.hasLink;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	if (completion)
		completion(nil);
}

- (long long)deletionDate {
	return self.deletion;
}

- (BOOL)hasAppealLink {
	return self.hasLink;
}

- (void)appealPressed {
	[self.calls addObject:@"appealPressed"];
}

@end

static TGScreenSchemaStubFrozenAccountBridge *TGScreenSchemaFrozenSource(BOOL hasLink) {
	TGScreenSchemaStubFrozenAccountBridge *bridge = [[TGScreenSchemaStubFrozenAccountBridge alloc] init];
	bridge.calls = [NSMutableArray array];
	bridge.hasLink = hasLink;
	bridge.deletion = kTGScreenSchemaFrozenDeletion;
	return bridge;
}

static NSMutableArray *TGScreenSchemaFrozenKeep(void) {
	static NSMutableArray *keep;
	if (!keep)
		keep = [NSMutableArray array];
	return keep;
}

static TGTableScreen *TGScreenSchemaFrozenScreen(TGScreenSchemaStubFrozenAccountBridge *bridge) {
	TGFrozenAccountController *controller = [[TGFrozenAccountController alloc] initWithBridge:bridge];
	[TGScreenSchemaFrozenKeep() addObject:controller];
	[controller refreshScreen];
	return controller.screen;
}

static TGTableRow *TGScreenSchemaFrozenRow(TGTableScreen *screen, NSUInteger section, NSUInteger row) {
	return ((TGTableSection *)screen.sections[section]).rows[row];
}

TGTestOutcome TGScreenSchemaFrozenAccountTestShape(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *screen = TGScreenSchemaFrozenScreen(TGScreenSchemaFrozenSource(YES));
	TGTestExpectTrue(&outcome, [screen.title isEqualToString:@"Your Account is Frozen"], "the frozen screen is titled Your Account is Frozen");
	TGTestExpectEqualInteger(&outcome, screen.sections.count, 3, "the frozen screen keeps its three sections");

	TGTableSection *violation = screen.sections[0];
	TGTableSection *readOnly = screen.sections[1];
	TGTableSection *appeal = screen.sections[2];
	TGTestExpectTrue(&outcome, [violation.header isEqualToString:@"Violation of Terms"] && violation.footer.length > 0 && violation.rows.count == 0,
		"the violation section is titled, captioned and holds no rows");
	TGTestExpectTrue(&outcome, [readOnly.header isEqualToString:@"Read-Only Mode"] && readOnly.footer.length > 0 && readOnly.rows.count == 0,
		"the read-only section is titled, captioned and holds no rows");
	TGTestExpectTrue(&outcome, [appeal.header isEqualToString:@"Appeal Before Deactivation"],
		"the appeal section is titled Appeal Before Deactivation");
	TGTestExpectTrue(&outcome, [appeal.footer isEqualToString:TGScreenSchemaFrozenFooter(kTGScreenSchemaFrozenDeletion)],
		"the appeal footer is the English text with the deletion date formatted");

	TGTestExpectEqualInteger(&outcome, appeal.rows.count, 1, "the appeal row is shown when the account has an appeal link");
	TGTableRow *submit = TGScreenSchemaFrozenRow(screen, 2, 0);
	TGTestExpectTrue(&outcome, submit.kind == TGTableRowKindAction && [submit.title isEqualToString:@"Submit an Appeal"],
		"the appeal row is an action plate titled Submit an Appeal");

	return outcome;
}

TGTestOutcome TGScreenSchemaFrozenAccountTestAppealRowHiddenWithoutLink(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *screen = TGScreenSchemaFrozenScreen(TGScreenSchemaFrozenSource(NO));
	TGTableSection *appeal = screen.sections[2];
	TGTestExpectEqualInteger(&outcome, appeal.rows.count, 0, "the appeal row is hidden when there is no appeal link");
	TGTestExpectTrue(&outcome, [appeal.footer isEqualToString:TGScreenSchemaFrozenFooter(kTGScreenSchemaFrozenDeletion)],
		"the appeal section keeps its footer when its row is hidden");
	TGTestExpectEqualInteger(&outcome, screen.sections.count, 3, "the section is kept even when it holds no row");

	return outcome;
}

TGTestOutcome TGScreenSchemaFrozenAccountTestAppealRouting(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGScreenSchemaStubFrozenAccountBridge *bridge = TGScreenSchemaFrozenSource(YES);
	TGTableScreen *screen = TGScreenSchemaFrozenScreen(bridge);
	TGTableRow *submit = TGScreenSchemaFrozenRow(screen, 2, 0);
	TGTestExpectTrue(&outcome, submit.action != nil, "the appeal row carries an action");
	submit.action();
	TGTestExpectTrue(&outcome, [[bridge.calls componentsJoinedByString:@","] isEqualToString:@"appealPressed"],
		"tapping the appeal row calls appealPressed on the bridge");

	bridge.deletion = kTGScreenSchemaFrozenLaterDeletion;
	TGTableScreen *rebuilt = TGScreenSchemaFrozenScreen(bridge);
	TGTestExpectTrue(&outcome, [((TGTableSection *)rebuilt.sections[2]).footer isEqualToString:TGScreenSchemaFrozenFooter(kTGScreenSchemaFrozenLaterDeletion)],
		"a rebuild reads the deletion date the bridge gives now");

	return outcome;
}

TGTestOutcome TGScreenSchemaFrozenAccountTestMissingDeletionDate(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGScreenSchemaStubFrozenAccountBridge *bridge = TGScreenSchemaFrozenSource(YES);
	bridge.deletion = 0;
	TGTableScreen *screen = TGScreenSchemaFrozenScreen(bridge);
	NSString *footer = ((TGTableSection *)screen.sections[2]).footer;
	TGTestExpectTrue(&outcome, [footer containsString:@"This information could not be read."],
		"a missing deletion date shows the unreadable-data text the schema names, not an empty date");
	return outcome;
}
