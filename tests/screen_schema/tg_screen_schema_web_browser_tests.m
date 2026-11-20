#import "tg_screen_schema_web_browser_tests.h"
#import "TDFixtures.h"
#import <Foundation/Foundation.h>
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableScreenLayout.h"
#import "TGTableSection.h"
#import "TGWebBrowserExceptionRows.h"
#import "TGWebBrowserSettingsFields.h"
#import "TGWebBrowserSettingsController.h"
#import "TDLib.h"

static NSString *const kTGScreenSchemaWebBrowserLinksFooter = @"Links you tap in Telegram open here, unless a website below is set to always open the other way.";

@interface TGScreenSchemaStubWebBrowserItem : NSObject <TGWebBrowserSettingsItem>

@property (nonatomic, copy) NSString *detail;
@property (nonatomic, assign) long long rowId;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *url;

@end

@implementation TGScreenSchemaStubWebBrowserItem

@end

static NSArray *TGScreenSchemaWebBrowserItems(NSArray *entries);

@interface TGScreenSchemaStubWebBrowserBridge : NSObject <TGWebBrowserSettingsBridge>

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

@implementation TGScreenSchemaStubWebBrowserBridge

- (TGWebBrowserSettingsContent *)content {
	TGWebBrowserSettingsContent *content = [[TGWebBrowserSettingsContent alloc] init];
	content.inAppRows = TGScreenSchemaWebBrowserItems(self.inAppEntries);
	content.externalRows = TGScreenSchemaWebBrowserItems(self.externalEntries);
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	if (completion)
		completion(nil);
}

- (BOOL)opensLinksExternally {
	return self.opensExternally;
}

- (NSString *)inAppHeader {
	return self.inAppHeaderText;
}

- (NSString *)inAppFooter {
	return self.inAppFooterText;
}

- (NSString *)externalHeader {
	return self.externalHeaderText;
}

- (BOOL)hasExceptions {
	return self.anyExceptions;
}

- (void)addException {
	[self.calls addObject:@"addException"];
}

- (void)deleteAllExceptions {
	[self.calls addObject:@"deleteAllExceptions"];
}

- (void)setOpensLinksExternally:(BOOL)value completion:(void (^)(BOOL success))completion {
	[self.calls addObject:value ? @"setOpensLinksExternally:1" : @"setOpensLinksExternally:0"];
	self.lastCompletion = completion;
}

