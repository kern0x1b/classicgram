#import "TGDeviceController.h"
#import "TGDeviceContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGDeviceController ()

@property (nonatomic, strong) id<TGDeviceBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGDeviceController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGDeviceBridge>)bridge {
	__block __weak TGDeviceController *controller = nil;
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
	__weak TGDeviceController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGDeviceController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			strongSelf.loadFailed = YES;
			[strongSelf refreshScreen];
			return;
		}
		strongSelf.loaded = YES;
		[strongSelf refreshScreen];
	}];
}

- (TGTableScreen *)buildScreen {
	TGDeviceContent *content = [self.bridge content];
	NSString *chipAndMemory = [self.bridge chipAndMemory];
	NSString *featuresFooter = [self.bridge featuresFooter];
	NSString *freeSpaceText = [self.bridge freeSpaceText];
	NSString *machine = [self.bridge machine];
	NSString *modelName = [self.bridge modelName];
	NSString *screenText = [self.bridge screenText];
	NSString *systemVersion = [self.bridge systemVersion];
	NSString *tierName = [self.bridge tierName];
	__weak TGDeviceController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_AuthSessions_View_Device() copiedText:TGStr_Device_Copied() fidelity:TGTableFidelityMake(TGTableSeparatorGrouped, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearReload, 8, 1, 44)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"hardware" header:TGStr_Device_Hardware() footer:TGStr_Device_HardwareFooter()];
	[section1 addRow:[TGTableRow valueRowWithIdentifier:@"model" title:TGStr_Device_Model() detail:modelName copyable:YES]];
	[section1 addRow:[TGTableRow valueRowWithIdentifier:@"identifier" title:TGStr_Device_Identifier() detail:machine copyable:YES]];
	[section1 addRow:[TGTableRow valueRowWithIdentifier:@"chip" title:TGStr_Device_ChipAndMemory() detail:chipAndMemory copyable:YES]];
	[section1 addRow:[TGTableRow valueRowWithIdentifier:@"screen" title:TGStr_Device_Screen() detail:screenText copyable:YES]];
	[section1 addRow:[TGTableRow valueRowWithIdentifier:@"system" title:TGStr_AuthSessions_View_OS() detail:systemVersion copyable:YES]];
	[section1 addRow:[TGTableRow valueRowWithIdentifier:@"free" title:TGStr_Device_FreeSpace() detail:freeSpaceText copyable:YES]];
	[section1 addRow:[TGTableRow valueRowWithIdentifier:@"tier" title:TGStr_Device_Tier() detail:tierName copyable:YES]];
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"features" header:TGStr_Device_Features() footer:featuresFooter];
	for (id<TGDeviceItem> item in content.capabilities) {
	    [section2 addRow:[TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"features_%@", item.identifier] title:item.title detail:item.detail copyable:NO]];
	}
	[screen addSection:section2];
	return screen;
}

@end
