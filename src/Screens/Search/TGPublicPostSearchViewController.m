#import "TGPublicPostSearchViewController.h"
#import "TGPublicPostSearchScreen.h"
#import "TGStrings.h"

#import "TGClient+Search.h"
#import "TGChatSummary.h"
#import "TGLocalization.h"
#import "TGChatViewController.h"
#import "TGDateUtils.h"
#import "TGAlertView.h"
#import "TGTableRow.h"
#import "TGMessagePresentation.h"
#import "TGSearchDerivation.h"
#import "TDLib.h"
#import "TGClient+ChatStore.h"

@interface TGPublicPostSearchViewController () <TGPublicPostSearchScreenSource>
@property (nonatomic, strong) NSMutableArray *posts;
@property (nonatomic, copy) NSString *typedQuery;
@property (nonatomic, copy) NSString *query;
@property (nonatomic, copy) NSString *nextOffset;
@property (nonatomic, copy) NSString *statusMessage;
@property (nonatomic, assign) BOOL loading;
@property (nonatomic, assign) BOOL limitsExceeded;
@property (nonatomic, strong) NSDictionary *lastLimits;
@property (nonatomic, assign) NSInteger pendingPaidStarCount;
@property (nonatomic, assign) BOOL confirmingPaidSearch;
@property (nonatomic, assign) NSUInteger searchGeneration;
@end

@implementation TGPublicPostSearchViewController

- (instancetype)init {
	__block __weak TGPublicPostSearchViewController *source = nil;
	self = [super initWithBuilder:^{ return TGPublicPostSearchScreenBuild(source); } style:TGPublicPostSearchScreenStyle()];
	if (self) {
		source = self;
		self.posts = [NSMutableArray array];
		self.typedQuery = @"";
		self.query = @"";
		self.nextOffset = @"";
		self.statusMessage = TGStr_HashtagSearch_SearchPrompt();
	}
	return self;
}

- (void)setStatusText:(NSString *)text {
	self.statusMessage = text ?: @"";
	[self refreshScreen];
}

- (NSString *)statusText {
	return self.statusMessage;
}

- (BOOL)isLoading {
	return self.loading;
}

- (void)queryChanged:(NSString *)text {
	self.typedQuery = text ?: @"";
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
	[[TGClient shared] publicPostSearchLimitsForQuery:self.query completion:^(NSDictionary *limits) {
		typeof(self) strongSelf = weakSelf;
		if (strongSelf == nil || strongSelf.searchGeneration != generation)
			return;
		if (limits == nil) {
			strongSelf.loading = NO;
			[strongSelf setStatusText:TGStr_Story_PublicPosts_LimitsFailed()];
			return;
		}
		strongSelf.lastLimits = limits;
		if ([limits[@"isCurrentQueryFree"] boolValue]) {
			[strongSelf performSearchAtOffset:@"" starCount:0];
			return;
		}

		strongSelf.loading = NO;
		[strongSelf presentPaidSearchWithLimits:limits];
	}];
}

- (void)presentPaidSearchWithLimits:(NSDictionary *)limits {
	NSInteger stars = [limits[@"starCount"] integerValue];
	if (stars <= 0) {
		NSInteger dailyFreeQueryCount = [limits[@"dailyFreeQueryCount"] integerValue];
		[self setStatusText:TGStr_ChatList_GlobalSearch_LimitPlaceholder_Text(dailyFreeQueryCount)];
		return;
	}
	self.pendingPaidStarCount = stars;
	[self refreshScreen];
}

- (void)hidePaidSearch {
	if (self.pendingPaidStarCount <= 0)
		return;
	self.pendingPaidStarCount = 0;
	[self refreshScreen];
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
	[self refreshScreen];

	NSUInteger generation = self.searchGeneration;
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] searchPublicPostsWithQuery:self.query
										   offset:offset
										starCount:starCount
											limit:20
									   completion:^(NSArray *messages, NSString *nextOffset,
										   NSDictionary *limits, BOOL limitsExceeded,
										   NSString *error) {
										   typeof(self) strongSelf = weakSelf;
										   if (strongSelf == nil
											   || strongSelf.searchGeneration != generation)
											   return;
										   strongSelf.loading = NO;

										   if (error.length) {
											   [strongSelf setStatusText:error];
											   return;
										   }

										   if (limits != nil)
											   strongSelf.lastLimits = limits;
										   strongSelf.limitsExceeded = limitsExceeded;
										   strongSelf.nextOffset = limitsExceeded ? offset : (nextOffset ?: @"");
										   [strongSelf.posts addObjectsFromArray:messages];
										   [strongSelf refreshScreen];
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
	NSInteger remaining = [self.lastLimits[@"remainingFreeQueryCount"] integerValue];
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

- (NSArray *)postRows {
	NSMutableArray *rows = [NSMutableArray arrayWithCapacity:self.posts.count];
	__weak typeof(self) weakSelf = self;
	[self.posts enumerateObjectsUsingBlock:^(TGMessagePresentation *presentation, NSUInteger index, BOOL *stop) {
		TDMessage *post = presentation.message;
		NSString *chatTitle = [[TGClient shared] chatForId:post.chatId].title ?: @"";
		NSString *text = TGSearchTextForContent(post.content) ?: @"";
		NSInteger date = post.date;
		NSString *snippet = text.length ? text : TGStr_Business_Links_ItemNoText();
		NSString *detail = date > 0
			? [NSString stringWithFormat:@"%@ · %@", [TGDateUtils stringForMessageListDate:(int)date], snippet]
			: snippet;
		NSString *identifier = [NSString stringWithFormat:@"post_%lu", (unsigned long)index];
		TGTableRow *row = [TGTableRow subtitleRowWithIdentifier:identifier
														  title:chatTitle.length ? chatTitle : TGStr_ChatList_UnnamedChat()
													   subtitle:detail
														 action:^{
															 [weakSelf openPost:post];
														 }];
		row.detailLines = 2;
		[rows addObject:row];
	}];
	return rows;
}

- (void)openPost:(TDMessage *)post {
	int64_t chatId = post.chatId;
	int64_t messageId = post.identifier;
	if (!chatId)
		return;

	__weak typeof(self) weakSelf = self;
	[[TGClient shared] chatSummaryForChatId:chatId completion:^(TGChatSummary *chat, TDError *error) {
		typeof(self) strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		if (error) {
			[[[UIAlertView alloc] initWithTitle:@"" message:TGStr_Login_UnknownError() delegate:nil cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil] show];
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
