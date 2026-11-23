#import "TGAutoDownloadController.h"
#import "TGAutoDownloadContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGAutoDownloadController ()

@property (nonatomic, strong) id<TGAutoDownloadBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGAutoDownloadController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGAutoDownloadBridge>)bridge {
	__block __weak TGAutoDownloadController *controller = nil;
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
	__weak TGAutoDownloadController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGAutoDownloadController *strongSelf = weakSelf;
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
	TGAutoDownloadContent *content = [self.bridge content];
	BOOL useLessDataForCalls = [self.bridge useLessDataForCalls];
	__weak TGAutoDownloadController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_ChatSettings_AutoDownloadEnabled() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:TGStr_AutoDownloadSettings_DownloadAutomaticallyOn() footer:TGStr_AutoDownloadSettings_NetworkStateFooter()];
	for (id<TGAutoDownloadItem> item in content.networks) {
	    [section1 addRow:[[TGTableRow disclosureRowWithIdentifier:[NSString stringWithFormat:@"section1_%@", item.network] title:item.title detail:item.detail action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] styledWithTitleStyle:TGTableTextStyleBold17 detailStyle:TGTableTextStyleSystem detailLines:1 disclosed:NO]];
	}
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:TGStr_Calls_TabTitle() footer:TGStr_AutoDownloadSettings_CallsNetworkFooter()];
	[section2 addRow:[TGTableRow switchRowWithIdentifier:@"section2_row1" title:TGStr_ChatSettings_UseLessDataForCalls() on:useLessDataForCalls changed:^(BOOL on) { [weakSelf.bridge setUseLessDataForCalls:on]; }]];
	[screen addSection:section2];
	return screen;
}

@end
