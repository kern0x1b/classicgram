#import "TGProxyController.h"
#import "TGProxyContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGProxyController ()

@property (nonatomic, strong) id<TGProxyBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGProxyController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGProxyBridge>)bridge {
	__block __weak TGProxyController *controller = nil;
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
	__weak TGProxyController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGProxyController *strongSelf = weakSelf;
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
	TGProxyContent *content = [self.bridge content];
	BOOL hasPasteboardLink = [self.bridge hasPasteboardLink];
	NSString *proxiesFooter = [self.bridge proxiesFooter];
	NSString *statusDetail = [self.bridge statusDetail];
	NSString *statusText = [self.bridge statusText];
	__weak TGProxyController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_SocksProxySetup_Title() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:TGStr_SocksProxySetup_Connection() footer:nil];
	[section1 addRow:[TGTableRow subtitleRowWithIdentifier:@"section1_row1" title:statusText subtitle:statusDetail action:nil]];
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:TGStr_SocksProxySetup_SavedProxies() footer:proxiesFooter];
	for (id<TGProxyItem> item in content.proxyRows) {
	    if (item.isDirect) [section2 addRow:[[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"section2_%@", item.identifier] title:item.title subtitle:item.subtitle action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] checkedWhen:item.checked]];
	    if (item.isProxy) [section2 addRow:[[[[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"section2_%@", item.identifier] title:item.title subtitle:item.subtitle action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] checkedWhen:item.checked] removableWhen:item.removable title:TGStr_Common_Delete() action:^{ [weakSelf.bridge removeItem:item]; }] longPressedWith:^{ [weakSelf.bridge longPressItem:item]; }]];
	}
	[screen addSection:section2];
	TGTableSection *section3 = [TGTableSection sectionWithIdentifier:@"section3" header:nil footer:nil];
	[section3 addRow:[TGTableRow actionRowWithIdentifier:@"section3_row1" title:TGStr_SocksProxySetup_AddProxy() enabled:YES action:^{ [weakSelf.bridge addTapped]; [weakSelf refreshScreen]; }]];
	[section3 addRow:[TGTableRow actionRowWithIdentifier:@"section3_row2" title:TGStr_SocksProxySetup_ScanProxyQRCode() enabled:YES action:^{ [weakSelf.bridge scanTapped]; [weakSelf refreshScreen]; }]];
	if (hasPasteboardLink) [section3 addRow:[TGTableRow actionRowWithIdentifier:@"section3_row3" title:TGStr_SocksProxySetup_AddProxyFromLink() enabled:YES action:^{ [weakSelf.bridge pasteTapped]; [weakSelf refreshScreen]; }]];
	[screen addSection:section3];
	return screen;
}

@end
