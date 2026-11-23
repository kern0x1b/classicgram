#import "TGPremiumListController.h"
#import "TGPremiumListContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGPremiumListController ()

@property (nonatomic, strong) id<TGPremiumListBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGPremiumListController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGPremiumListBridge>)bridge {
	__block __weak TGPremiumListController *controller = nil;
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
	__weak TGPremiumListController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGPremiumListController *strongSelf = weakSelf;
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
	TGPremiumListContent *content = [self.bridge content];
	BOOL isLoadingWithoutRows = [self.bridge isLoadingWithoutRows];
	NSString *screenTitle = [self.bridge screenTitle];
	NSString *statusText = [self.bridge statusText];
	__weak TGPremiumListController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:screenTitle copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:nil];
	section1.loading = isLoadingWithoutRows;
	section1.loadFailed = self.loadFailed;
	section1.loadingFooter = TGStr_Channel_NotificationLoading();
	section1.emptyFooter = statusText;
	for (id<TGPremiumListItem> item in content.rows) {
	    if (item.isLoadMore) [section1 addRow:[TGTableRow actionRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.position] title:item.title enabled:YES action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	    if (item.isLevel) [section1 addRow:[[[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.position] title:item.title subtitle:item.detail action:nil] styledWithTitleStyle:TGTableTextStyleBold14 detailStyle:TGTableTextStyleDefault detailLines:1 disclosed:NO] withTitleTone:TGTableRowToneMuted]];
	    if (item.isTappable) [section1 addRow:[[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.position] title:item.title subtitle:item.detail action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] styledWithTitleStyle:TGTableTextStyleRegular16 detailStyle:TGTableTextStyleDefault detailLines:2 disclosed:YES]];
	    if (item.isPlain) [section1 addRow:[[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.position] title:item.title subtitle:item.detail action:nil] styledWithTitleStyle:TGTableTextStyleRegular16 detailStyle:TGTableTextStyleDefault detailLines:2 disclosed:NO]];
	}
	[screen addSection:section1];
	return screen;
}

@end
