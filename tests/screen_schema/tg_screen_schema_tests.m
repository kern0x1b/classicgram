#import "tg_screen_schema_tests.h"
#import <Foundation/Foundation.h>
#import "TGDeviceController.h"
#import "TGDeviceListBridge.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableScreenLayout.h"

static NSString *const kTGScreenSchemaEnglishDeviceFooter = @"Vintage: iPhone 3GS and 4, iPod touch 4. Legacy: iPhone 4S, 5 and 5c, iPad 2 and later armv7 iPads, iPod touch 5. Modern: iPhone 5s and 6. Full: 6s and later. Tap a row to copy it.";

@interface TGScreenSchemaStubDeviceSource : NSObject <TGDeviceListHandler>
@property (nonatomic, copy) NSString *model;
@property (nonatomic, assign) NSInteger capabilityCount;
@end

@implementation TGScreenSchemaStubDeviceSource

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion {
	NSMutableArray *models = [NSMutableArray array];
	for (NSInteger index = 0; index < self.capabilityCount; index++) {
		[models addObject:@{ @"identifier" : [NSString stringWithFormat:@"capability.%ld", (long)index], @"title" : @"Feature", @"detail" : @"on" }];
	}
	completion(models, nil);
}

- (NSString *)modelName {
	return self.model ?: @"iPhone3,1";
}

- (NSString *)machine {
	return @"iPhone3,1";
}

- (NSString *)chipAndMemory {
	return @"A4, 512 MB";
}

- (NSString *)screenText {
	return @"320 x 480 @2x";
}

- (NSString *)systemVersion {
	return @"6.1.6";
}

- (NSString *)freeSpaceText {
	return @"1.2 GB";
}

- (NSString *)tierName {
	return @"Legacy";
}

- (NSString *)featuresFooter {
	return @"Features footer";
}

@end

static TGTableScreen *TGScreenSchemaDeviceScreen(NSString *model, NSInteger capabilityCount) {
	static NSMutableArray *keep;
	if (!keep)
		keep = [NSMutableArray array];
	TGScreenSchemaStubDeviceSource *source = [[TGScreenSchemaStubDeviceSource alloc] init];
	source.model = model;
	source.capabilityCount = capabilityCount;
	TGDeviceListBridge *bridge = [[TGDeviceListBridge alloc] init];
	bridge.handler = source;
	[keep addObject:source];
	[keep addObject:bridge];
	[bridge loadWithCompletion:^(NSError *error) {}];
	TGDeviceController *controller = [[TGDeviceController alloc] initWithBridge:bridge];
	[keep addObject:controller];
	[controller refreshScreen];
	return controller.screen;
}

