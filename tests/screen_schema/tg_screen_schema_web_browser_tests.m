#import "tg_screen_schema_web_browser_tests.h"
#import "TDFixtures.h"
#import <Foundation/Foundation.h>
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableScreenLayout.h"
#import "TGTableSection.h"
#import "TGWebBrowserExceptionRows.h"
#import "TDLib.h"
#import "TGWebBrowserSettingsScreen.h"

static NSString *const kTGScreenSchemaWebBrowserLinksFooter = @"Links you tap in Telegram open here, unless a website below is set to always open the other way.";

@interface TGScreenSchemaStubWebBrowserSource : NSObject <TGWebBrowserSettingsScreenSource>
@property (nonatomic, assign) BOOL opensExternally;
@property (nonatomic, assign) BOOL anyExceptions;
@property (nonatomic, copy) NSString *inAppHeaderText;
@property (nonatomic, copy) NSString *inAppFooterText;
@property (nonatomic, copy) NSString *externalHeaderText;
@property (nonatomic, copy) NSArray *inAppEntries;
@property (nonatomic, copy) NSArray *externalEntries;
@property (nonatomic, strong) NSMutableArray *calls;
@property (nonatomic, copy) void (^lastCompletion)(BOOL success);
@end

@implementation TGScreenSchemaStubWebBrowserSource

- (void)addException {
	[self.calls addObject:@"addException"];
}

- (void)deleteAllExceptions {
	[self.calls addObject:@"deleteAllExceptions"];
}

- (NSString *)externalHeader {
	return self.externalHeaderText;
}

- (NSArray *)externalRows {
	NSMutableArray *calls = self.calls;
	return TGWebBrowserExceptionRows(self.externalEntries, @"exception.external", ^(NSString *url) {
		[calls addObject:[@"removeException:" stringByAppendingString:url]];
	});
}

- (BOOL)hasExceptions {
	return self.anyExceptions;
}

- (NSString *)inAppFooter {
	return self.inAppFooterText;
}

- (NSString *)inAppHeader {
	return self.inAppHeaderText;
}

- (NSArray *)inAppRows {
	NSMutableArray *calls = self.calls;
	return TGWebBrowserExceptionRows(self.inAppEntries, @"exception.in_app", ^(NSString *url) {
		[calls addObject:[@"removeException:" stringByAppendingString:url]];
	});
}

- (BOOL)opensLinksExternally {
	return self.opensExternally;
}

- (void)setOpensLinksExternally:(BOOL)on completion:(void (^)(BOOL success))completion {
	[self.calls addObject:on ? @"setOpensLinksExternally:1" : @"setOpensLinksExternally:0"];
	self.lastCompletion = completion;
}

@end

static TDWebDomainException *TGWebBrowserTestException(NSString *domain, NSString *url) {
	NSMutableDictionary *json = [TDFixtureJSON(@"webDomainException", @{ @"title" : @""}) mutableCopy];
	if (domain)
		json[@"domain"] = domain;
	if (url)
		json[@"url"] = url;
	return [TDWebDomainException objectWithJSON:json];
}

static TGScreenSchemaStubWebBrowserSource *TGScreenSchemaWebBrowserSource(BOOL opensExternally, BOOL anyExceptions) {
	TGScreenSchemaStubWebBrowserSource *source = [[TGScreenSchemaStubWebBrowserSource alloc] init];
	source.calls = [NSMutableArray array];
	source.opensExternally = opensExternally;
	source.anyExceptions = anyExceptions;
	source.inAppHeaderText = @"OPEN IN-APP";
	source.externalHeaderText = @"DON'T OPEN IN-APP";
	source.inAppEntries = @[];
	source.externalEntries = @[];
	return source;
}

static NSString *TGScreenSchemaWebBrowserCalls(TGScreenSchemaStubWebBrowserSource *source) {
	return [source.calls componentsJoinedByString:@","];
}

static TGTableRow *TGScreenSchemaWebBrowserRow(TGTableScreen *screen, NSUInteger section, NSUInteger row) {
	return ((TGTableSection *)screen.sections[section]).rows[row];
}

