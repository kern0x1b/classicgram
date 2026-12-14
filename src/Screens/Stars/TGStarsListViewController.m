#import "TGStarsListViewController.h"
#import "TGStarsListListBridge.h"
#import "TGLoadFailureView.h"
#import "TGStrings.h"
#import "TGTheme.h"

@interface TGStarsListViewController () <TGStarsListListHandler>

@property (nonatomic, strong) TGStarsListListBridge *list;

- (void)refreshIfLoaded;

@end

@implementation TGStarsListViewController

- (id)initWithTitle:(NSString *)title {
	TGStarsListListBridge *list = [[TGStarsListListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		self.list = list;
		list.handler = self;
		self.title = title;
		_rows = [NSMutableArray array];
		_emptyText = TGStr_Stars_NothingHere();
	}
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	if (self.navigationController.navigationBar)
		[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
}

- (void)refreshIfLoaded {
	if (!self.isViewLoaded)
		return;
	self.list.models = [self.rows copy];
	[self refreshScreen];
}

- (void)setRows:(NSMutableArray *)rows {
	_rows = rows;
	[self refreshIfLoaded];
}

- (void)setComment:(NSString *)comment {
	_comment = comment;
	[self refreshIfLoaded];
}

- (void)setEmptyText:(NSString *)emptyText {
	_emptyText = emptyText;
	[self refreshIfLoaded];
}

- (void)setLoading:(BOOL)loading {
	_loading = loading;
	[self refreshIfLoaded];
}

- (void)setMoreAvailable:(BOOL)moreAvailable {
	_moreAvailable = moreAvailable;
	[self refreshIfLoaded];
}

- (void)setTabTitles:(NSArray *)tabTitles {
	_tabTitles = tabTitles;
	[self refreshIfLoaded];
}

- (void)setSelectedTabIndex:(NSInteger)selectedTabIndex {
	_selectedTabIndex = selectedTabIndex;
	[self refreshIfLoaded];
}

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion {
	completion([self.rows copy], nil);
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
	self.tappedRowRect = [tableView rectForRowAtIndexPath:indexPath];
	[super tableView:tableView didSelectRowAtIndexPath:indexPath];
}

- (void)selectModel:(NSDictionary *)model {
	dispatch_block_t block = [model objectForKey:@"block"];
	if (block)
		block();
}

- (NSString *)screenTitle {
	return self.title;
}

- (NSInteger)selectedTab {
	return self.selectedTabIndex;
}

- (NSString *)commentText {
	return self.comment;
}

- (BOOL)isLoading {
	return self.loading;
}

- (BOOL)hasMoreRows {
	return self.moreAvailable;
}

- (void)selectTab:(NSInteger)value {
	if (value == self.selectedTabIndex)
		return;
	self.selectedTabIndex = value;
	if (self.onTabSelected)
		self.onTabSelected(value);
}

- (void)loadMoreRows {
	if (self.loading || !self.loadMoreBlock)
		return;
	self.loading = YES;
	self.loadMoreBlock();
}

- (void)appendRow:(NSDictionary *)row {
	if (row)
		[self.rows addObject:row];
}

- (void)finishLoadingWithMore:(BOOL)more {
	self.loading = NO;
	self.moreAvailable = more;
	[TGLoadFailureView hideInView:self.view];
	[self refreshIfLoaded];
	TGStarsListViewController *mirror = self.mirrorTarget;
	if (mirror && mirror != self) {
		mirror.loading = NO;
		mirror.moreAvailable = more;
		mirror.loadMoreBlock = self.loadMoreBlock;
		[mirror refreshIfLoaded];
	}
}

- (void)finishLoadingWithFailure:(NSString *)text {
	self.loading = NO;
	self.moreAvailable = NO;
	if (self.rows.count == 0) {
		[TGLoadFailureView showInView:self.view text:text];
		[self refreshIfLoaded];
		return;
	}
	__weak TGStarsListViewController *weakSelf = self;
	NSMutableDictionary *row = [NSMutableDictionary dictionary];
	row[@"title"] = TGStr_Common_Retry();
	row[@"subtitle"] = text;
	row[@"retry"] = @YES;
	row[@"block"] = [^{
		[weakSelf retryLoadMore];
	} copy];
	[self.rows addObject:row];
	[self refreshIfLoaded];
}

- (void)retryLoadMore {
	NSDictionary *last = self.rows.lastObject;
	if ([last[@"retry"] boolValue])
		[self.rows removeLastObject];
	[self loadMoreRows];
}

@end