static TGTableScreen *TGScreenSchemaSampleScreen(NSString *firstDetail, NSString *footer) {
	TGTableScreen *screen = [TGTableScreen screenWithTitle:@"Sample" copiedText:@"copied" fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *first = [TGTableSection sectionWithIdentifier:@"first" header:@"One" footer:nil];
	[first addRow:[TGTableRow valueRowWithIdentifier:@"a" title:@"A" detail:firstDetail copyable:YES]];
	[first addRow:[TGTableRow valueRowWithIdentifier:@"b" title:@"B" detail:@"2" copyable:NO]];
	[screen addSection:first];
	TGTableSection *second = [TGTableSection sectionWithIdentifier:@"second" header:nil footer:footer];
	[second addRow:[TGTableRow valueRowWithIdentifier:@"c" title:@"C" detail:@"3" copyable:NO]];
	[screen addSection:second];
	return screen;
}

static NSIndexPath *TGScreenSchemaPath(NSUInteger section, NSUInteger row) {
	NSUInteger indexes[2] = {section, row};
	return [NSIndexPath indexPathWithIndexes:indexes length:2];
}

static BOOL TGScreenSchemaPathIs(NSIndexPath *path, NSUInteger section, NSUInteger row) {
	return path != nil && path.length == 2 && [path indexAtPosition:0] == section && [path indexAtPosition:1] == row;
}

TGTestOutcome TGScreenSchemaTestRowKindsAndHeights(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, !TGTableRowIsPlate(TGTableRowKindValue), "a value row is not a plate");
	TGTestExpectTrue(&outcome, !TGTableRowIsPlate(TGTableRowKindDisclosure), "a disclosure row is not a plate");
	TGTestExpectTrue(&outcome, !TGTableRowIsPlate(TGTableRowKindSwitch), "a switch row is not a plate");
	TGTestExpectTrue(&outcome, TGTableRowIsPlate(TGTableRowKindAction), "an action row is a plate");
	TGTestExpectTrue(&outcome, TGTableRowIsPlate(TGTableRowKindDestructiveAction), "a destructive action is a plate");

	TGTestExpectTrue(&outcome, TGTableRowHasDisclosure(TGTableRowKindDisclosure), "a disclosure row shows the chevron");
	TGTestExpectTrue(&outcome, !TGTableRowHasDisclosure(TGTableRowKindValue), "a value row shows no chevron");
	TGTestExpectTrue(&outcome, !TGTableRowHasDisclosure(TGTableRowKindDestructiveAction), "a destructive action shows no chevron");

	TGTestExpectEqualDouble(&outcome, TGTableScreenRowHeight(TGTableRowKindValue, 45, 44), 44, 0.0001, "a value row is 44 points");
	TGTestExpectEqualDouble(&outcome, TGTableScreenRowHeight(TGTableRowKindDisclosure, 45, 44), 44, 0.0001, "a disclosure row is 44 points");
	TGTestExpectEqualDouble(&outcome, TGTableScreenRowHeight(TGTableRowKindSwitch, 45, 44), 44, 0.0001, "a switch row is 44 points");
	TGTestExpectEqualDouble(&outcome, TGTableScreenRowHeight(TGTableRowKindAction, 45, 44), 45, 0.0001, "an action plate takes the plate height");
	TGTestExpectEqualDouble(&outcome, TGTableScreenRowHeight(TGTableRowKindDestructiveAction, 52, 44), 52, 0.0001, "a destructive plate takes the plate height it is given");
	TGTestExpectEqualDouble(&outcome, TGTableScreenDetailRowHeight(44, 1, 16), 44, 0.0001, "a row with one detail line keeps its height");
	TGTestExpectEqualDouble(&outcome, TGTableScreenDetailRowHeight(44, 2, 16), 60, 0.0001, "a row with two detail lines adds one measured detail line");
	TGTestExpectEqualDouble(&outcome, TGTableScreenDetailRowHeight(56, 3, 16), 88, 0.0001, "every extra detail line adds its measured height");

	return outcome;
}

TGTestOutcome TGScreenSchemaTestHeaderAndFooterHeights(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectEqualDouble(&outcome, TGTableScreenHeaderHeight(@"Hardware", 8), 46, 0.0001, "a titled section header is 46 points");
	TGTestExpectEqualDouble(&outcome, TGTableScreenHeaderHeight(nil, 8), 8, 0.0001, "an untitled section header is the 8 point gap");
	TGTestExpectEqualDouble(&outcome, TGTableScreenHeaderHeight(@"", 8), 8, 0.0001, "an empty section header is the 8 point gap");

	TGTestExpectEqualDouble(&outcome, TGTableScreenFooterHeight(nil, 0, 1), 1, 0.0001, "a missing footer is a one point hairline");
	TGTestExpectEqualDouble(&outcome, TGTableScreenFooterHeight(@"Text", 0, 1), 1, 0.0001, "a footer that measured nothing is the one point hairline");
	TGTestExpectEqualDouble(&outcome, TGTableScreenFooterHeight(@"Text", 58, 1), 58, 0.0001, "a footer takes its measured height");

	return outcome;
}

TGTestOutcome TGScreenSchemaTestIdentifierLookup(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *screen = TGScreenSchemaSampleScreen(@"1", @"Footer");
	TGTestExpectTrue(&outcome, TGScreenSchemaPathIs(TGTableScreenIndexPathForIdentifier(screen, @"a"), 0, 0),
		"the first row of the first section is found by its identifier");
	TGTestExpectTrue(&outcome, TGScreenSchemaPathIs(TGTableScreenIndexPathForIdentifier(screen, @"b"), 0, 1),
		"the second row of the first section is found by its identifier");
	TGTestExpectTrue(&outcome, TGScreenSchemaPathIs(TGTableScreenIndexPathForIdentifier(screen, @"c"), 1, 0),
		"a row in a later section is found in that section");
	TGTestExpectTrue(&outcome, TGTableScreenIndexPathForIdentifier(screen, @"missing") == nil,
		"an unknown identifier finds no row");
	TGTestExpectTrue(&outcome, TGTableScreenIndexPathForIdentifier(screen, nil) == nil,
		"a nil identifier finds no row");

	return outcome;
}

