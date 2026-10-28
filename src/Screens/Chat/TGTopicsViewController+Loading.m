#import "TGTopicsViewControllerInternal.h"
#import "TDError.h"
#import "TGFriendlyError.h"
#import "TGStrings.h"
#import "TGClient+Forums.h"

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

	self.nextOffset = nil;
	self.reachedEnd = NO;

	__weak typeof(self) weakSelf = self;
	[[TGClient shared] forumTopicsForChat:self.chatId
									query:nil
							   offsetDate:0
						  offsetMessageId:0
							offsetTopicId:0
									limit:40
							   completion:^(NSArray *topics, NSDictionary *nextOffset, NSInteger totalCount, TDError *error) {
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
								   strongSelf.nextOffset = nextOffset;
								   NSArray *clean = [strongSelf cleanedTopics:topics];
								   strongSelf.reachedEnd = (clean.count == 0 || nextOffset == nil);
								   strongSelf.topics = [strongSelf orderedTopics:clean];

								   [strongSelf rebuildTopicRows];
								   [strongSelf refreshScreen];
								   [strongSelf updateEmptyState];
								   [strongSelf updateSubtitle];
							   }];
}

- (void)loadNextPage {
	if (self.loading || self.loadingMore || self.reordering || self.reachedEnd || self.searchResults)
		return;
	NSDictionary *offset = self.nextOffset;
	if (![offset isKindOfClass:NSDictionary.class]) {
		self.reachedEnd = YES;
		[self refreshScreen];
		return;
	}

	self.loadingMore = YES;
	NSInteger offsetDate = TGTopicInteger(offset, @"date");
	int64_t offsetMessageId = TGTopicLongLong(offset, @"messageId");
	int32_t offsetTopicId = (int32_t)TGTopicInteger(offset, @"topicId");

	__weak typeof(self) weakSelf = self;
	[[TGClient shared] forumTopicsForChat:self.chatId
									query:nil
							   offsetDate:offsetDate
						  offsetMessageId:offsetMessageId
							offsetTopicId:offsetTopicId
									limit:40
							   completion:^(NSArray *topics, NSDictionary *nextOffset, NSInteger totalCount, TDError *error) {
								   TGTopicsViewController *strongSelf = weakSelf;
								   if (!strongSelf)
									   return;
								   strongSelf.loadingMore = NO;
								   if (error) {
										[strongSelf showError:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())];
										return;
								   }

								   NSArray *page = [strongSelf cleanedTopics:topics];
								   if (page.count == 0 || nextOffset == nil)
									   strongSelf.reachedEnd = YES;
								   if (page.count > 0) {
									   if (totalCount > 0)
										   strongSelf.totalCount = totalCount;
									   strongSelf.nextOffset = nextOffset;

									   NSMutableSet *known = [NSMutableSet set];
									   for (NSDictionary *topic in strongSelf.topics)
										   [known addObject:@([strongSelf topicIdOf:topic])];

									   NSMutableArray *combined = [strongSelf.topics mutableCopy];
									   for (NSDictionary *topic in page) {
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

- (NSArray *)cleanedTopics:(NSArray *)topics {
	NSMutableArray *clean = [NSMutableArray array];
	if ([topics isKindOfClass:NSArray.class]) {
		for (id topic in topics) {
			if ([topic isKindOfClass:NSDictionary.class])
				[clean addObject:topic];
		}
	}
	return clean;
}

- (NSArray *)orderedTopics:(NSArray *)topics {
	NSMutableArray *ordered = [NSMutableArray arrayWithCapacity:topics.count];
	for (NSDictionary *topic in topics) {
		if (TGTopicFlag(topic, @"isPinned"))
			[ordered addObject:topic];
	}
	for (NSDictionary *topic in topics) {
		if (!TGTopicFlag(topic, @"isPinned"))
			[ordered addObject:topic];
	}
	return ordered;
}

@end
