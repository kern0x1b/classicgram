#import "TGPublicPostSearchViewController.h"
#import "TGPublicPostSearchListBridge.h"
#import "TGPublicPostSearchModels.h"
#import "TGPublicPostRowModel.h"
#import "TGStrings.h"

#import "TGClient+Search.h"
#import "TGFriendlyError.h"
#import "TGMessageService.h"
#import "TGChatSummary.h"
#import "TGLocalization.h"
#import "TGChatViewController.h"
#import "TGDateUtils.h"
#import "TGAlertView.h"
#import "TGMessagePresentation.h"
#import "TGSearchDerivation.h"
#import "TDLib.h"
#import "TGClient+ChatStore.h"
#import "TGChatService.h"
#import "TGAlertView.h"

@interface TGPublicPostSearchViewController () <TGPublicPostSearchListHandler>
@property (nonatomic, strong) TGPublicPostSearchListBridge *list;
@property (nonatomic, strong) NSMutableArray *posts;
@property (nonatomic, copy) NSString *typedQuery;
@property (nonatomic, copy) NSString *query;
@property (nonatomic, copy) NSString *nextOffset;
@property (nonatomic, copy) NSString *statusMessage;
@property (nonatomic, assign) BOOL loading;
@property (nonatomic, assign) BOOL limitsExceeded;
@property (nonatomic, strong) TDPublicPostSearchLimits *lastLimits;
@property (nonatomic, assign) NSInteger pendingPaidStarCount;
@property (nonatomic, assign) BOOL confirmingPaidSearch;
@property (nonatomic, assign) NSUInteger searchGeneration;
@end

@implementation TGPublicPostSearchViewController

- (instancetype)init {
	TGPublicPostSearchListBridge *list = [[TGPublicPostSearchListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		self.list = list;
		list.handler = self;
		self.posts = [NSMutableArray array];
		self.typedQuery = @"";
		self.query = @"";
		self.nextOffset = @"";
		self.statusMessage = TGStr_HashtagSearch_SearchPrompt();
	}
	return self;
}

- (void)loadModelsWithCompletion:(void (^)(TGPublicPostSearchModels *container, NSError *error))completion {
	TGPublicPostSearchModels *container = [[TGPublicPostSearchModels alloc] init];
	container.models = @[];
	completion(container, nil);
}

- (NSArray *)builtModels {
	NSMutableArray *models = [NSMutableArray arrayWithCapacity:self.posts.count];
	for (TGMessagePresentation *presentation in self.posts)
		[models addObject:[TGPublicPostRowModel modelWithPresentation:presentation]];
	return models;
}

- (void)refreshModels {
	self.list.models = [self builtModels];
	[self refreshScreen];
}

- (void)selectModel:(TGPublicPostRowModel *)model {
	[self openPost:model.presentation.message];
}

- (void)setStatusText:(NSString *)text {
	self.statusMessage = text;
	[self refreshModels];
}

- (NSString *)statusText {
	return self.statusMessage;
}

- (BOOL)isLoading {
	return self.loading;
}

- (void)queryChanged:(NSString *)text {
	self.typedQuery = text;
}

- (void)runSearch {
	NSString *query = [self.typedQuery stringByTrimmingCharactersInSet:
			[NSCharacterSet whitespaceAndNewlineCharacterSet]];
	if (!query.length)
		return;
	self.searchGeneration++;
	self.loading = NO;
	self.query = query;
	self.nextOffset = @"";
	[self.posts removeAllObjects];
	[self hidePaidSearch];
	[self checkLimitsThenSearch];
}

#pragma mark - the free/paid pre-flight

- (void)checkLimitsThenSearch {
	if (self.loading)
		return;
	self.loading = YES;
	[self setStatusText:@""];

	NSUInteger generation = self.searchGeneration;
	__weak typeof(self) weakSelf = self;
	[TGMessageService publicPostSearchLimitsForQuery:self.query completion:^(TDPublicPostSearchLimits *limits, TDError *error) {
		typeof(self) strongSelf = weakSelf;
		if (strongSelf == nil || strongSelf.searchGeneration != generation)
			return;
		if (error != nil || limits == nil) {
			strongSelf.loading = NO;
			[strongSelf setStatusText:TGStr_Story_PublicPosts_LimitsFailed()];
			return;
		}
		strongSelf.lastLimits = limits;
		if (limits.isCurrentQueryFree) {
			[strongSelf performSearchAtOffset:@"" starCount:0];
			return;
		}

		strongSelf.loading = NO;
		[strongSelf presentPaidSearchWithLimits:limits];
	}];
}

- (void)presentPaidSearchWithLimits:(TDPublicPostSearchLimits *)limits {
	NSInteger stars = limits.starCount;
	if (stars <= 0) {
		NSInteger dailyFreeQueryCount = limits.dailyFreeQueryCount;
		[self setStatusText:TGStr_ChatList_GlobalSearch_LimitPlaceholder_Text(dailyFreeQueryCount)];
		return;
	}
	self.pendingPaidStarCount = stars;
	[self refreshModels];
}

- (void)hidePaidSearch {
	if (self.pendingPaidStarCount <= 0)
		return;
	self.pendingPaidStarCount = 0;
	[self refreshModels];
}

- (BOOL)showsPaidSearch {
	return self.pendingPaidStarCount > 0;
}

- (NSString *)paidSearchTitle {
	return [TGStr_ChatList_GlobalSearch_SearchButtonPaidTitle([@(self.pendingPaidStarCount) stringValue])
		stringByReplacingOccurrencesOfString:@"*" withString:@"★"];
}

- (void)paidSearchPressed {
	if (self.pendingPaidStarCount <= 0 || self.confirmingPaidSearch)
		return;
	self.confirmingPaidSearch = YES;
	NSInteger stars = self.pendingPaidStarCount;
	NSString *offset = self.nextOffset;
	NSUInteger generation = self.searchGeneration;
	__weak typeof(self) weakSelf = self;
	TGAlertView *alert = [TGAlertView alloc];
	alert = [alert initWithTitle:TGStr_Stars_Transfer_Title()
						 message:TGStr_Story_PublicPosts_ConfirmPaidSearchMessage([NSString stringWithFormat:@"%ld ★", (long)stars])
			   cancelButtonTitle:TGStr_Common_Cancel()
				   okButtonTitle:TGStr_Stars_Transfer_Pay()
				 completionBlock:^(bool okButtonPressed) {
					 typeof(self) strongSelf = weakSelf;
					 if (!strongSelf)
						 return;
					 strongSelf.confirmingPaidSearch = NO;
					 if (!okButtonPressed || strongSelf.searchGeneration != generation)
						 return;
					 [strongSelf hidePaidSearch];
					 [strongSelf performSearchAtOffset:offset starCount:stars];
				 }];
	[alert show];
}

- (void)performSearchAtOffset:(NSString *)offset starCount:(NSInteger)starCount {
	self.loading = YES;
	[self refreshModels];

	NSUInteger generation = self.searchGeneration;
	__weak typeof(self) weakSelf = self;
	[TGMessageService searchPublicPostsWithQuery:self.query
		offset:offset
		limit:20
		starCount:starCount
		completion:^(TDFoundPublicPosts *result, TDError *error) {
			typeof(self) strongSelf = weakSelf;
			if (strongSelf == nil || strongSelf.searchGeneration != generation)
				return;
			strongSelf.loading = NO;
			if (error != nil || result == nil) {
				[strongSelf setStatusText:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())];
				return;
			}
			if (result.searchLimits != nil)
				strongSelf.lastLimits = result.searchLimits;
			strongSelf.limitsExceeded = result.areLimitsExceeded;
			strongSelf.nextOffset = result.areLimitsExceeded ? offset : result.nextOffset;
			[strongSelf.posts addObjectsFromArray:[TGMessageService presentationsOfMessages:result.messages]];
			[strongSelf refreshModels];
			[strongSelf updateStatusAfterSearch];
		}];
}