TGTestOutcome TGScreenSchemaWebBrowserTestFidelity(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *screen = TGWebBrowserSettingsScreenBuild(TGScreenSchemaWebBrowserSource(YES, YES));
	TGTestExpectTrue(&outcome, screen.fidelity.separator == TGTableSeparatorSystem && screen.fidelity.alignment == TGTableAlignmentLeading
		&& screen.fidelity.linkHighlight == TGTableLinkHighlightSystem && screen.fidelity.appear == TGTableAppearKeep,
		"the web browser screen states its original fidelity: plain separator, leading text, system highlight, kept on appear");
	TGTestExpectTrue(&outcome, !TGTableScreenReloadsOnAppear(screen),
		"the web browser screen is not rebuilt on appear, as the original did not redraw");
	TGTestExpectTrue(&outcome, !TGTableScreenHighlightsLinkWhite(screen, TGTableRowKindLink),
		"the add exception link keeps the system highlight");

	return outcome;
}

TGTestOutcome TGScreenSchemaWebBrowserTestShape(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGScreenSchemaStubWebBrowserSource *source = TGScreenSchemaWebBrowserSource(NO, NO);
	source.inAppHeaderText = nil;
	source.externalHeaderText = nil;
	TGTableScreen *screen = TGWebBrowserSettingsScreenBuild(source);
	TGTestExpectTrue(&outcome, [screen.title isEqualToString:@"Web Browser"], "the web browser screen is titled Web Browser");
	TGTestExpectEqualInteger(&outcome, screen.sections.count, 4, "the web browser screen has four sections");
	TGTestExpectTrue(&outcome, [((TGTableSection *)screen.sections[0]).identifier isEqualToString:@"links"],
		"the first section is the links section");
	TGTestExpectTrue(&outcome, [((TGTableSection *)screen.sections[1]).identifier isEqualToString:@"in_app"],
		"the second section lists the in-app exceptions");
	TGTestExpectTrue(&outcome, [((TGTableSection *)screen.sections[2]).identifier isEqualToString:@"external_list"],
		"the third section lists the external exceptions");
	TGTestExpectTrue(&outcome, [((TGTableSection *)screen.sections[3]).identifier isEqualToString:@"exceptions"],
		"the fourth section holds the add and delete rows");

	TGTableSection *links = screen.sections[0];
	TGTestExpectTrue(&outcome, links.header == nil, "the links section has no heading");
	TGTestExpectTrue(&outcome, [links.footer isEqualToString:kTGScreenSchemaWebBrowserLinksFooter],
		"the links footer is the English text of the original screen");

	TGTableSection *inApp = screen.sections[1];
	TGTestExpectTrue(&outcome, inApp.header == nil, "an empty in-app list has no heading, as the source says");
	TGTestExpectTrue(&outcome, inApp.footer == nil, "an empty in-app list has no footer");
	TGTestExpectEqualInteger(&outcome, inApp.rows.count, 0, "an empty in-app list has no rows");

	TGTableSection *exceptions = screen.sections[3];
	TGTestExpectTrue(&outcome, exceptions.header == nil && exceptions.footer == nil,
		"the exceptions section has neither heading nor footer");

	source.inAppHeaderText = @"OPEN IN-APP";
	source.inAppFooterText = @"These sites will still be opened in-app.";
	source.inAppEntries = @[ TGWebBrowserTestException(@"a.com", nil) ];
	TGTableScreen *withEntries = TGWebBrowserSettingsScreenBuild(source);
	TGTestExpectTrue(&outcome, [((TGTableSection *)withEntries.sections[1]).header isEqualToString:@"OPEN IN-APP"],
		"the in-app heading is the text the source gives");
	TGTestExpectTrue(&outcome, [((TGTableSection *)withEntries.sections[1]).footer isEqualToString:@"These sites will still be opened in-app."],
		"the in-app footer is the text the source gives when there are entries");
	return outcome;
}

@interface TGScreenSchemaRequestOwner : NSObject <TGTableScreenOwner>
@property (nonatomic, assign) NSUInteger policy;
@property (nonatomic, copy) NSString *errorText;
@property (nonatomic, assign) NSInteger finished;
@end

@implementation TGScreenSchemaRequestOwner

