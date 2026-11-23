#import "TGStoryListController.h"
#import "TGStoryListContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGStoryListController ()

@property (nonatomic, strong) id<TGStoryListBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGStoryListController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGStoryListBridge>)bridge {
	__block __weak TGStoryListController *controller = nil;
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
	__weak TGStoryListController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGStoryListController *strongSelf = weakSelf;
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
	TGStoryListContent *content = [self.bridge content];
	BOOL canLoadMore = [self.bridge canLoadMore];
	BOOL isAlbumsList = [self.bridge isAlbumsList];
	NSString *pageTitle = [self.bridge pageTitle];
	__weak TGStoryListController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:pageTitle copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorGrouped, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableBarItem *rightBarItem = [TGTableBarItem barItem];
	rightBarItem.title = TGStr_ChatList_ContextMenuBadgeNew();
	rightBarItem.action = ^{ [weakSelf.bridge createAlbumPressed]; [weakSelf refreshScreen]; };
	rightBarItem.bold = NO;
	rightBarItem.hidden = !(isAlbumsList);
	screen.rightBarItems = @[ rightBarItem ];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:nil];
	section1.hasMore = canLoadMore;
	section1.loadMoreAction = ^{ [weakSelf.bridge loadMore]; };
	for (id<TGStoryListItem> item in content.stories) {
	    if (item.disclosureWithLongPress) [section1 addRow:[[[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"section1_%@", item.identifier] title:item.title subtitle:item.detail action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] styledWithTitleStyle:TGTableTextStyleDefault detailStyle:TGTableTextStyleDefault detailLines:1 disclosed:YES] longPressedWith:^{ [weakSelf.bridge longPressItem:item]; }]];
	    if (item.disclosureOnly) [section1 addRow:[[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"section1_%@", item.identifier] title:item.title subtitle:item.detail action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] styledWithTitleStyle:TGTableTextStyleDefault detailStyle:TGTableTextStyleDefault detailLines:1 disclosed:YES]];
	    if (item.plainWithLongPress) [section1 addRow:[[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"section1_%@", item.identifier] title:item.title subtitle:item.detail action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] longPressedWith:^{ [weakSelf.bridge longPressItem:item]; }]];
	    if (item.plainOnly) [section1 addRow:[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"section1_%@", item.identifier] title:item.title subtitle:item.detail action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	[screen addSection:section1];
	return screen;
}

@end
