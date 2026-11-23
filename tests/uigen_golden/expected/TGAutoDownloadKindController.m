#import "TGAutoDownloadKindController.h"
#import "TGAutoDownloadKindContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGAutoDownloadKindController ()

@property (nonatomic, strong) id<TGAutoDownloadKindBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGAutoDownloadKindController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGAutoDownloadKindBridge>)bridge {
	__block __weak TGAutoDownloadKindController *controller = nil;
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
	__weak TGAutoDownloadKindController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGAutoDownloadKindController *strongSelf = weakSelf;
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
	TGAutoDownloadKindContent *content = [self.bridge content];
	BOOL autoDownloadEnabled = [self.bridge autoDownloadEnabled];
	NSString *screenTitle = [self.bridge screenTitle];
	__weak TGAutoDownloadKindController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:screenTitle copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:TGStr_AutoDownloadSettings_OffFooter()];
	[section1 addRow:[TGTableRow switchRowWithIdentifier:@"section1_row1" title:TGStr_ChatSettings_AutoDownloadEnabled() on:autoDownloadEnabled changed:^(BOOL on) { [weakSelf.bridge setAutoDownloadEnabled:on]; }]];
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:TGStr_AutoDownloadSettings_MediaTypes() footer:TGStr_AutoDownloadSettings_MediaTypesFooter()];
	for (id<TGAutoDownloadKindItem> item in content.mediaRows) {
	    [section2 addRow:[[[TGTableRow disclosureRowWithIdentifier:[NSString stringWithFormat:@"section2_%lld", (long long)item.rowId] title:item.title detail:item.detail action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] styledWithTitleStyle:TGTableTextStyleBold17 detailStyle:TGTableTextStyleSystem detailLines:1 disclosed:NO] enabledWhen:autoDownloadEnabled]];
	}
	[screen addSection:section2];
	TGTableSection *section3 = [TGTableSection sectionWithIdentifier:@"section3" header:TGStr_AutoDownloadSettings_WhileLoading() footer:TGStr_AutoDownloadSettings_WhileLoadingFooter()];
	for (id<TGAutoDownloadKindItem> item in content.loadingRows) {
	    [section3 addRow:[[[TGTableRow switchRowWithIdentifier:[NSString stringWithFormat:@"section3_%lld", (long long)item.rowId] title:item.title on:item.value changed:^(BOOL on) { [weakSelf.bridge toggleItem:item on:on]; }] styledWithTitleStyle:TGTableTextStyleBold17 detailStyle:TGTableTextStyleDefault detailLines:1 disclosed:NO] enabledWhen:autoDownloadEnabled]];
	}
	[screen addSection:section3];
	TGTableSection *section4 = [TGTableSection sectionWithIdentifier:@"section4" header:nil footer:TGStr_AutoDownloadSettings_PresetFooter()];
	[section4 addRow:[TGTableRow disclosureRowWithIdentifier:@"section4_row1" title:TGStr_Settings_UseAPreset() detail:nil action:^{ [weakSelf.bridge choosePreset]; [weakSelf refreshScreen]; }]];
	[screen addSection:section4];
	return screen;
}

@end