- (void)screen:(TGTableScreen *)screen requestFinishedWithPolicy:(TGTableRequestPolicy)policy errorText:(NSString *)errorText {
	self.policy = policy;
	self.errorText = errorText;
	self.finished++;
}

@end

TGTestOutcome TGScreenSchemaWebBrowserTestSwitchFailureReloadsAndAlerts(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGScreenSchemaStubWebBrowserSource *source = TGScreenSchemaWebBrowserSource(YES, NO);
	TGTableScreen *screen = TGWebBrowserSettingsScreenBuild(source);
	TGScreenSchemaRequestOwner *owner = [[TGScreenSchemaRequestOwner alloc] init];
	screen.owner = owner;
	TGTableRow *toggle = ((TGTableSection *)screen.sections[0]).rows[0];

	toggle.switchChanged(NO);
	TGTestExpectEqualInteger(&outcome, owner.finished, 0, "a change waits until the save completes");
	source.lastCompletion(NO);
	TGTestExpectEqualInteger(&outcome, owner.finished, 1, "a failed save finishes the request once");
	TGTestExpectTrue(&outcome, owner.policy == (TGTableRequestPolicyReload | TGTableRequestPolicyAlert),
		"a failed save reloads the screen and alerts");
	TGTestExpectTrue(&outcome, [owner.errorText isEqualToString:@"That setting could not be changed."],
		"the alert says the setting could not be changed");

	TGScreenSchemaRequestOwner *saved = [[TGScreenSchemaRequestOwner alloc] init];
	screen.owner = saved;
	toggle.switchChanged(YES);
	source.lastCompletion(YES);
	TGTestExpectEqualInteger(&outcome, saved.finished, 1, "a saved change finishes the request once");
	TGTestExpectTrue(&outcome, saved.policy == TGTableRequestPolicyNone, "a saved change neither reloads nor alerts");

	return outcome;
}

TGTestOutcome TGScreenSchemaWebBrowserTestSwitchRow(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGScreenSchemaStubWebBrowserSource *source = TGScreenSchemaWebBrowserSource(YES, NO);
	TGTableScreen *screen = TGWebBrowserSettingsScreenBuild(source);
	TGTableSection *links = screen.sections[0];
	TGTestExpectEqualInteger(&outcome, links.rows.count, 1, "the links section has one switch row");

	TGTableRow *toggle = links.rows[0];
	TGTestExpectTrue(&outcome, toggle.kind == TGTableRowKindSwitch && [toggle.identifier isEqualToString:@"external"],
		"the external row is a switch");
	TGTestExpectTrue(&outcome, [toggle.title isEqualToString:@"Open Links in External Browser"], "the switch is titled Open Links in External Browser");
	TGTestExpectTrue(&outcome, toggle.on, "the switch shows the state the source gives");
	TGTestExpectTrue(&outcome, toggle.enabled, "the switch is enabled");
	TGTestExpectTrue(&outcome, TGTableScreenSelectionForRow(toggle) == TGTableScreenSelectionNone,
		"the switch is changed by its control, not by selection");

	toggle.switchChanged(NO);
	toggle.switchChanged(YES);
	TGTestExpectTrue(&outcome, [TGScreenSchemaWebBrowserCalls(source) isEqualToString:@"setOpensLinksExternally:0,setOpensLinksExternally:1"],
		"toggling the switch hands the new state to setOpensLinksExternally:");
	return outcome;
}

