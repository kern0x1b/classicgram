#import "TGBusinessLocationController.h"
#import "TGBusinessLocationContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"
#import "TGTableLocationMapData.h"
#import "TGBusinessLocationPickerViewController.h"

@interface TGBusinessLocationController ()

@property (nonatomic, strong) id<TGBusinessLocationBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;
- (void)save;
- (void)openLocationPicker;

@end

@implementation TGBusinessLocationController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGBusinessLocationBridge>)bridge {
	__block __weak TGBusinessLocationController *controller = nil;
	self = [super initWithBuilder:^{ return [controller buildScreen]; } style:TGTableStyleGrouped];
	if (!self)
		return nil;
	controller = self;
	self.ownedBridge = bridge;
	self.bridge = bridge;
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	if (self.bridge == nil)
		[NSException raise:NSInternalInconsistencyException format:@"%@ has no bridge: pass one to initWithBridge:, or set bridge in init", NSStringFromClass([self class])];
	[self loadContent];
}

- (BOOL)canSave {
	return !self.saving && self.loaded && !self.loadFailed;
}

- (void)loadContent {
	__weak TGBusinessLocationController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGBusinessLocationController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			strongSelf.loadFailed = YES;
			[strongSelf refreshScreen];
			[[TGTableKit environment] presentToastText:TGStr_Toast_CouldNotLoadBusinessSettings() inView:strongSelf.navigationController.view];
			return;
		}
		strongSelf.loaded = YES;
		[strongSelf refreshScreen];
	}];
}

- (void)save {
	if (self.saving)
		return;
	[self.tableView endEditing:YES];
	TGBusinessLocationContent *content = [self.bridge content];
	NSString *trimmedAddressText = [content.addressText stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
	if (!trimmedAddressText.length && content.hasPoint) {
		[[TGTableKit environment] presentAlertText:TGStr_BusinessLocationSetup_ErrorAddressEmpty_Text()];
		return;
	}
	self.saving = YES;
	[self refreshScreen];
	__weak TGBusinessLocationController *weakSelf = self;
	[self.bridge saveAddress:trimmedAddressText latitude:content.latitude longitude:content.longitude hasPoint:content.hasPoint completion:^(NSError *error) {
		__strong TGBusinessLocationController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.saving = NO;
		[strongSelf.screen finishRequestWithSuccess:error == nil successPolicy:(TGTableRequestPolicyPop | TGTableRequestPolicyToast) failurePolicy:(TGTableRequestPolicyReload | TGTableRequestPolicyToast) errorText:(error == nil ? TGStr_Toast_BusinessLocationSaved() : TGStr_Toast_CouldNotSaveBusinessLocation())];
	}];
}

- (TGTableScreen *)buildScreen {
	TGBusinessLocationContent *content = [self.bridge content];
	BOOL deleteShown = [self.bridge deleteRowShownWithAddressText:content.addressText hasPoint:content.hasPoint];
	__weak TGBusinessLocationController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_Business_Location() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearReload, 8, 1, 44)];
	TGTableBarItem *rightBarItem = [TGTableBarItem barItem];
	rightBarItem.title = TGStr_Common_Save();
	rightBarItem.action = ^{ [weakSelf save]; };
	rightBarItem.enabled = [self canSave];
	rightBarItem.bold = YES;
	screen.rightBarItems = @[ rightBarItem ];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:TGStr_BusinessLocationSetup_Text()];
	[section1 addRow:[[[TGTableRow textRowWithIdentifier:@"section1_row1" title:nil text:content.addressText placeholder:TGStr_BusinessLocationSetup_AddressPlaceholder() numeric:NO secure:NO changed:^(NSString *text) { [weakSelf.bridge setAddressText:text]; }] limitedToLength:96] fillingRow]];
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:nil footer:nil];
	[section2 addRow:[TGTableRow switchRowWithIdentifier:@"section2_row1" title:TGStr_BusinessLocationSetup_SetLocationOnMap() on:content.hasPoint changed:^(BOOL on) { if (on) { [weakSelf openLocationPicker]; } else { [weakSelf.bridge setPointOff]; [weakSelf refreshScreen]; } }]];
	if (content.hasPoint) [section2 addRow:[[TGTableRow componentRowWithIdentifier:@"section2_row2" height:160 data:[TGTableLocationMapData dataWithLatitude:content.latitude longitude:content.longitude]] tappedWith:^{ [weakSelf openLocationPicker]; }]];
	[screen addSection:section2];
	TGTableSection *section3 = [TGTableSection sectionWithIdentifier:@"section3" header:nil footer:nil];
	[section3 addRow:[TGTableRow destructiveRowWithIdentifier:@"section3_row1" title:TGStr_BusinessLocationSetup_DeleteLocation() enabled:YES action:^{ [weakSelf.bridge clearLocation]; [weakSelf refreshScreen]; }]];
	if (deleteShown) [screen addSection:section3];
	return screen;
}

- (void)openLocationPicker {
	TGBusinessLocationContent *content = [self.bridge content];
	__weak TGBusinessLocationController *weakSelf = self;
	TGBusinessLocationPickerViewController *locationPicker = [[TGBusinessLocationPickerViewController alloc] initWithHasPoint:content.hasPoint latitude:content.latitude longitude:content.longitude];
	locationPicker.onPicked = ^(double latitude, double longitude) {
		[weakSelf.bridge pickedLocation:latitude longitude:longitude];
		[weakSelf refreshScreen];
	};
	[self.navigationController pushViewController:locationPicker animated:YES];
}

@end