TGTestOutcome TGScreenSchemaTestRowAtIndexPath(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *screen = TGScreenSchemaSampleScreen(@"1", @"Footer");
	TGTestExpectTrue(&outcome, [TGTableScreenRowAtIndexPath(screen, TGScreenSchemaPath(0, 1)).identifier isEqualToString:@"b"],
		"the path (0, 1) routes to the second row of the first section");
	TGTestExpectTrue(&outcome, [TGTableScreenRowAtIndexPath(screen, TGScreenSchemaPath(1, 0)).identifier isEqualToString:@"c"],
		"the path (1, 0) routes to the row of the second section");
	TGTestExpectTrue(&outcome, TGTableScreenRowAtIndexPath(screen, TGScreenSchemaPath(1, 1)) == nil,
		"a row past the end of its section routes to nothing");
	TGTestExpectTrue(&outcome, TGTableScreenRowAtIndexPath(screen, TGScreenSchemaPath(2, 0)) == nil,
		"a section past the end routes to nothing");
	TGTestExpectTrue(&outcome, TGTableScreenRowAtIndexPath(screen, TGScreenSchemaPath(0, 2)) == nil,
		"a row index past the last row of the first section routes to nothing");
	TGTestExpectTrue(&outcome, TGTableScreenRowAtIndexPath(screen, nil) == nil,
		"a nil path routes to nothing");

	return outcome;
}

TGTestOutcome TGScreenSchemaTestSelectionRouting(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableRow *copyable = [TGTableRow valueRowWithIdentifier:@"x" title:@"X" detail:@"1" copyable:YES];
	TGTableRow *plain = [TGTableRow valueRowWithIdentifier:@"y" title:@"Y" detail:@"2" copyable:NO];
	TGTableRow *disclosure = [TGTableRow disclosureRowWithIdentifier:@"z" title:@"Z" detail:nil action:^{}];
	TGTableRow *enabledAction = [TGTableRow actionRowWithIdentifier:@"e" title:@"E" enabled:YES action:^{}];
	TGTableRow *disabledAction = [TGTableRow actionRowWithIdentifier:@"d" title:@"D" enabled:NO action:^{}];
	TGTableRow *destructive = [TGTableRow destructiveRowWithIdentifier:@"f" title:@"F" enabled:YES action:^{}];
	TGTableRow *disabledDestructive = [TGTableRow destructiveRowWithIdentifier:@"g" title:@"G" enabled:NO action:^{}];
	TGTableRow *toggle = [TGTableRow switchRowWithIdentifier:@"s" title:@"S" on:YES changed:^(BOOL on) {}];
	TGTableRow *actionWithoutBlock = [TGTableRow actionRowWithIdentifier:@"n" title:@"N" enabled:YES action:nil];

	TGTestExpectTrue(&outcome, TGTableScreenSelectionForRow(copyable) == TGTableScreenSelectionCopy,
		"a copyable value row copies on selection");
	TGTestExpectTrue(&outcome, TGTableScreenSelectionForRow(plain) == TGTableScreenSelectionNone,
		"a value row that is not copyable selects nothing");
	TGTestExpectTrue(&outcome, TGTableScreenSelectionForRow(disclosure) == TGTableScreenSelectionRun,
		"a disclosure row runs its action on selection");
	TGTestExpectTrue(&outcome, TGTableScreenSelectionForRow(enabledAction) == TGTableScreenSelectionRun,
		"an enabled action runs on selection");
	TGTestExpectTrue(&outcome, TGTableScreenSelectionForRow(disabledAction) == TGTableScreenSelectionNone,
		"a disabled action selects nothing");
	TGTestExpectTrue(&outcome, TGTableScreenSelectionForRow(destructive) == TGTableScreenSelectionRun,
		"an enabled destructive action runs on selection");
	TGTestExpectTrue(&outcome, TGTableScreenSelectionForRow(disabledDestructive) == TGTableScreenSelectionNone,
		"a disabled destructive action selects nothing");
	TGTestExpectTrue(&outcome, TGTableScreenSelectionForRow(toggle) == TGTableScreenSelectionNone,
		"a switch row is toggled by its control, not by selection");
	TGTestExpectTrue(&outcome, TGTableScreenSelectionForRow(actionWithoutBlock) == TGTableScreenSelectionNone,
		"an action with no block selects nothing");

	return outcome;
}