TGTestOutcome TGScreenSchemaWebBrowserTestExceptionRowsAndRemoval(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGScreenSchemaStubWebBrowserSource *source = TGScreenSchemaWebBrowserSource(NO, YES);
	source.inAppEntries = @[ TGWebBrowserTestException(@"a.com", @"https://a.com/x"), TGWebBrowserTestException(@"b.org", nil) ];
	source.externalEntries = @[ TGWebBrowserTestException(@"c.net", nil) ];
	TGTableScreen *screen = TGWebBrowserSettingsScreenBuild(source);

	TGTestExpectEqualInteger(&outcome, ((TGTableSection *)screen.sections[1]).rows.count, 2, "two in-app exceptions are two rows");
	TGTestExpectEqualInteger(&outcome, ((TGTableSection *)screen.sections[2]).rows.count, 1, "one external exception is one row");

	TGTableRow *first = TGScreenSchemaWebBrowserRow(screen, 1, 0);
	TGTableRow *second = TGScreenSchemaWebBrowserRow(screen, 1, 1);
	TGTableRow *external = TGScreenSchemaWebBrowserRow(screen, 2, 0);
	TGTestExpectTrue(&outcome, [first.identifier isEqualToString:@"exception.in_app.0"] && [second.identifier isEqualToString:@"exception.in_app.1"],
		"in-app exception rows are identified by their position in the list");
	TGTestExpectTrue(&outcome, [external.identifier isEqualToString:@"exception.external.0"],
		"external exception rows are identified by their own list");
	TGTestExpectTrue(&outcome, [first.title isEqualToString:@"a.com"] && [second.title isEqualToString:@"b.org"] && [external.title isEqualToString:@"c.net"],
		"each exception row is titled with its domain");
	TGTestExpectTrue(&outcome, first.kind == TGTableRowKindValue && !first.copyable && first.detail == nil,
		"an exception row is a plain value row with no detail and no copy");
	TGTestExpectTrue(&outcome, TGTableScreenSelectionForRow(first) == TGTableScreenSelectionNone,
		"an exception row takes no selection; it is removed by swiping");
	TGTestExpectTrue(&outcome, first.removeAction != nil && second.removeAction != nil && external.removeAction != nil,
		"every exception row can be removed");
	TGTestExpectTrue(&outcome, TGTableScreenIndexPathForIdentifier(screen, @"exception.external.0") != nil
		&& [TGTableScreenIndexPathForIdentifier(screen, @"exception.external.0") indexAtPosition:0] == 2,
		"an external exception is found in the external section");

	first.removeAction();
	second.removeAction();
	external.removeAction();
	TGTestExpectTrue(&outcome, [TGScreenSchemaWebBrowserCalls(source) isEqualToString:@"removeException:https://a.com/x,removeException:b.org,removeException:c.net"],
		"removing a row removes its URL, or its domain when it has no URL");
	return outcome;
}

TGTestOutcome TGScreenSchemaWebBrowserTestExceptionsSection(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGScreenSchemaStubWebBrowserSource *none = TGScreenSchemaWebBrowserSource(NO, NO);
	TGTableScreen *withoutExceptions = TGWebBrowserSettingsScreenBuild(none);
	TGTableSection *actions = withoutExceptions.sections[3];
	TGTestExpectEqualInteger(&outcome, actions.rows.count, 1, "without exceptions only the add row is shown");

	TGTableRow *add = actions.rows[0];
	TGTestExpectTrue(&outcome, add.kind == TGTableRowKindLink && [add.identifier isEqualToString:@"add"], "the add row is a link row");
	TGTestExpectTrue(&outcome, [add.title isEqualToString:@"Add an Exception..."], "the add row is titled Add an Exception...");
	TGTestExpectTrue(&outcome, add.tone == TGTableRowToneInfo, "the add row is drawn in the info colour, not the action colour");
	TGTestExpectTrue(&outcome, !TGTableRowIsPlate(add.kind), "the add row is text, not a plate");
	TGTestExpectTrue(&outcome, add.enabled && TGTableScreenSelectionForRow(add) == TGTableScreenSelectionRun, "the add row is enabled and runs on selection");
	add.action();
	TGTestExpectTrue(&outcome, [TGScreenSchemaWebBrowserCalls(none) isEqualToString:@"addException"], "selecting the add row calls addException");

	TGScreenSchemaStubWebBrowserSource *some = TGScreenSchemaWebBrowserSource(NO, YES);
	TGTableScreen *withExceptions = TGWebBrowserSettingsScreenBuild(some);
	TGTableSection *withActions = withExceptions.sections[3];
	TGTestExpectEqualInteger(&outcome, withActions.rows.count, 2, "with exceptions the delete-all row is shown after the add row");
	TGTestExpectTrue(&outcome, [((TGTableRow *)withActions.rows[0]).identifier isEqualToString:@"add"], "the add row stays first");

	TGTableRow *deleteAll = withActions.rows[1];
	TGTestExpectTrue(&outcome, deleteAll.kind == TGTableRowKindDestructiveAction && [deleteAll.identifier isEqualToString:@"delete_all"],
		"delete-all is a destructive row");
	TGTestExpectTrue(&outcome, [deleteAll.title isEqualToString:@"Delete All Exceptions"], "the destructive row is titled Delete All Exceptions");
	TGTestExpectTrue(&outcome, TGTableRowIsPlate(deleteAll.kind), "delete-all is the red plate");
	TGTestExpectTrue(&outcome, deleteAll.enabled, "delete-all is enabled");
	TGTestExpectTrue(&outcome, TGTableScreenSelectionForRow(deleteAll) == TGTableScreenSelectionRun, "delete-all runs on tap");
	deleteAll.action();
	TGTestExpectTrue(&outcome, [TGScreenSchemaWebBrowserCalls(some) isEqualToString:@"deleteAllExceptions"], "tapping delete-all calls deleteAllExceptions");
	return outcome;
}

