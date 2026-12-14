#import "TGMediaViewControllerInternal.h"
#import "TGTheme.h"
#import "TGViewRecycler.h"

@implementation TGMediaViewController (Search)

- (void)reloadFromStart {
	self.loadToken++;
	[self.items removeAllObjects];
	self.lastMessageId = 0;
	self.canLoadMore = YES;
	self.loadedOnce = NO;
	self.loadMoreFailureText = nil;
	self.loading = NO;
	[self.recycler removeAllViews];
	[self refreshScreen];
	[self loadNextPage];
}

@end
