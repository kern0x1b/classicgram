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
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_AuthSessions_View_Device() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorGrouped, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearReload, 8, 1, 44)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:TGStr_Device_Hardware() footer:TGStr_Device_HardwareFooter()];
	[section1 addRow:[[TGTableRow subtitleRowWithIdentifier:@"section1_row1" title:TGStr_Device_Model() subtitle:modelName action:nil] styledWithTitleStyle:TGTableTextStyleDefault detailStyle:TGTableTextStyleSystem detailLines:1 disclosed:NO]];
	[section1 addRow:[[TGTableRow subtitleRowWithIdentifier:@"section1_row2" title:TGStr_Device_Identifier() subtitle:machine action:nil] styledWithTitleStyle:TGTableTextStyleDefault detailStyle:TGTableTextStyleSystem detailLines:1 disclosed:NO]];
	[section1 addRow:[[TGTableRow subtitleRowWithIdentifier:@"section1_row3" title:TGStr_Device_ChipAndMemory() subtitle:chipAndMemory action:nil] styledWithTitleStyle:TGTableTextStyleDefault detailStyle:TGTableTextStyleSystem detailLines:1 disclosed:NO]];
	[section1 addRow:[[TGTableRow subtitleRowWithIdentifier:@"section1_row4" title:TGStr_Device_Screen() subtitle:screenText action:nil] styledWithTitleStyle:TGTableTextStyleDefault detailStyle:TGTableTextStyleSystem detailLines:1 disclosed:NO]];
	[section1 addRow:[[TGTableRow subtitleRowWithIdentifier:@"section1_row5" title:TGStr_AuthSessions_View_OS() subtitle:systemVersion action:nil] styledWithTitleStyle:TGTableTextStyleDefault detailStyle:TGTableTextStyleSystem detailLines:1 disclosed:NO]];
	[section1 addRow:[[TGTableRow subtitleRowWithIdentifier:@"section1_row6" title:TGStr_Device_FreeSpace() subtitle:freeSpaceText action:nil] styledWithTitleStyle:TGTableTextStyleDefault detailStyle:TGTableTextStyleSystem detailLines:1 disclosed:NO]];
	[section1 addRow:[[TGTableRow subtitleRowWithIdentifier:@"section1_row7" title:TGStr_Device_Tier() subtitle:tierName action:nil] styledWithTitleStyle:TGTableTextStyleDefault detailStyle:TGTableTextStyleSystem detailLines:1 disclosed:NO]];
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:TGStr_Device_Features() footer:featuresFooter];
	for (id<TGDeviceItem> item in content.capabilities) {
	    [section2 addRow:[[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"section2_%@", item.identifier] title:item.title subtitle:item.detail action:nil] styledWithTitleStyle:TGTableTextStyleDefault detailStyle:TGTableTextStyleSystem detailLines:1 disclosed:NO]];
	}
	[screen addSection:section2];
	return screen;
}

@end