TGTestOutcome TGScreenSchemaWebBrowserTestRemovalURLAndRows(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [TGWebBrowserExceptionRemovalURL(TGWebBrowserTestException(@"d", @"https://d/x")) isEqualToString:@"https://d/x"],
		"an exception with a URL is removed by its URL");
	TGTestExpectTrue(&outcome, [TGWebBrowserExceptionRemovalURL(TGWebBrowserTestException(@"d", nil)) isEqualToString:@"d"],
		"an exception without a URL is removed by its domain");
	TGTestExpectTrue(&outcome, [TGWebBrowserExceptionRemovalURL(TGWebBrowserTestException(@"d", @"")) isEqualToString:@"d"],
		"an exception with an empty URL is removed by its domain");

	__block NSMutableArray *removed = [NSMutableArray array];
	NSArray *rows = TGWebBrowserExceptionRows(@[ TGWebBrowserTestException(@"a", nil), TGWebBrowserTestException(@"b", nil), TGWebBrowserTestException(@"c", nil) ], @"exception.x",
		^(NSString *url) {
			[removed addObject:url];
		});
	TGTestExpectEqualInteger(&outcome, rows.count, 3, "each entry becomes one row");
	TGTestExpectTrue(&outcome, [((TGTableRow *)rows[2]).identifier isEqualToString:@"exception.x.2"], "the identifier counts from zero");
	((TGTableRow *)rows[1]).removeAction();
	TGTestExpectTrue(&outcome, [removed isEqualToArray:@[ @"b" ]], "a row removes only its own entry");

	TGTestExpectEqualInteger(&outcome, TGWebBrowserExceptionRows(@[], @"exception.x", ^(NSString __unused *url) {}).count, 0,
		"an empty list has no rows");
	return outcome;
}

TGTestOutcome TGScreenSchemaWebBrowserTestRedrawAfterChange(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGScreenSchemaStubWebBrowserSource *before = TGScreenSchemaWebBrowserSource(YES, NO);
	TGScreenSchemaStubWebBrowserSource *after = TGScreenSchemaWebBrowserSource(YES, NO);
	NSArray *changed = TGTableScreenChangedIndexPaths(TGWebBrowserSettingsScreenBuild(before), TGWebBrowserSettingsScreenBuild(after));
	TGTestExpectEqualInteger(&outcome, changed.count, 1, "a rebuild of an unchanged web browser screen redraws only its switch");
	TGTestExpectTrue(&outcome, changed.count == 1 && [changed[0] indexAtPosition:0] == 0 && [changed[0] indexAtPosition:1] == 0,
		"the redrawn path is the switch in the links section");

	after.opensExternally = NO;
	NSArray *flipped = TGTableScreenChangedIndexPaths(TGWebBrowserSettingsScreenBuild(before), TGWebBrowserSettingsScreenBuild(after));
	TGTestExpectEqualInteger(&outcome, flipped.count, 1, "a switch that the source reports differently is redrawn");

	after.anyExceptions = YES;
	TGTestExpectTrue(&outcome, TGTableScreenChangedIndexPaths(TGWebBrowserSettingsScreenBuild(before), TGWebBrowserSettingsScreenBuild(after)) == nil,
		"a new delete-all row changes the shape of the exceptions section, so the table is drawn again");
	return outcome;
}
