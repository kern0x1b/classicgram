#import "TGStoryViewersController.h"
#import "TGStoryViewersContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGStoryViewersController ()

@property (nonatomic, strong) id<TGStoryViewersBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGStoryViewersController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGStoryViewersBridge>)bridge {
	__block __weak TGStoryViewersController *controller = nil;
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
	__weak TGStoryViewersController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGStoryViewersController *strongSelf = weakSelf;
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
	TGStoryViewersContent *content = [self.bridge content];
	BOOL canLoadMore = [self.bridge canLoadMore];
	NSString *footerText = [self.bridge footerText];
	BOOL showsRetry = [self.bridge showsRetry];
	__weak TGStoryViewersController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_Story_ViewList_TitleViewers() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableBarItem *rightBarItem = [TGTableBarItem barItem];
	rightBarItem.title = TGStr_Contacts_Sort();
	rightBarItem.action = ^{ [weakSelf.bridge sortPressed]; [weakSelf refreshScreen]; };
	rightBarItem.bold = NO;
	screen.rightBarItems = @[ rightBarItem ];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:footerText];
	section1.hasMore = canLoadMore;
	section1.loadMoreAction = ^{ [weakSelf.bridge loadMore]; };
	for (id<TGStoryViewersItem> item in content.viewers) {
	    [section1 addRow:[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.viewerId] title:item.title subtitle:item.subtitle action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:nil footer:nil];
	[section2 addRow:[TGTableRow actionRowWithIdentifier:@"section2_row1" title:TGStr_Common_Retry() enabled:YES action:^{ [weakSelf.bridge retryLoad]; [weakSelf refreshScreen]; }]];
	if (showsRetry) [screen addSection:section2];
	return screen;
}

@end
