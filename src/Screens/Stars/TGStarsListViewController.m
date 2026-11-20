#import "TGStarsListViewController.h"
#import "TGStarsListBridge.h"
#import "TGStarsListContent.h"
#import "TGStarsListFields.h"
#import "TGStrings.h"
#import "TGTheme.h"

@interface TGStarsListItemRow : NSObject <TGStarsListItem>

@property (nonatomic, copy) NSString *badge;
@property (nonatomic, assign) BOOL destructive;
@property (nonatomic, assign) BOOL isBadge;
@property (nonatomic, assign) BOOL isDisclosure;
@property (nonatomic, assign) BOOL isSubtitle;
@property (nonatomic, assign) BOOL isValueAction;
@property (nonatomic, assign) BOOL isValuePlain;
@property (nonatomic, assign) long long position;
@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *value;
@property (nonatomic, strong) NSDictionary *model;

@end

@implementation TGStarsListItemRow

@end

@interface TGStarsListViewController () <TGStarsListBridge>

- (void)refreshIfLoaded;

@end

@implementation TGStarsListViewController

- (id)initWithTitle:(NSString *)title {
	self = [super init];
	if (self) {
		self.bridge = self;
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
	if (self.isViewLoaded)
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

- (TGStarsListContent *)content {
	NSMutableArray *items = [NSMutableArray arrayWithCapacity:self.rows.count];
	[self.rows enumerateObjectsUsingBlock:^(NSDictionary *row, NSUInteger index, BOOL *stop) {
		TGStarsListItemRow *item = [[TGStarsListItemRow alloc] init];
		item.model = row;
		item.position = (long long)index;
		item.title = TGStarsListTitle(row);
		item.subtitle = TGStarsListSubtitle(row);
		item.value = TGStarsListValue(row);
		item.badge = TGStarsListBadge(row);
		item.destructive = TGStarsListDestructive(row);
		item.isBadge = TGStarsListIsBadge(row);
		item.isSubtitle = TGStarsListIsSubtitle(row);
		item.isValueAction = TGStarsListIsValueAction(row);
		item.isDisclosure = TGStarsListIsDisclosure(row);
		item.isValuePlain = TGStarsListIsValuePlain(row);
		[items addObject:item];
	}];
	TGStarsListContent *content = [[TGStarsListContent alloc] init];
	content.rows = items;
	content.screenTitle = self.title;
	content.tabTitles = self.tabTitles;
	content.selectedTab = self.selectedTabIndex;
	content.commentText = self.comment;
	content.emptyText = self.emptyText;
	content.isLoading = self.loading;
	content.hasMoreRows = self.moreAvailable;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	if (completion)
		completion(nil);
}

- (void)selectItem:(id<TGStarsListItem>)item {
	TGStarsListItemRow *row = (TGStarsListItemRow *)item;
	dispatch_block_t block = [row.model objectForKey:@"block"];
	if (block)
		block();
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
	[self refreshIfLoaded];
	TGStarsListViewController *mirror = self.mirrorTarget;
	if (mirror && mirror != self) {
		mirror.loading = NO;
		mirror.moreAvailable = more;
		mirror.loadMoreBlock = self.loadMoreBlock;
		[mirror refreshIfLoaded];
	}
}

@end
