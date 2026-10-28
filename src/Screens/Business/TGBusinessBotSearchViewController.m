#import "TGBusinessBotSearchViewController.h"
#import "TGBotSearchDataSource.h"
#import "TGBotSearchScreen.h"
#import "TGContactsService.h"
#import "TGUserDisplayNameStore.h"

@interface TGBusinessBotSearchViewController ()
@property (nonatomic, strong) TGBotSearchDataSource *source;
@property (nonatomic, copy) NSString *currentQuery;
@end

@implementation TGBusinessBotSearchViewController

- (instancetype)init {
	TGBotSearchDataSource *source = [[TGBotSearchDataSource alloc] init];
	self = [super initWithBuilder:^{ return TGBotSearchScreenBuild(source); } style:TGBotSearchScreenStyle()];
	if (self) {
		self.source = source;
		__weak typeof(self) weakSelf = self;
		source.onQueryChanged = ^(NSString *text) {
			[weakSelf queryChanged:text];
		};
		source.onPick = ^(int64_t userId, NSString *name) {
			[weakSelf pickUserId:userId name:name];
		};
	}
	return self;
}

- (void)viewDidAppear:(BOOL)animated {
	[super viewDidAppear:animated];
	UIView *header = self.tableView.tableHeaderView;
	if ([header isKindOfClass:[UISearchBar class]])
		[(UISearchBar *)header becomeFirstResponder];
}

- (void)viewWillDisappear:(BOOL)animated {
	[super viewWillDisappear:animated];
	[NSObject cancelPreviousPerformRequestsWithTarget:self
											 selector:@selector(runBotSearch)
											   object:nil];
}

- (void)queryChanged:(NSString *)text {
	[NSObject cancelPreviousPerformRequestsWithTarget:self
											 selector:@selector(runBotSearch)
											   object:nil];
	self.currentQuery = [(text ?: @"") stringByTrimmingCharactersInSet:
		[NSCharacterSet whitespaceAndNewlineCharacterSet]];
	if (self.currentQuery.length == 0) {
		self.source.state = TGBotSearchStateIdle;
		[self refreshScreen];
		return;
	}
	[self performSelector:@selector(runBotSearch) withObject:nil afterDelay:0.4];
}

- (void)runBotSearch {
	NSString *query = self.currentQuery;
	if (query.length == 0)
		return;
	self.source.state = TGBotSearchStateSearching;
	[self refreshScreen];

	__weak typeof(self) weakSelf = self;
	[TGContactsService userIdForUsername:query completion:^(int64_t userId, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (![strongSelf.currentQuery isEqualToString:query])
			return;
		if (error != nil || !userId) {
			strongSelf.source.state = error != nil ? TGBotSearchStateLookupFailed : TGBotSearchStateNotFound;
			[strongSelf refreshScreen];
			return;
		}
		[TGContactsService businessBotEligibilityForUserId:userId
												completion:^(BOOL isBot, BOOL canConnectToBusiness, TDError *error) {
			__strong typeof(weakSelf) innerSelf = weakSelf;
			if (!innerSelf)
				return;
			if (![innerSelf.currentQuery isEqualToString:query])
				return;
			if (!isBot) {
				innerSelf.source.state = TGBotSearchStateNotBot;
				[innerSelf refreshScreen];
				return;
			}
			if (!canConnectToBusiness) {
				innerSelf.source.state = TGBotSearchStateNotEligible;
				[innerSelf refreshScreen];
				return;
			}
			innerSelf.source.state = TGBotSearchStateFound;
			innerSelf.source.resultUsername = query;
			innerSelf.source.resultUserId = userId;
			innerSelf.source.resultName = [TGUserDisplayNameStore nameForUserId:userId];
			[innerSelf refreshScreen];
		}];
	}];
}

- (void)pickUserId:(int64_t)userId name:(NSString *)name {
	void (^pick)(int64_t, NSString *) = self.onPick;
	[self.navigationController popViewControllerAnimated:YES];
	if (pick)
		pick(userId, name);
}

@end