- (void)updateStatusAfterSearch {
	if (self.limitsExceeded) {
		[self presentPaidSearchWithLimits:self.lastLimits];
		return;
	}
	[self hidePaidSearch];
	if (self.posts.count == 0) {
		[self setStatusText:TGStr_HashtagSearch_NoResults()];
		return;
	}
	NSInteger remaining = self.lastLimits.remainingFreeQueryCount;
	if (self.nextOffset.length == 0) {
		[self setStatusText:TGStr_Story_PublicPosts_EndOfResults()];
	} else {
		[self setStatusText:TGStr_ChatList_GlobalSearch_StartPlaceholder_RemainingSubtitle(remaining)];
	}
}

- (BOOL)canLoadMore {
	return !self.loading && !self.limitsExceeded && self.nextOffset.length > 0 && self.posts.count > 0;
}

- (void)loadMorePosts {
	[self performSearchAtOffset:self.nextOffset starCount:0];
}

#pragma mark - results

- (void)openPost:(TDMessage *)post {
	int64_t chatId = post.chatId;
	int64_t messageId = post.identifier;
	if (!chatId)
		return;

	__weak typeof(self) weakSelf = self;
	[TGChatService chatSummaryForChatId:chatId completion:^(TGChatSummary *chat, TDError *error) {
		typeof(self) strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		if (error) {
			[[[TGAlertView alloc] initWithTitle:TGStr_Toast_CouldNotOpenLink() message:TGStr_Login_UnknownError() delegate:nil cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil] show];
			return;
		}
		TGChatViewController *controller = [[TGChatViewController alloc] init];
		controller.chatId = chatId;
		controller.chatTitle = chat.title;
		controller.group = chat.isGroup || chat.isChannel;
		controller.focusMessageId = messageId;
		[strongSelf.navigationController pushViewController:controller animated:YES];
	}];
}

@end