TGTestOutcome TGScreenSchemaTestCopyLine(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [TGTableScreenCopyLine(@"Model", @"iPhone3,1") isEqualToString:@"Model: iPhone3,1"],
		"the copied line is the title, a colon and the value");
	TGTestExpectTrue(&outcome, [TGTableScreenCopyLine(@"Model", @"") isEqualToString:@"Model: "],
		"an empty value copies the title, a colon and nothing after it");
	TGTestExpectTrue(&outcome, [TGTableScreenCopyLine(@"", @"x") isEqualToString:@": x"],
		"an empty title copies a colon and the value");

	return outcome;
}

TGTestOutcome TGScreenSchemaTestChangedIndexPathsOfSameShape(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *unchanged = TGTableScreenChangedIndexPaths(TGScreenSchemaSampleScreen(@"1", @"Footer"),
		TGScreenSchemaSampleScreen(@"1", @"Footer"));
	TGTestExpectTrue(&outcome, unchanged != nil && unchanged.count == 0,
		"two equal screens of one shape change no row");

	NSArray *oneRow = TGTableScreenChangedIndexPaths(TGScreenSchemaSampleScreen(@"1", @"Footer"),
		TGScreenSchemaSampleScreen(@"9", @"Footer"));
	TGTestExpectTrue(&outcome, oneRow.count == 1 && TGScreenSchemaPathIs(oneRow.firstObject, 0, 0),
		"a changed detail marks only its own row");

	NSArray *none = TGTableScreenChangedIndexPaths(nil, TGScreenSchemaSampleScreen(@"1", @"Footer"));
	TGTestExpectTrue(&outcome, none == nil, "with no previous screen every row must be drawn again");

	return outcome;
}

