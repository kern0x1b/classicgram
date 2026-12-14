#import "TGTopicsViewControllerInternal.h"
#import "TDError.h"
#import "TGFriendlyError.h"
#import "TGStrings.h"
#import "TGClient+Forums.h"
#import "TGForumTopicService.h"

static const NSTimeInterval kTopicsSearchDebounce = 0.4;

@implementation TGTopicsViewController (Search)

- (void)searchTextChanged:(NSString *)text {
	[NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(runSearchNow) object:nil];

	NSString *query = [text stringByTrimmingCharactersInSet:
			[NSCharacterSet whitespaceAndNewlineCharacterSet]];
	if (query.length == 0) {
		[self clearSearch];
		return;
	}

	self.searchQuery = query;
	[self performSelector:@selector(runSearchNow) withObject:nil afterDelay:kTopicsSearchDebounce];
}

- (void)runSearchNow {
	[NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(runSearchNow) object:nil];
	NSString *query = self.searchQuery;
	if (query.length == 0)
		return;

	self.searching = YES;
	__weak typeof(self) weakSelf = self;
	[TGForumTopicService searchForumTopicsInChat:self.chatId query:query
									completion:^(NSArray *topics, TDError *error) {
										TGTopicsViewController *strongSelf = weakSelf;
										if (!strongSelf || strongSelf.searchQuery.length == 0 || ![strongSelf.searchQuery isEqualToString:query])
											return;
										strongSelf.searching = NO;
										if (error)
											[strongSelf showError:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())];
										else
											strongSelf.searchResults = topics;
										[strongSelf refreshModels];
										[strongSelf updateEmptyState];
									}];
}

- (void)clearSearch {
	[NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(runSearchNow) object:nil];
	self.searchQuery = nil;
	self.searchResults = nil;
	self.searching = NO;
	[self.spinner stopAnimating];
	[self refreshModels];
	[self updateEmptyState];
}

@end
