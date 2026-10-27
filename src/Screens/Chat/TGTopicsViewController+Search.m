#import "TGTopicsViewControllerInternal.h"
#import "TGClient+Forums.h"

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
	[self performSelector:@selector(runSearchNow) withObject:nil afterDelay:0.4];
}

- (void)runSearchNow {
	[NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(runSearchNow) object:nil];
	NSString *query = self.searchQuery;
	if (query.length == 0)
		return;

	self.searching = YES;
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] searchForumTopicsInChat:self.chatId query:query
									completion:^(NSArray *topics) {
										TGTopicsViewController *strongSelf = weakSelf;
										if (!strongSelf || strongSelf.searchQuery.length == 0 || ![strongSelf.searchQuery isEqualToString:query])
											return;
										strongSelf.searching = NO;
										strongSelf.searchResults = [strongSelf cleanedTopics:topics];
										[strongSelf rebuildTopicRows];
										[strongSelf updateEmptyState];
										[strongSelf refreshScreen];
									}];
}

- (void)clearSearch {
	[NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(runSearchNow) object:nil];
	self.searchQuery = nil;
	self.searchResults = nil;
	self.searching = NO;
	[self.spinner stopAnimating];
	[self rebuildTopicRows];
	[self updateEmptyState];
	[self refreshScreen];
}

@end