- (void)removeItem:(id<TGWebBrowserSettingsItem>)item {
	[self.calls addObject:[@"removeException:" stringByAppendingString:item.url]];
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

static NSArray *TGScreenSchemaWebBrowserItems(NSArray *entries) {
	NSMutableArray *items = [NSMutableArray array];
	for (TDWebDomainException *entry in entries) {
		TGScreenSchemaStubWebBrowserItem *item = [[TGScreenSchemaStubWebBrowserItem alloc] init];
		item.title = entry.domain;
		item.url = TGWebBrowserExceptionRemovalURL(entry);
		item.rowId = (long long)items.count;
		[items addObject:item];
	}
	return items;
}

static TGScreenSchemaStubWebBrowserBridge *TGScreenSchemaWebBrowserSource(BOOL opensExternally, BOOL anyExceptions) {
	TGScreenSchemaStubWebBrowserBridge *bridge = [[TGScreenSchemaStubWebBrowserBridge alloc] init];
	bridge.calls = [NSMutableArray array];
	bridge.opensExternally = opensExternally;
	bridge.anyExceptions = anyExceptions;
	bridge.inAppHeaderText = @"OPEN IN-APP";
	bridge.externalHeaderText = @"DON'T OPEN IN-APP";
	bridge.inAppEntries = @[];
	bridge.externalEntries = @[];
	return bridge;
}

static TGWebBrowserSettingsController *TGScreenSchemaWebBrowserBuild(TGScreenSchemaStubWebBrowserBridge *bridge) {
	TGWebBrowserSettingsController *controller = [[TGWebBrowserSettingsController alloc] initWithBridge:bridge];
	[controller refreshScreen];
	return controller;
}

static NSString *TGScreenSchemaWebBrowserCalls(TGScreenSchemaStubWebBrowserBridge *bridge) {
	return [bridge.calls componentsJoinedByString:@","];
}

static TGTableRow *TGScreenSchemaWebBrowserRow(TGTableScreen *screen, NSUInteger section, NSUInteger row) {
	return ((TGTableSection *)screen.sections[section]).rows[row];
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

TGTestOutcome TGScreenSchemaWebBrowserTestFidelity(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGScreenSchemaStubWebBrowserBridge *bridge = TGScreenSchemaWebBrowserSource(YES, YES);
	TGWebBrowserSettingsController *controller = TGScreenSchemaWebBrowserBuild(bridge);
	TGTableScreen *screen = controller.screen;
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

	TGScreenSchemaStubWebBrowserBridge *bridge = TGScreenSchemaWebBrowserSource(NO, NO);
	bridge.inAppHeaderText = nil;
	bridge.externalHeaderText = nil;
	TGWebBrowserSettingsController *controller = TGScreenSchemaWebBrowserBuild(bridge);
	TGTableScreen *screen = controller.screen;
	TGTestExpectTrue(&outcome, [screen.title isEqualToString:@"Web Browser"], "the web browser screen is titled Web Browser");
	TGTestExpectEqualInteger(&outcome, screen.sections.count, 4, "the web browser screen has four sections");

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

	bridge.inAppHeaderText = @"OPEN IN-APP";
	bridge.inAppFooterText = @"These sites will still be opened in-app.";
	bridge.inAppEntries = @[ TGWebBrowserTestException(@"a.com", nil) ];
	TGWebBrowserSettingsController *withController = TGScreenSchemaWebBrowserBuild(bridge);
	TGTableScreen *withEntries = withController.screen;
	TGTestExpectTrue(&outcome, [((TGTableSection *)withEntries.sections[1]).header isEqualToString:@"OPEN IN-APP"],
		"the in-app heading is the text the source gives");
	TGTestExpectTrue(&outcome, [((TGTableSection *)withEntries.sections[1]).footer isEqualToString:@"These sites will still be opened in-app."],
		"the in-app footer is the text the source gives when there are entries");
	return outcome;
}

TGTestOutcome TGScreenSchemaWebBrowserTestSwitchFailureReloadsAndAlerts(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGScreenSchemaStubWebBrowserBridge *bridge = TGScreenSchemaWebBrowserSource(YES, NO);
	TGWebBrowserSettingsController *controller = TGScreenSchemaWebBrowserBuild(bridge);
	TGTableScreen *screen = controller.screen;
	TGScreenSchemaRequestOwner *owner = [[TGScreenSchemaRequestOwner alloc] init];
	screen.owner = owner;
	TGTableRow *toggle = ((TGTableSection *)screen.sections[0]).rows[0];

	toggle.switchChanged(NO);
	TGTestExpectEqualInteger(&outcome, owner.finished, 0, "a change waits until the save completes");
	bridge.lastCompletion(NO);
	TGTestExpectEqualInteger(&outcome, owner.finished, 1, "a failed save finishes the request once");
	TGTestExpectTrue(&outcome, owner.policy == (TGTableRequestPolicyReload | TGTableRequestPolicyAlert),
		"a failed save reloads the screen and alerts");
	TGTestExpectTrue(&outcome, [owner.errorText isEqualToString:@"That setting could not be changed."],
		"the alert says the setting could not be changed");

	TGScreenSchemaRequestOwner *saved = [[TGScreenSchemaRequestOwner alloc] init];
	screen.owner = saved;
	toggle.switchChanged(YES);
	bridge.lastCompletion(YES);
	TGTestExpectEqualInteger(&outcome, saved.finished, 1, "a saved change finishes the request once");
	TGTestExpectTrue(&outcome, saved.policy == TGTableRequestPolicyNone, "a saved change neither reloads nor alerts");

	return outcome;
}

TGTestOutcome TGScreenSchemaWebBrowserTestSwitchRow(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGScreenSchemaStubWebBrowserBridge *bridge = TGScreenSchemaWebBrowserSource(YES, NO);
	TGWebBrowserSettingsController *controller = TGScreenSchemaWebBrowserBuild(bridge);
	TGTableScreen *screen = controller.screen;
	TGTableSection *links = screen.sections[0];
	TGTestExpectEqualInteger(&outcome, links.rows.count, 1, "the links section has one switch row");

	TGTableRow *toggle = links.rows[0];
	TGTestExpectTrue(&outcome, toggle.kind == TGTableRowKindSwitch,
		"the external row is a switch");
	TGTestExpectTrue(&outcome, [toggle.title isEqualToString:@"Open Links in External Browser"], "the switch is titled Open Links in External Browser");
	TGTestExpectTrue(&outcome, toggle.on, "the switch shows the state the source gives");
	TGTestExpectTrue(&outcome, toggle.enabled, "the switch is enabled");
	TGTestExpectTrue(&outcome, TGTableScreenSelectionForRow(toggle) == TGTableScreenSelectionNone,
		"the switch is changed by its control, not by selection");

	toggle.switchChanged(NO);
	toggle.switchChanged(YES);
	TGTestExpectTrue(&outcome, [TGScreenSchemaWebBrowserCalls(bridge) isEqualToString:@"setOpensLinksExternally:0,setOpensLinksExternally:1"],
		"toggling the switch hands the new state to setOpensLinksExternally:");
	return outcome;
}

TGTestOutcome TGScreenSchemaWebBrowserTestExceptionRowsAndRemoval(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGScreenSchemaStubWebBrowserBridge *bridge = TGScreenSchemaWebBrowserSource(NO, YES);
	bridge.inAppEntries = @[ TGWebBrowserTestException(@"a.com", @"https://a.com/x"), TGWebBrowserTestException(@"b.org", nil) ];
	bridge.externalEntries = @[ TGWebBrowserTestException(@"c.net", nil) ];
	TGWebBrowserSettingsController *controller = TGScreenSchemaWebBrowserBuild(bridge);
	TGTableScreen *screen = controller.screen;

	TGTestExpectEqualInteger(&outcome, ((TGTableSection *)screen.sections[1]).rows.count, 2, "two in-app exceptions are two rows");
	TGTestExpectEqualInteger(&outcome, ((TGTableSection *)screen.sections[2]).rows.count, 1, "one external exception is one row");

	TGTableRow *first = TGScreenSchemaWebBrowserRow(screen, 1, 0);
	TGTableRow *second = TGScreenSchemaWebBrowserRow(screen, 1, 1);
	TGTableRow *external = TGScreenSchemaWebBrowserRow(screen, 2, 0);
	TGTestExpectTrue(&outcome, [first.title isEqualToString:@"a.com"] && [second.title isEqualToString:@"b.org"] && [external.title isEqualToString:@"c.net"],
		"each exception row is titled with its domain");
	TGTestExpectTrue(&outcome, first.kind == TGTableRowKindValue && !first.copyable && first.detail == nil,
		"an exception row is a plain value row with no detail and no copy");
	TGTestExpectTrue(&outcome, TGTableScreenSelectionForRow(first) == TGTableScreenSelectionNone,
		"an exception row takes no selection; it is removed by swiping");
	TGTestExpectTrue(&outcome, first.removeAction != nil && second.removeAction != nil && external.removeAction != nil,
		"every exception row can be removed");
	TGTestExpectEqualInteger(&outcome, [TGTableScreenIndexPathForIdentifier(screen, first.identifier) indexAtPosition:0], 1,
		"an in-app exception is found in the in-app section");

	first.removeAction();
	second.removeAction();
	external.removeAction();
	TGTestExpectTrue(&outcome, [TGScreenSchemaWebBrowserCalls(bridge) isEqualToString:@"removeException:https://a.com/x,removeException:b.org,removeException:c.net"],
		"removing a row removes its URL, or its domain when it has no URL");
	return outcome;
}

TGTestOutcome TGScreenSchemaWebBrowserTestExceptionsSection(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGScreenSchemaStubWebBrowserBridge *none = TGScreenSchemaWebBrowserSource(NO, NO);
	TGWebBrowserSettingsController *withoutController = TGScreenSchemaWebBrowserBuild(none);
	TGTableScreen *withoutExceptions = withoutController.screen;
	TGTableSection *actions = withoutExceptions.sections[3];
	TGTestExpectEqualInteger(&outcome, actions.rows.count, 1, "without exceptions only the add row is shown");

	TGTableRow *add = actions.rows[0];
	TGTestExpectTrue(&outcome, add.kind == TGTableRowKindLink, "the add row is a link row");
	TGTestExpectTrue(&outcome, [add.title isEqualToString:@"Add an Exception..."], "the add row is titled Add an Exception...");
	TGTestExpectTrue(&outcome, add.tone == TGTableRowToneInfo, "the add row is drawn in the info colour, not the action colour");
	TGTestExpectTrue(&outcome, !TGTableRowIsPlate(add.kind), "the add row is text, not a plate");
	TGTestExpectTrue(&outcome, add.enabled && TGTableScreenSelectionForRow(add) == TGTableScreenSelectionRun, "the add row is enabled and runs on selection");
	add.action();
	TGTestExpectTrue(&outcome, [TGScreenSchemaWebBrowserCalls(none) isEqualToString:@"addException"], "selecting the add row calls addException");

	TGScreenSchemaStubWebBrowserBridge *some = TGScreenSchemaWebBrowserSource(NO, YES);
	TGWebBrowserSettingsController *withController = TGScreenSchemaWebBrowserBuild(some);
	TGTableScreen *withExceptions = withController.screen;
	TGTableSection *withActions = withExceptions.sections[3];
	TGTestExpectEqualInteger(&outcome, withActions.rows.count, 2, "with exceptions the delete-all row is shown after the add row");
	TGTestExpectTrue(&outcome, TGScreenSchemaWebBrowserRow(withExceptions, 3, 0).kind == TGTableRowKindLink, "the add row stays first");

	TGTableRow *deleteAll = withActions.rows[1];
	TGTestExpectTrue(&outcome, deleteAll.kind == TGTableRowKindDestructiveAction, "delete-all is a destructive row");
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
	TGTestExpectTrue(&outcome, TGWebBrowserExceptionDetail(TGWebBrowserTestException(@"d", nil)) == nil,
		"an exception row carries no detail text");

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

	TGScreenSchemaStubWebBrowserBridge *before = TGScreenSchemaWebBrowserSource(YES, NO);
	TGScreenSchemaStubWebBrowserBridge *after = TGScreenSchemaWebBrowserSource(YES, NO);
	TGWebBrowserSettingsController *beforeController = TGScreenSchemaWebBrowserBuild(before);
	TGWebBrowserSettingsController *afterController = TGScreenSchemaWebBrowserBuild(after);
	NSArray *changed = TGTableScreenChangedIndexPaths(beforeController.screen, afterController.screen);
	TGTestExpectEqualInteger(&outcome, changed.count, 1, "a rebuild of an unchanged web browser screen redraws only its switch");
	TGTestExpectTrue(&outcome, changed.count == 1 && [changed[0] indexAtPosition:0] == 0 && [changed[0] indexAtPosition:1] == 0,
		"the redrawn path is the switch in the links section");

	after.opensExternally = NO;
	afterController = TGScreenSchemaWebBrowserBuild(after);
	NSArray *flipped = TGTableScreenChangedIndexPaths(beforeController.screen, afterController.screen);
	TGTestExpectEqualInteger(&outcome, flipped.count, 1, "a switch that the source reports differently is redrawn");

	after.anyExceptions = YES;
	afterController = TGScreenSchemaWebBrowserBuild(after);
	TGTestExpectTrue(&outcome, TGTableScreenChangedIndexPaths(beforeController.screen, afterController.screen) == nil,
		"a new delete-all row changes the shape of the exceptions section, so the table is drawn again");
	return outcome;
}
