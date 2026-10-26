#import "tg_screen_schema_frozen_account_tests.h"
#import <Foundation/Foundation.h>
#import "TGFrozenAccountScreen.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"

static NSString *const kTGScreenSchemaFrozenFooter = @"Appeal before 1 Jan 2027, or your account will be deleted.";

@interface TGScreenSchemaStubFrozenAccountSource : NSObject <TGFrozenAccountScreenSource>
@property (nonatomic, assign) BOOL hasLink;
@property (nonatomic, copy) NSString *footer;
@property (nonatomic, strong) NSMutableArray *calls;
@end

@implementation TGScreenSchemaStubFrozenAccountSource

- (NSString *)appealFooterText {
	return self.footer;
}

- (BOOL)hasAppealLink {
	return self.hasLink;
}

- (NSArray *)violationRows {
	return @[];
}

- (NSArray *)readOnlyRows {
	return @[];
}

- (void)appealPressed {
	[self.calls addObject:@"appealPressed"];
}

@end

static TGScreenSchemaStubFrozenAccountSource *TGScreenSchemaFrozenSource(BOOL hasLink) {
	TGScreenSchemaStubFrozenAccountSource *source = [[TGScreenSchemaStubFrozenAccountSource alloc] init];
	source.calls = [NSMutableArray array];
	source.hasLink = hasLink;
	source.footer = kTGScreenSchemaFrozenFooter;
	return source;
}

static TGTableRow *TGScreenSchemaFrozenRow(TGTableScreen *screen, NSUInteger section, NSUInteger row) {
	return ((TGTableSection *)screen.sections[section]).rows[row];
}

TGTestOutcome TGScreenSchemaFrozenAccountTestShape(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *screen = TGFrozenAccountScreenBuild(TGScreenSchemaFrozenSource(YES));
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
	TGTestExpectTrue(&outcome, [appeal.footer isEqualToString:kTGScreenSchemaFrozenFooter],
		"the appeal footer is the text the data source gives");

	TGTestExpectEqualInteger(&outcome, appeal.rows.count, 1, "the appeal row is shown when the account has an appeal link");
	TGTableRow *submit = TGScreenSchemaFrozenRow(screen, 2, 0);
	TGTestExpectTrue(&outcome, submit.kind == TGTableRowKindAction && [submit.identifier isEqualToString:@"submit"] && [submit.title isEqualToString:@"Submit an Appeal"],
		"the appeal row is an action plate titled Submit an Appeal");

	return outcome;
}

TGTestOutcome TGScreenSchemaFrozenAccountTestAppealRowHiddenWithoutLink(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *screen = TGFrozenAccountScreenBuild(TGScreenSchemaFrozenSource(NO));
	TGTableSection *appeal = screen.sections[2];
	TGTestExpectEqualInteger(&outcome, appeal.rows.count, 0, "the appeal row is hidden when there is no appeal link");
	TGTestExpectTrue(&outcome, [appeal.footer isEqualToString:kTGScreenSchemaFrozenFooter],
		"the appeal section keeps its footer when its row is hidden");
	TGTestExpectEqualInteger(&outcome, screen.sections.count, 3, "the section is kept even when it holds no row");

	return outcome;
}

TGTestOutcome TGScreenSchemaFrozenAccountTestAppealRouting(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGScreenSchemaStubFrozenAccountSource *source = TGScreenSchemaFrozenSource(YES);
	TGTableScreen *screen = TGFrozenAccountScreenBuild(source);
	TGTableRow *submit = TGScreenSchemaFrozenRow(screen, 2, 0);
	TGTestExpectTrue(&outcome, submit.action != nil, "the appeal row carries an action");
	submit.action();
	TGTestExpectTrue(&outcome, [[source.calls componentsJoinedByString:@","] isEqualToString:@"appealPressed"],
		"tapping the appeal row calls appealPressed on the data source");

	source.footer = @"Appeal before 2 Feb 2027, or your account will be deleted.";
	TGTableScreen *rebuilt = TGFrozenAccountScreenBuild(source);
	TGTestExpectTrue(&outcome, [((TGTableSection *)rebuilt.sections[2]).footer isEqualToString:@"Appeal before 2 Feb 2027, or your account will be deleted."],
		"a rebuild reads the footer text the data source gives now");

	return outcome;
}
