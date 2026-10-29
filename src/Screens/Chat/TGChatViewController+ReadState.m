#import "TGClient+ChatStore.h"
#import "TGChatViewController.h"
#import "TGMessageModel.h"
#import "TGChatViewControllerInternal.h"
#import "TGClient.h"
#import "TGClient+ChatState.h"
#import "TGClient+Messages.h"
#import "TGClient+TDSenders.h"
#import "TGMessageReadSource.h"

@implementation TGChatViewController (ReadState)

- (void)markVisibleMessagesRead {
	NSArray *visible = [self.table indexPathsForVisibleRows];
	NSMutableArray *fresh = [NSMutableArray array];
	NSMutableSet *currentlyVisibleChannelPostIds = [NSMutableSet set];
	for (NSIndexPath *path in visible) {
		CGRect rowFrame = [self.table rectForRowAtIndexPath:path];
		CGRect visiblePortion = CGRectIntersection(rowFrame, self.table.bounds);
		for (TGMessagePresentation *m in [self messagesAtRow:path.row]) {
			if (![m.flat[@"id"] isKindOfClass:NSNumber.class])
				continue;
			if (!m.message.isOutgoing && ![self.readMessageIds containsObject:m.flat[@"id"]]) {
				[self.readMessageIds addObject:m.flat[@"id"]];
				[fresh addObject:m.flat[@"id"]];
			}
			if (m.message.isChannelPost) {
				NSNumber *messageId = m.flat[@"id"];
				[currentlyVisibleChannelPostIds addObject:messageId];
				int32_t seenRatio = rowFrame.size.height > 0
					? (int32_t)MIN(1000.0, 1000.0 * visiblePortion.size.height / rowFrame.size.height)
					: 1000;
				NSArray *existing = self.channelViewMetricsStart[messageId];
				if (!existing) {
					CGFloat viewportHeight = self.table.bounds.size.height;
					int32_t heightToViewportRatio = viewportHeight > 0
						? (int32_t)MIN(1000.0, 1000.0 * rowFrame.size.height / viewportHeight)
						: 1000;
					self.channelViewMetricsStart[messageId] =
						@[ [NSDate date], @(heightToViewportRatio), @(seenRatio) ];
				} else {
					self.channelViewMetricsStart[messageId] =
						@[ existing[0], existing[1], @(seenRatio) ];
				}
			}
		}
	}
	[self flushChannelViewMetricsExceptForIds:currentlyVisibleChannelPostIds];
	if (fresh.count) {
		BOOL chatIsForum = [[TGClient shared] isForumChat:[[TGClient shared] chatInfoForId:self.chatId]];
		[[TGClient shared] markRead:fresh inChat:self.chatId
							 source:TGMessageReadSource(self.threadId != 0, chatIsForum)];
		[self updateScrollDownButton];
	}
}

- (NSInteger)unreadMessagesStillBelow {
	if (self.lastReadInboxOnOpen == 0)
		return 0;

	NSInteger unread = 0;
	for (TGMessagePresentation *m in self.messages) {
		if (m.message.isOutgoing || [m.flat[@"service"] boolValue])
			continue;
		NSNumber *messageId = [m.flat[@"id"] isKindOfClass:NSNumber.class] ? m.flat[@"id"] : nil;
		if (!messageId || [messageId longLongValue] <= self.lastReadInboxOnOpen)
			continue;
		if ([self.readMessageIds containsObject:messageId])
			continue;
		unread++;
	}
	return unread;
}

- (void)flushChannelViewMetricsExceptForIds:(NSSet *)keepIds {
	NSMutableArray *stoppedIds = [NSMutableArray array];
	for (NSNumber *messageId in self.channelViewMetricsStart.allKeys)
		if (!keepIds || ![keepIds containsObject:messageId])
			[stoppedIds addObject:messageId];
	for (NSNumber *messageId in stoppedIds)
		[self flushChannelViewMetricsForMessageId:messageId];
}

- (void)flushChannelViewMetricsForMessageId:(NSNumber *)messageId {
	NSArray *tracked = self.channelViewMetricsStart[messageId];
	if (!tracked)
		return;
	[self.channelViewMetricsStart removeObjectForKey:messageId];
	NSDate *start = tracked[0];
	int32_t heightToViewportRatio = [tracked[1] intValue];
	int32_t seenRatio = [tracked[2] intValue];
	NSTimeInterval elapsed = -[start timeIntervalSinceNow];
	int32_t ms = (int32_t)MIN(elapsed * 1000.0, (NSTimeInterval)INT32_MAX);
	if (ms < 200)
		return;
	[[TGClient shared] tdSendMessageViewMetricsWithChatId:self.chatId messageId:messageId.longLongValue timeInViewMs:ms activeTimeInViewMs:ms heightToViewportRatioPerMille:heightToViewportRatio seenRangeRatioPerMille:seenRatio completion:nil];
}

@end
