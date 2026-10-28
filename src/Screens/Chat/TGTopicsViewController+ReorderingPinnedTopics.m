#import "TGTopicsViewControllerInternal.h"
#import "TDError.h"
#import "TGFriendlyError.h"
#import "TGStrings.h"
#import "TGClient+Forums.h"

@implementation TGTopicsViewController (Reordering)

- (void)beginReordering {
	if ([self pinnedCount] < 2)
		return;

	self.actionTopic = nil;
	self.reordering = YES;
	self.orderDirty = NO;
	[self rebuildTopicRows];
	[self refreshScreen];
	[self.tableView setEditing:YES animated:YES];
}

- (void)endReordering {
	self.reordering = NO;
	[self.tableView setEditing:NO animated:YES];
	[self rebuildTopicRows];
	[self refreshScreen];

	BOOL remoteChangeWhileReordering = self.reloadPendingAfterReorder;
	self.reloadPendingAfterReorder = NO;

	if (!self.orderDirty) {
		[self loadFirstPage];
		return;
	}
	self.orderDirty = NO;

	NSArray *ids = [self pinnedTopicIdsFromTopics:self.topics];
	if (ids.count < 2) {
		[self loadFirstPage];
		return;
	}

	if (!remoteChangeWhileReordering) {
		[self sendPinnedTopicOrder:ids];
		return;
	}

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
								   if (error) {
									   [strongSelf showError:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())];
									   [strongSelf loadFirstPage];
									   return;
								   }
								   NSArray *latest = [strongSelf cleanedTopics:topics];
								   NSArray *reconciled = [strongSelf reconcilePinnedOrder:ids withLatestTopics:latest];
								   if (reconciled.count < 2) {
									   [strongSelf loadFirstPage];
									   return;
								   }
								   [strongSelf sendPinnedTopicOrder:reconciled];
							   }];
}

- (void)moveTopicFromRow:(NSInteger)from toRow:(NSInteger)to {
	NSInteger pinned = [self pinnedCount];
	if (from < 0 || from >= pinned || from >= (NSInteger)self.topics.count)
		return;

	NSMutableArray *ordered = [self.topics mutableCopy];
	NSDictionary *topic = ordered[from];
	[ordered removeObjectAtIndex:from];
	NSInteger target = MIN(MAX(to, 0), pinned - 1);
	[ordered insertObject:topic atIndex:target];
	self.topics = ordered;
	self.orderDirty = YES;
	[self rebuildTopicRows];
}

- (void)sendPinnedTopicOrder:(NSArray *)ids {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] setPinnedForumTopicsInChat:self.chatId topicIds:ids
									   completion:^(TDError *error) {
										   if (error)
											   [weakSelf showError:TGStr_Topics_CouldNotReorder()];
										   [weakSelf loadFirstPage];
									   }];
}

- (NSArray *)pinnedTopicIdsFromTopics:(NSArray *)topics {
	NSMutableArray *ids = [NSMutableArray array];
	for (NSDictionary *topic in topics) {
		if (!TGTopicFlag(topic, @"isPinned"))
			continue;
		int32_t topicId = [self topicIdOf:topic];
		if (topicId != 0)
			[ids addObject:@(topicId)];
	}
	return ids;
}

- (NSArray *)reconcilePinnedOrder:(NSArray *)localOrderIds withLatestTopics:(NSArray *)latestTopics {
	NSArray *latestPinnedIds = [self pinnedTopicIdsFromTopics:latestTopics];
	NSSet *latestPinnedSet = [NSSet setWithArray:latestPinnedIds];

	NSMutableArray *reconciled = [NSMutableArray array];
	for (NSNumber *topicId in localOrderIds) {
		if ([latestPinnedSet containsObject:topicId])
			[reconciled addObject:topicId];
	}
	for (NSNumber *topicId in latestPinnedIds) {
		if (![reconciled containsObject:topicId])
			[reconciled addObject:topicId];
	}
	return reconciled;
}

@end
