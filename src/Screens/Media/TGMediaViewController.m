#import "TGMediaViewController.h"
#import "TGMediaViewControllerInternal.h"
#import "TGMediaScreen.h"

#import "TGProgressIndicatorView.h"
#import "TGTheme.h"
#import "TGViewRecycler.h"
#import "TGLocalization.h"
#import "TGStrings.h"

#pragma mark - shared media

@interface TGMediaViewController () <TGMediaScreenSource>

@end

@implementation TGMediaViewController

- (instancetype)initWithChatId:(int64_t)chatId {
	__block __weak TGMediaViewController *source = nil;
	self = [super initWithBuilder:^{ return TGMediaScreenBuild(source); } style:TGMediaScreenStyle()];
	if (!self)
		return nil;
	source = self;
	_chatId = chatId;
	_items = [[NSMutableArray alloc] init];
	_recycler = [[TGViewRecycler alloc] init];
	_extensionCache = [[NSMutableDictionary alloc] init];
	_pendingDownloadFileIds = [[NSMutableSet alloc] init];
	_canLoadMore = YES;
	return self;
}

- (NSInteger)itemsPerRowForWidth:(CGFloat)width {
	NSInteger perRow = (NSInteger)(width / (kMediaTileSide + kMediaTileSpacing));
	return perRow < 1 ? 1 : perRow;
}

- (void)buildMediaSpinner {
	self.spinner = [[TGProgressIndicatorView alloc]
		initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleGray];
	self.spinner.center = CGPointMake(self.view.bounds.size.width / 2,
		self.view.bounds.size.height / 2 - 40);
	self.spinner.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin | UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleBottomMargin;
	self.spinner.hidesWhenStopped = YES;
	[self.view addSubview:self.spinner];
}

- (void)buildDateIndicator {
	self.dateIndicator = [[UILabel alloc] initWithFrame:
			CGRectMake(self.view.bounds.size.width - 140, 8, 128, 22)];
	self.dateIndicator.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
	self.dateIndicator.backgroundColor = [UIColor colorWithWhite:0.0f alpha:0.6f];
	self.dateIndicator.textColor = [UIColor whiteColor];
	self.dateIndicator.font = [UIFont boldSystemFontOfSize:12];
	self.dateIndicator.textAlignment = NSTextAlignmentCenter;
	self.dateIndicator.layer.cornerRadius = 4.0f;
	self.dateIndicator.clipsToBounds = YES;
	self.dateIndicator.alpha = 0.0f;
	[self.view addSubview:self.dateIndicator];
}

- (void)viewDidLoad {
	self.scope = self.initialScope;
	self.itemsPerRow = [self itemsPerRowForWidth:self.view.bounds.size.width];

	[self buildScopeBar];
	[self buildDownloadsBanner];

	[super viewDidLoad];

	if ([self respondsToSelector:@selector(setEdgesForExtendedLayout:)])
		self.edgesForExtendedLayout = UIRectEdgeNone;

	[self buildMediaSpinner];
	[self buildDateIndicator];
	[self loadNextPage];
	[self installMessageObserver];
	[self refreshDownloadsBanner];
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
	[self refreshDownloadsBanner];
}

- (void)viewDidLayoutSubviews {
	[super viewDidLayoutSubviews];

	CGRect bounds = self.view.bounds;
	[self layoutScopeButtons];
	self.dateIndicator.frame = CGRectMake(bounds.size.width - 140,
		CGRectGetMinY(self.tableView.frame) + 8, 128, 22);

	NSInteger perRow = [self itemsPerRowForWidth:bounds.size.width];
	if (perRow != self.itemsPerRow) {
		self.itemsPerRow = perRow;
		[self refreshScreen];
	}
}

- (BOOL)shouldAutorotateToInterfaceOrientation:(UIInterfaceOrientation)orientation {
	return orientation != UIInterfaceOrientationPortraitUpsideDown;
}

- (void)didReceiveMemoryWarning {
	[super didReceiveMemoryWarning];
	[self.recycler removeAllViews];
}

- (void)dealloc {
	if (_messageObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:_messageObserverToken];
	[_recycler removeAllViews];
}

- (NSString *)screenTitle {
	NSArray *titles = TGMediaScopeTitles();
	return (self.scope >= 0 && self.scope < (NSInteger)titles.count)
		? titles[self.scope]
		: TGStr_PeerInfo_PaneMedia();
}

- (BOOL)searchVisible {
	return !TGMediaScopeIsGrid(self.scope);
}

- (NSString *)emptyTitle {
	return TGMediaEmptyTextForScope(self.scope);
}

- (NSArray *)mediaSections {
	return [self buildMediaSections];
}

- (void)queryChanged:(NSString *)text {
	self.typedQuery = text ?: @"";
	if (self.typedQuery.length == 0 && self.query.length > 0)
		[self runQuery];
}

- (void)runQuery {
	NSString *text = self.typedQuery ?: @"";
	if ([text isEqualToString:self.query ?: @""])
		return;
	self.query = text;
	[self reloadFromStart];
}

@end