TGTestOutcome TGScreenSchemaTestChangedIndexPathsOfDifferentShape(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *base = TGScreenSchemaSampleScreen(@"1", @"Footer");

	TGTableScreen *footerChanged = TGScreenSchemaSampleScreen(@"1", @"Other footer");
	NSArray *footerRows = TGTableScreenChangedIndexPaths(base, footerChanged);
	TGTestExpectTrue(&outcome, footerRows != nil && footerRows.count == 0,
		"a changed footer text changes no row, so its label is updated in place");
	TGTestExpectTrue(&outcome, [TGTableScreenFooterChanges(base, footerChanged) containsIndex:1],
		"the changed footer is reported for an in-place update");

	TGTableScreen *extraSection = TGScreenSchemaSampleScreen(@"1", @"Footer");
	[extraSection addSection:[TGTableSection sectionWithIdentifier:@"third" header:nil footer:nil]];
	TGTestExpectTrue(&outcome, TGTableScreenChangedIndexPaths(base, extraSection) == nil,
		"a different number of sections needs the whole table drawn again");

	TGTableScreen *extraRow = TGScreenSchemaSampleScreen(@"1", @"Footer");
	[(TGTableSection *)extraRow.sections[1] addRow:[TGTableRow valueRowWithIdentifier:@"d" title:@"D" detail:@"4" copyable:NO]];
	TGTestExpectTrue(&outcome, TGTableScreenChangedIndexPaths(base, extraRow) == nil,
		"a different number of rows needs the whole table drawn again");

	TGTableScreen *renamedSection = [TGTableScreen screenWithTitle:@"Sample" copiedText:@"copied" fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	[renamedSection addSection:[TGTableSection sectionWithIdentifier:@"other" header:@"One" footer:nil]];
	[renamedSection addSection:[TGTableSection sectionWithIdentifier:@"second" header:nil footer:@"Footer"]];
	TGTestExpectTrue(&outcome, TGTableScreenChangedIndexPaths(base, renamedSection) == nil,
		"a renamed section needs the whole table drawn again");

	TGTableScreen *sample = TGScreenSchemaSampleScreen(@"1", @"Footer");
	TGTableScreen *otherRowId = [TGTableScreen screenWithTitle:@"Sample" copiedText:@"copied" fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *first = [TGTableSection sectionWithIdentifier:@"first" header:@"One" footer:nil];
	[first addRow:[TGTableRow valueRowWithIdentifier:@"a" title:@"A" detail:@"1" copyable:YES]];
	[first addRow:[TGTableRow valueRowWithIdentifier:@"renamed" title:@"B" detail:@"2" copyable:NO]];
	[otherRowId addSection:first];
	[otherRowId addSection:[TGTableSection sectionWithIdentifier:@"second" header:nil footer:@"Footer"]];
	[(TGTableSection *)otherRowId.sections[1] addRow:[TGTableRow valueRowWithIdentifier:@"c" title:@"C" detail:@"3" copyable:NO]];
	TGTestExpectTrue(&outcome, TGTableScreenChangedIndexPaths(sample, otherRowId) == nil,
		"a row with another identifier is a different row, so the table is drawn again");

	return outcome;
}

TGTestOutcome TGScreenSchemaTestCopiedIndicatorInterval(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectEqualDouble(&outcome, TGTableScreenCopiedIndicatorInterval(), 1.2, 0.0000001,
		"the copied indicator stays for 1.2 seconds, as the device screen always did");

	return outcome;
}

TGTestOutcome TGScreenSchemaTestRowFactories(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableRow *value = [TGTableRow valueRowWithIdentifier:@"v" title:@"V" detail:@"1" copyable:YES];
	TGTestExpectTrue(&outcome, value.kind == TGTableRowKindValue && value.copyable && value.enabled,
		"a value row is copyable and enabled by default");
	TGTestExpectTrue(&outcome, value.tone == TGTableRowToneNormal, "a row is drawn in the normal tone by default");

	TGTableRow *disclosure = [TGTableRow disclosureRowWithIdentifier:@"p" title:@"P" detail:nil action:^{}];
	TGTestExpectTrue(&outcome, disclosure.kind == TGTableRowKindDisclosure && disclosure.action != nil,
		"a disclosure row keeps its action");

	__block BOOL reported = NO;
	TGTableRow *switchRow = [TGTableRow switchRowWithIdentifier:@"s" title:@"S" on:NO changed:^(BOOL on) {
		reported = on;
	}];
	TGTestExpectTrue(&outcome, switchRow.kind == TGTableRowKindSwitch && !switchRow.on, "a switch row keeps its state");
	switchRow.switchChanged(YES);
	TGTestExpectTrue(&outcome, reported, "a switch row hands the new state to its handler");

	TGTableRow *action = [TGTableRow actionRowWithIdentifier:@"a" title:@"A" enabled:NO action:^{}];
	TGTestExpectTrue(&outcome, action.kind == TGTableRowKindAction && !action.enabled, "an action row keeps its enabled flag");

	TGTableRow *destructive = [TGTableRow destructiveRowWithIdentifier:@"x" title:@"X" enabled:YES action:^{}];
	TGTestExpectTrue(&outcome, destructive.kind == TGTableRowKindDestructiveAction && destructive.enabled,
		"a destructive row is the destructive action kind");

	return outcome;
}

TGTestOutcome TGScreenSchemaTestDeviceDescriptionShape(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *screen = TGScreenSchemaDeviceScreen(nil, 3);
	TGTestExpectTrue(&outcome, [screen.title isEqualToString:@"Device"], "the device screen is titled Device");
	TGTestExpectTrue(&outcome, screen.fidelity.separator == TGTableSeparatorGrouped && screen.fidelity.alignment == TGTableAlignmentSystem
		&& screen.fidelity.linkHighlight == TGTableLinkHighlightSystem && screen.fidelity.appear == TGTableAppearReload,
		"the device screen states its original fidelity: grouped separator, system text, system highlight, reloaded on appear");
	TGTestExpectTrue(&outcome, [screen.copiedText isEqualToString:@"copied"], "copied rows say copied");
	TGTestExpectEqualInteger(&outcome, screen.sections.count, 2, "the device screen has a hardware section and a features section");

	TGTableSection *hardware = screen.sections[0];
	TGTableSection *features = screen.sections[1];
	TGTestExpectTrue(&outcome, [hardware.identifier isEqualToString:@"hardware"] && [features.identifier isEqualToString:@"features"],
		"the sections are identified as hardware and features");
	TGTestExpectTrue(&outcome, [hardware.header isEqualToString:@"Hardware"], "the hardware section is headed Hardware");
	TGTestExpectTrue(&outcome, [features.header isEqualToString:@"Features"], "the features section is headed Features");
	TGTestExpectTrue(&outcome, [hardware.footer isEqualToString:kTGScreenSchemaEnglishDeviceFooter],
		"the hardware footer is the English text of the original screen");
	TGTestExpectTrue(&outcome, [features.footer isEqualToString:@"Features footer"], "the features footer comes from the data source");
	TGTestExpectEqualInteger(&outcome, hardware.rows.count, 7, "the hardware section has seven rows");
	TGTestExpectEqualInteger(&outcome, features.rows.count, 3, "the features section has one row per capability");

	return outcome;
}

TGTestOutcome TGScreenSchemaTestDeviceDescriptionRowsAndRouting(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *screen = TGScreenSchemaDeviceScreen(nil, 3);
	NSArray *titles = @[ @"Model", @"Identifier", @"Chip and memory", @"Screen", @"Operating System", @"Free space", @"Tier" ];
	NSArray *identifiers = @[ @"model", @"identifier", @"chip", @"screen", @"system", @"free", @"tier" ];
	for (NSUInteger index = 0; index < titles.count; index++) {
		TGTableRow *row = ((TGTableSection *)screen.sections[0]).rows[index];
		TGTestExpectTrue(&outcome, [row.title isEqualToString:titles[index]],
			"a hardware row carries its original title");
		TGTestExpectTrue(&outcome, [row.identifier isEqualToString:identifiers[index]],
			"a hardware row carries its stable identifier");
		TGTestExpectTrue(&outcome, row.copyable && TGTableScreenSelectionForRow(row) == TGTableScreenSelectionCopy,
			"every hardware row copies on tap");
	}

	TGTableRow *modelRow = ((TGTableSection *)screen.sections[0]).rows[0];
	TGTableRow *systemRow = ((TGTableSection *)screen.sections[0]).rows[4];
	TGTableRow *tierRow = ((TGTableSection *)screen.sections[0]).rows[6];
	TGTestExpectTrue(&outcome, [modelRow.detail isEqualToString:@"iPhone3,1"], "the model row shows the data source's model");
	TGTestExpectTrue(&outcome, [systemRow.detail isEqualToString:@"6.1.6"], "the operating system row shows the system version");
	TGTestExpectTrue(&outcome, [tierRow.detail isEqualToString:@"Legacy"], "the tier row shows the tier");

	TGTableRow *capability = ((TGTableSection *)screen.sections[1]).rows[1];
	TGTestExpectTrue(&outcome, [capability.identifier isEqualToString:@"features_capability.1"], "capability rows are identified by their position");
	TGTestExpectTrue(&outcome, TGTableScreenSelectionForRow(capability) == TGTableScreenSelectionNone,
		"a capability row is not tappable");
	TGTestExpectTrue(&outcome, TGScreenSchemaPathIs(TGTableScreenIndexPathForIdentifier(screen, @"features_capability.1"), 1, 1),
		"a capability is found in the features section");
	TGTestExpectTrue(&outcome, TGTableScreenIndexPathForIdentifier(screen, @"features_capability.3") == nil,
		"a capability past the count is not in the screen");

	return outcome;
}

TGTestOutcome TGScreenSchemaTestDeviceDescriptionCopyLine(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *screen = TGScreenSchemaDeviceScreen(@"iPhone4,1", 0);
	TGTableRow *tier = ((TGTableSection *)screen.sections[0]).rows[6];
	TGTestExpectTrue(&outcome, [TGTableScreenCopyLine(tier.title, tier.detail) isEqualToString:@"Tier: Legacy"],
		"tapping the tier row copies its title and value as the original screen did");
	TGTableRow *model = ((TGTableSection *)screen.sections[0]).rows[0];
	TGTestExpectTrue(&outcome, [TGTableScreenCopyLine(model.title, model.detail) isEqualToString:@"Model: iPhone4,1"],
		"tapping the model row copies the data source's model");

	return outcome;
}

TGTestOutcome TGScreenSchemaTestDeviceDescriptionReload(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *before = TGScreenSchemaDeviceScreen(@"iPhone3,1", 3);
	NSArray *same = TGTableScreenChangedIndexPaths(before, TGScreenSchemaDeviceScreen(@"iPhone3,1", 3));
	TGTestExpectTrue(&outcome, same != nil && same.count == 0, "a rebuild with the same values changes no row");

	NSArray *oneValue = TGTableScreenChangedIndexPaths(before, TGScreenSchemaDeviceScreen(@"iPhone5,1", 3));
	TGTestExpectTrue(&outcome, oneValue.count == 1 && TGScreenSchemaPathIs(oneValue.firstObject, 0, 0),
		"a new model redraws only the model row");

	TGTestExpectTrue(&outcome, TGTableScreenChangedIndexPaths(before, TGScreenSchemaDeviceScreen(@"iPhone3,1", 2)) == nil,
		"a different number of capabilities redraws the whole table");

	return outcome;
}
