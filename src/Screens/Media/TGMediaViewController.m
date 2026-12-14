#import "TGMediaViewController.h"
#import "TGMediaViewControllerInternal.h"
#import "TGMediaListBridge.h"
#import "TGMediaRowModel.h"

#import "TGProgressIndicatorView.h"
#import "TGTheme.h"
#import "TGViewRecycler.h"
#import "TGLocalization.h"
#import "TGStrings.h"

@interface TGMediaViewController () <TGMediaListHandler>

@property (nonatomic, strong) TGMediaListBridge *list;
@property (nonatomic, copy) void (^pendingLoadCompletion)(NSArray *models, NSError *error);

@end

@implementation TGMediaViewController

- (instancetype)initWithChatId:(int64_t)chatId {
	TGMediaListBridge *list = [[TGMediaListBridge alloc] init];
	self = [super initWithBridge:list];
	if (!self)
		return nil;
	_list = list;
	list.handler = self;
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

	[self buildDownloadsBanner];
	[super viewDidLoad];

	if ([self respondsToSelector:@selector(setEdgesForExtendedLayout:)])
		self.edgesForExtendedLayout = UIRectEdgeNone;

	[self buildMediaSpinner];
	[self buildDateIndicator];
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

#pragma mark - list bridge

- (void)refreshScreen {
	self.list.models = [self buildRowModels];
	[super refreshScreen];
}

- (NSArray *)buildRowModels {
	NSMutableArray *models = [NSMutableArray array];
	if (TGMediaScopeIsGrid(self.scope)) {
		NSInteger perRow = self.itemsPerRow < 1 ? 1 : self.itemsPerRow;
		NSInteger count = (NSInteger)self.items.count;
		for (NSInteger base = 0; base < count; base += perRow) {
			NSInteger end = MIN(base + perRow, count);
			TGMediaGridRowData *data = [[TGMediaGridRowData alloc] init];
			data.items = [self.items subarrayWithRange:NSMakeRange(base, end - base)];
			data.baseIndex = base;
			data.recycler = self.recycler;
			data.gridDelegate = self;
			data.instantThumbnailProvider = ^UIImage *(NSDictionary *item) {
				return TGMediaMinithumbImage(item);
			};
			int64_t messageId = ((TDMessage *)self.items[base][@"message"]).identifier;
			TGMediaRowModel *model = [[TGMediaRowModel alloc] init];
			model.messageId = messageId;
			model.sectionTitle = @"";
			model.isGrid = YES;
			model.rowData = data;
			[models addObject:model];
		}
		return models;
	}

	for (NSDictionary *item in self.items) {
		NSString *detail = item[@"detail"];
		NSString *mime = item[@"mime"];
		if (self.scope == TGMediaScopeFiles && [mime isKindOfClass:NSString.class] && mime.length) {
			NSString *known = self.extensionCache[mime];
			if (known.length)
				detail = [NSString stringWithFormat:@"%@ · %@", [known uppercaseString], detail];
			else if (!known)
				[self loadExtensionForMime:mime];
		}
		int64_t messageId = ((TDMessage *)item[@"message"]).identifier;
		TGMediaRowModel *model = [[TGMediaRowModel alloc] init];
		model.messageId = messageId;
		model.sectionTitle = @"";
		model.title = item[@"title"];
		model.detail = detail;
		model.isList = YES;
		if (self.scope == TGMediaScopeLinks) {
			model.noDetails = YES;
		} else {
			model.hasDetails = YES;
		}
		[models addObject:model];
	}
	return models;
}

- (TGMediaContent *)content {
	return [[TGMediaContent alloc] init];
}

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion {
	self.pendingLoadCompletion = completion;
	if (!self.chatId) {
		[self finishPendingLoad];
		return;
	}
	[self loadNextPage];
}

- (void)finishPendingLoad {
	if (!self.pendingLoadCompletion)
		return;
	void (^completion)(NSArray *, NSError *) = self.pendingLoadCompletion;
	self.pendingLoadCompletion = nil;
	completion(self.list.models ?: @[], nil);
}

#pragma mark - derived content

- (NSString *)screenTitle {
	NSArray *titles = TGMediaScopeTitles();
	return (self.scope >= 0 && self.scope < (NSInteger)titles.count)
		? titles[self.scope]
		: TGStr_PeerInfo_PaneMedia();
}

- (NSArray *)scopeTitles {
	return TGMediaScopeTitles();
}

- (BOOL)searchVisible {
	return !TGMediaScopeIsGrid(self.scope);
}

- (NSString *)emptyTitle {
	return self.loadFailureText ?: TGMediaEmptyTextForScope(self.scope);
}

- (id)emptyImage {
	return TGMediaScopeIsGrid(self.scope) ? [UIImage imageNamed:@"PhotosBlankPlaceholder.png"] : nil;
}

- (BOOL)hasMore {
	return self.canLoadMore && self.loadMoreFailureText == nil;
}

- (BOOL)loadFailed {
	return self.loadMoreFailureText != nil;
}

- (NSString *)loadFailedText {
	return self.loadMoreFailureText;
}

- (id)bannerView {
	return self.banner;
}

#pragma mark - bridge actions

- (void)loadMore {
	[self loadNextPage];
}

- (void)retryLoadMore {
	self.loadMoreFailureText = nil;
	[self refreshScreen];
	[self loadNextPage];
}

- (void)queryChanged:(NSString *)text {
	self.typedQuery = text;
	if (self.typedQuery.length == 0 && self.query.length > 0)
		[self runQuery];
}

- (void)runQuery {
	NSString *text = self.typedQuery;
	if ([text isEqualToString:self.query])
		return;
	self.query = text;
	[self reloadFromStart];
}

- (void)selectScope:(NSInteger)value {
	if (value == self.scope)
		return;
	self.scope = value;
	self.query = @"";
	self.typedQuery = @"";
	[self setSearchText:@""];
	[self.view endEditing:YES];
	self.dateIndicator.alpha = 0.0f;
	[self reloadFromStart];
	[self.tableView setContentOffset:CGPointZero animated:NO];
}

- (void)selectModel:(TGMediaRowModel *)model {
	if (!model.isList)
		return;
	[self openItemWithMessageId:model.messageId];
}

- (void)longPressModel:(TGMediaRowModel *)model {
	if (!model.isList)
		return;
	[self showDetailsForItemWithMessageId:model.messageId];
}

@end
