#import "tg_screen_schema_device_tests.h"
#import <Foundation/Foundation.h>
#import "TGDeviceController.h"
#import "TGDeviceListBridge.h"
#import "TGDeviceModels.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableScreenLayout.h"
#import "TGTableSection.h"

static NSString *const kTGScreenSchemaDeviceFooter = @"Vintage: iPhone 3GS and 4, iPod touch 4. Legacy: iPhone 4S, 5 and 5c, iPad 2 and later armv7 iPads, iPod touch 5. Modern: iPhone 5s and 6. Full: 6s and later. Tap a row to copy it.";

@interface TGScreenSchemaStubDeviceSource : NSObject <TGDeviceListHandler>
@property (nonatomic, copy) NSString *model;
@property (nonatomic, assign) NSInteger capabilityCount;
@end

@implementation TGScreenSchemaStubDeviceSource

- (void)loadModelsWithCompletion:(void (^)(TGDeviceModels *container, NSError *error))completion {
	NSMutableArray *models = [NSMutableArray array];
	for (NSInteger index = 0; index < self.capabilityCount; index++) {
		[models addObject:@{ @"identifier" : [NSString stringWithFormat:@"capability.%ld", (long)index], @"title" : @"Feature", @"detail" : @"on" }];
	}
	TGDeviceModels *container = [[TGDeviceModels alloc] init];
	container.models = models;
	completion(container, nil);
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

static BOOL TGScreenSchemaDevicePathIs(NSIndexPath *path, NSUInteger section, NSUInteger row) {
	return path != nil && path.length == 2 && [path indexAtPosition:0] == section && [path indexAtPosition:1] == row;
}

TGTestOutcome TGScreenSchemaDeviceTestShape(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *screen = TGScreenSchemaDeviceScreen(nil, 3);
	TGTestExpectTrue(&outcome, [screen.title isEqualToString:@"Device"], "the device screen is titled Device");
	TGTestExpectTrue(&outcome, [screen.copiedText isEqualToString:@"copied"], "copied rows say copied");
	TGTestExpectEqualInteger(&outcome, screen.sections.count, 2, "the device screen has a hardware section and a features section");

	TGTableSection *hardware = screen.sections[0];
	TGTableSection *features = screen.sections[1];
	TGTestExpectTrue(&outcome, [hardware.identifier isEqualToString:@"hardware"] && [features.identifier isEqualToString:@"features"],
		"the sections are identified as hardware and features");
	TGTestExpectTrue(&outcome, [hardware.header isEqualToString:@"Hardware"], "the hardware section is headed Hardware");
	TGTestExpectTrue(&outcome, [features.header isEqualToString:@"Features"], "the features section is headed Features");
	TGTestExpectTrue(&outcome, [hardware.footer isEqualToString:kTGScreenSchemaDeviceFooter], "the hardware footer is the English text of the original screen");
	TGTestExpectTrue(&outcome, [features.footer isEqualToString:@"Features footer"], "the features footer comes from the data source");
	TGTestExpectEqualInteger(&outcome, hardware.rows.count, 7, "the hardware section has seven rows");
	TGTestExpectEqualInteger(&outcome, features.rows.count, 3, "the features section has one row per capability");

	return outcome;
}

TGTestOutcome TGScreenSchemaDeviceTestRowsAndRouting(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *screen = TGScreenSchemaDeviceScreen(nil, 3);
	NSArray *titles = @[ @"Model", @"Identifier", @"Chip and memory", @"Screen", @"Operating System", @"Free space", @"Tier" ];
	NSArray *identifiers = @[ @"model", @"identifier", @"chip", @"screen", @"system", @"free", @"tier" ];
	for (NSUInteger index = 0; index < titles.count; index++) {
		TGTableRow *row = ((TGTableSection *)screen.sections[0]).rows[index];
		TGTestExpectTrue(&outcome, [row.title isEqualToString:titles[index]], "a hardware row carries its original title");
		TGTestExpectTrue(&outcome, [row.identifier isEqualToString:identifiers[index]], "a hardware row carries its stable identifier");
		TGTestExpectTrue(&outcome, row.copyable && TGTableScreenSelectionForRow(row) == TGTableScreenSelectionCopy, "every hardware row copies on tap");
	}

	TGTableSection *hardware = screen.sections[0];
	TGTestExpectTrue(&outcome, [((TGTableRow *)hardware.rows[0]).detail isEqualToString:@"iPhone3,1"], "the model row shows the data source's model");
	TGTestExpectTrue(&outcome, [((TGTableRow *)hardware.rows[4]).detail isEqualToString:@"6.1.6"], "the operating system row shows the system version");
	TGTestExpectTrue(&outcome, [((TGTableRow *)hardware.rows[6]).detail isEqualToString:@"Legacy"], "the tier row shows the tier");

	TGTableRow *capability = ((TGTableSection *)screen.sections[1]).rows[1];
	TGTestExpectTrue(&outcome, [capability.title isEqualToString:@"Feature"] && [capability.detail isEqualToString:@"on"], "a capability row shows its title and value");
	TGTestExpectTrue(&outcome, TGTableScreenSelectionForRow(capability) == TGTableScreenSelectionNone, "a capability row is not tappable");
	TGTestExpectTrue(&outcome, TGScreenSchemaDevicePathIs(TGTableScreenIndexPathForIdentifier(screen, capability.identifier), 1, 1),
		"a capability is found in the features section by its identifier");
	TGTestExpectTrue(&outcome, TGTableScreenIndexPathForIdentifier(screen, @"features_capability.3") == nil, "a capability past the count is not in the screen");

	return outcome;
}

TGTestOutcome TGScreenSchemaDeviceTestCopyLine(void) {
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
