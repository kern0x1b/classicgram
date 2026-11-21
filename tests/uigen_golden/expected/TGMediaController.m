#import "TGMediaController.h"
#import "TGMediaContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"
#import "TGMediaGridRowData.h"
#import "TGTableHostedViewData.h"

@interface TGMediaController ()

@property (nonatomic, strong) id<TGMediaBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGMediaController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGMediaBridge>)bridge {
	__block __weak TGMediaController *controller = nil;
	self = [super initWithBuilder:^{ return [controller buildScreen]; } style:TGTableStylePlain];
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
	__weak TGMediaController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGMediaController *strongSelf = weakSelf;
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
	TGMediaContent *content = [self.bridge content];
	id bannerView = [self.bridge bannerView];
	BOOL bannerVisible = [self.bridge bannerVisible];
	id emptyImage = [self.bridge emptyImage];
	NSString *emptyTitle = [self.bridge emptyTitle];
	BOOL hasMore = [self.bridge hasMore];
	NSInteger scope = [self.bridge scope];
	NSArray *scopeTitles = [self.bridge scopeTitles];
	NSString *screenTitle = [self.bridge screenTitle];
	BOOL searchVisible = [self.bridge searchVisible];
	__weak TGMediaController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:screenTitle copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorNone, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	screen.emptyTitle = emptyTitle;
	screen.emptyImage = (UIImage *)emptyImage;
	screen.searchPlaceholder = TGStr_Common_Search();
	screen.searchHidden = !(searchVisible);
	screen.searchChanged = ^(NSString *text) { [weakSelf.bridge queryChanged:text]; };
	screen.searchSubmitted = ^{ [weakSelf.bridge runQuery]; [weakSelf refreshScreen]; };
	screen.segmentedTitles = scopeTitles;
	screen.segmentedSelected = scope;
	screen.segmentedAction = ^(NSInteger value) { [weakSelf.bridge selectScope:value]; };
	screen.segmentedInBar = YES;
	screen.segmentedAtBottom = YES;
	screen.segmentedBarBackground = TGSegmentedBarBackgroundScope;
	screen.segmentedBarInset = 6;
	screen.segmentedStyle = TGSegmentedStyleScopePlates;
	screen.segmentedTouchDown = YES;
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:nil];
	section1.headerSlotData = [TGTableHostedViewData dataWithView:bannerView height:45];
	section1.headerSlotHeight = 45;
	if (bannerVisible) [screen addSection:section1];
	TGTableSection *listSection = nil;
	NSString *listTitle = nil;
	for (id<TGMediaItem> item in content.rows) {
	    if (listSection == nil || ![item.sectionTitle isEqualToString:listTitle]) {
	        listTitle = item.sectionTitle;
	        listSection = [TGTableSection sectionWithIdentifier:listTitle header:(listTitle.length > 0 ? listTitle : nil) footer:nil];
	        [screen addSection:listSection];
	    }
	    if (item.isGrid) [listSection addRow:[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"row_%lld", (long long)item.messageId] height:79 data:[TGMediaGridRowData dataWithRow:item.rowData]]];
	    if (item.hasDetails) [listSection addRow:[[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"row_%lld", (long long)item.messageId] title:item.title subtitle:item.detail action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] longPressedWith:^{ [weakSelf.bridge longPressItem:item]; }]];
	    if (item.noDetails) [listSection addRow:[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"row_%lld", (long long)item.messageId] title:item.title subtitle:item.detail action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	if (listSection != nil) {
	    listSection.hasMore = hasMore;
	    listSection.loadMoreAction = ^{ [weakSelf.bridge loadMore]; };
	}
	return screen;
}

@end
