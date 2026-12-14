#import "TGBusinessBotSearchViewController.h"
#import "TGBotSearchContent.h"
#import "TGStrings.h"
#import "TGContactsService.h"
#import "TGUserDisplayNameStore.h"

typedef NS_ENUM(NSInteger, TGBotSearchState) {
	TGBotSearchStateIdle = 0,
	TGBotSearchStateSearching,
	TGBotSearchStateNotFound,
	TGBotSearchStateLookupFailed,
	TGBotSearchStateNotBot,
	TGBotSearchStateNotEligible,
	TGBotSearchStateFound,
};

@interface TGBusinessBotSearchResultRow : NSObject <TGBotSearchItem>

@property (nonatomic, copy) NSString *rowId;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *subtitle;

@end

@implementation TGBusinessBotSearchResultRow

@end

@interface TGBusinessBotSearchViewController () <TGBotSearchBridge>

@property (nonatomic, assign) TGBotSearchState searchState;
@property (nonatomic, copy) NSString *resultUsername;
@property (nonatomic, copy) NSString *resultName;
@property (nonatomic, assign) int64_t resultUserId;
@property (nonatomic, copy) NSString *currentQuery;

@end

@implementation TGBusinessBotSearchViewController

- (instancetype)init {
	self = [super init];
	if (!self)
		return nil;
	self.bridge = self;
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

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	completion(nil);
}

- (TGBotSearchContent *)content {
	TGBotSearchContent *content = [[TGBotSearchContent alloc] init];
	content.footerText = [self footerForState];
	content.isSearching = self.searchState == TGBotSearchStateSearching;
	content.resultRows = [self resultRowsForState];
	return content;
}

- (NSString *)footerForState {
	switch (self.searchState) {
		case TGBotSearchStateNotFound:
			return TGStr_ChatbotSetup_BotNotFoundStatus();
		case TGBotSearchStateLookupFailed:
			return TGStr_ChatbotSetup_BotLookupFailed();
		case TGBotSearchStateNotBot:
			return TGStr_ChatbotSetup_UsernameIsNotBot();
		case TGBotSearchStateNotEligible:
			return TGStr_ChatbotSetup_BotCannotConnect();
		case TGBotSearchStateIdle:
		case TGBotSearchStateSearching:
		case TGBotSearchStateFound:
			return nil;
	}
	return nil;
}

- (NSArray *)resultRowsForState {
	if (self.searchState != TGBotSearchStateFound)
		return @[];
	NSString *name = self.resultName;
	NSString *username = self.resultUsername;
	TGBusinessBotSearchResultRow *row = [[TGBusinessBotSearchResultRow alloc] init];
	row.rowId = @"botSearch.result";
	row.title = name.length ? name : username;
	row.subtitle = [NSString stringWithFormat:@"@%@", username];
	return @[ row ];
}

- (void)setQuery:(NSString *)value {
	[self queryChanged:value];
}

- (void)selectItem:(id<TGBotSearchItem>)item {
	[self pickUserId:self.resultUserId name:self.resultName];
}

- (void)queryChanged:(NSString *)text {
	[NSObject cancelPreviousPerformRequestsWithTarget:self
											 selector:@selector(runBotSearch)
											   object:nil];
	self.currentQuery = [(text) stringByTrimmingCharactersInSet:
		[NSCharacterSet whitespaceAndNewlineCharacterSet]];
	if (self.currentQuery.length == 0) {
		self.searchState = TGBotSearchStateIdle;
		[self refreshScreen];
		return;
	}
	[self performSelector:@selector(runBotSearch) withObject:nil afterDelay:0.4];
}

- (void)runBotSearch {
	NSString *query = self.currentQuery;
	if (query.length == 0)
		return;
	self.searchState = TGBotSearchStateSearching;
	[self refreshScreen];

	__weak typeof(self) weakSelf = self;
	[TGContactsService userIdForUsername:query completion:^(int64_t userId, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (![strongSelf.currentQuery isEqualToString:query])
			return;
		if (error != nil || !userId) {
			strongSelf.searchState = error != nil ? TGBotSearchStateLookupFailed : TGBotSearchStateNotFound;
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
				innerSelf.searchState = TGBotSearchStateNotBot;
				[innerSelf refreshScreen];
				return;
			}
			if (!canConnectToBusiness) {
				innerSelf.searchState = TGBotSearchStateNotEligible;
				[innerSelf refreshScreen];
				return;
			}
			innerSelf.searchState = TGBotSearchStateFound;
			innerSelf.resultUsername = query;
			innerSelf.resultUserId = userId;
			innerSelf.resultName = [TGUserDisplayNameStore nameForUserId:userId];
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
