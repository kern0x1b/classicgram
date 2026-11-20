#import "TGPublicPostSearchController.h"
#import "TGPublicPostSearchContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGPublicPostSearchController ()

@property (nonatomic, strong) id<TGPublicPostSearchBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGPublicPostSearchController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGPublicPostSearchBridge>)bridge {
	__block __weak TGPublicPostSearchController *controller = nil;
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
	__weak TGPublicPostSearchController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGPublicPostSearchController *strongSelf = weakSelf;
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
	TGPublicPostSearchContent *content = [self.bridge content];
	BOOL canLoadMore = [self.bridge canLoadMore];
	BOOL isLoading = [self.bridge isLoading];
	NSString *paidSearchTitle = [self.bridge paidSearchTitle];
	BOOL showsPaidSearch = [self.bridge showsPaidSearch];
	NSString *statusText = [self.bridge statusText];
	__weak TGPublicPostSearchController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_DialogList_SearchSectionPublicPosts() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	screen.bottomButtonTitle = paidSearchTitle;
	screen.bottomButtonAction = ^{ [weakSelf.bridge paidSearchPressed]; [weakSelf refreshScreen]; };
	screen.bottomButtonHidden = !showsPaidSearch;
	screen.searchPlaceholder = TGStr_HashtagSearch_SearchPlaceholder();
	screen.searchStatus = statusText;
	screen.searchChanged = ^(NSString *text) { [weakSelf.bridge queryChanged:text]; };
	screen.searchSubmitted = ^{ [weakSelf.bridge runSearch]; [weakSelf refreshScreen]; };
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:nil];
	section1.loading = isLoading;
	section1.loadFailed = self.loadFailed;
	section1.loadingFooter = TGStr_Channel_NotificationLoading();
	section1.hasMore = canLoadMore;
	section1.loadMoreAction = ^{ [weakSelf.bridge loadMorePosts]; };
	for (id<TGPublicPostSearchItem> item in content.posts) {
	    [section1 addRow:[[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"section1_%@", item.identifier] title:item.title subtitle:item.detail action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] styledWithTitleStyle:TGTableTextStyleDefault detailStyle:TGTableTextStyleDefault detailLines:2 disclosed:NO]];
	}
	[screen addSection:section1];
	return screen;
}

@end
