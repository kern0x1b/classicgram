#import "TGTopicsViewControllerInternal.h"
#import "TDError.h"
#import "TDLib.h"
#import "TGFriendlyError.h"
#import "TGStrings.h"
#import "TGClient+Forums.h"
#import "TGForumTopicService.h"

@implementation TGTopicsViewController (Loading)

- (void)loadFirstPage {
	if (self.loading)
		return;
	if (self.reordering) {
		self.reloadPendingAfterReorder = YES;
		return;
	}
	self.loading = YES;

	if (!self.loadedOnce) {
		self.emptyContainer.hidden = YES;
		[self.spinner startAnimating];
	}

	self.nextPage = nil;
	self.reachedEnd = NO;

	__weak typeof(self) weakSelf = self;
	[TGForumTopicService forumTopicsForChat:self.chatId
									query:nil
							   offsetDate:0
						  offsetMessageId:0
							offsetTopicId:0
									limit:40
							   completion:^(NSArray *topics, TDForumTopics *page, NSInteger totalCount, TDError *error) {
								   TGTopicsViewController *strongSelf = weakSelf;
								   if (!strongSelf)
									   return;
								   strongSelf.loading = NO;
								   strongSelf.loadedOnce = YES;
								   [strongSelf.spinner stopAnimating];
								   if ([strongSelf respondsToSelector:@selector(refreshControl)])
									   [strongSelf.refreshControl endRefreshing];

								   if (error) {
									   [strongSelf showError:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())];
									   return;
								   }
								   strongSelf.totalCount = totalCount;
								   strongSelf.nextPage = page;
								   strongSelf.reachedEnd = (topics.count == 0 || page == nil);
								   strongSelf.topics = [strongSelf orderedTopics:topics];

								   [strongSelf rebuildTopicRows];
								   [strongSelf refreshScreen];
								   [strongSelf updateEmptyState];
								   [strongSelf updateSubtitle];
							   }];
}

- (void)loadNextPage {
	if (self.loading || self.loadingMore || self.reordering || self.reachedEnd || self.searchResults)
		return;
	TDForumTopics *offset = self.nextPage;
	if (!offset) {
		self.reachedEnd = YES;
		[self refreshScreen];
		return;
	}

	self.loadingMore = YES;

	__weak typeof(self) weakSelf = self;
	[TGForumTopicService forumTopicsForChat:self.chatId
									query:nil
							   offsetDate:offset.nextOffsetDate
						  offsetMessageId:offset.nextOffsetMessageId
							offsetTopicId:offset.nextOffsetForumTopicId
									limit:40
							   completion:^(NSArray *topics, TDForumTopics *page, NSInteger totalCount, TDError *error) {
								   TGTopicsViewController *strongSelf = weakSelf;
								   if (!strongSelf)
									   return;
								   strongSelf.loadingMore = NO;
								   if (error) {
									   [strongSelf showError:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())];
									   return;
								   }

								   if (topics.count == 0 || page == nil)
									   strongSelf.reachedEnd = YES;
								   if (topics.count > 0) {
									   if (totalCount > 0)
										   strongSelf.totalCount = totalCount;
									   strongSelf.nextPage = page;

									   NSMutableSet *known = [NSMutableSet set];
									   for (TDForumTopic *topic in strongSelf.topics)
										   [known addObject:@([strongSelf topicIdOf:topic])];

									   NSMutableArray *combined = [strongSelf.topics mutableCopy];
									   for (TDForumTopic *topic in topics) {
										   NSNumber *identifier = @([strongSelf topicIdOf:topic]);
										   if ([known containsObject:identifier])
											   continue;
										   [known addObject:identifier];
										   [combined addObject:topic];
									   }
									   strongSelf.topics = [strongSelf orderedTopics:combined];
								   }

								   [strongSelf rebuildTopicRows];
								   [strongSelf refreshScreen];
								   [strongSelf updateEmptyState];
								   [strongSelf updateSubtitle];
							   }];
}

- (NSArray *)orderedTopics:(NSArray *)topics {
	NSMutableArray *ordered = [NSMutableArray arrayWithCapacity:topics.count];
	for (TDForumTopic *topic in topics) {
		if (topic.isPinned)
			[ordered addObject:topic];
	}
	for (TDForumTopic *topic in topics) {
		if (!topic.isPinned)
			[ordered addObject:topic];
	}
	return ordered;
}

@end
