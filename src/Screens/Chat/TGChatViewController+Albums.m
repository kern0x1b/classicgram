#import "TGChatViewController.h"
#import "TGMessageLayoutBuilder.h"
#import "TGMessageModel.h"
#import "TGDayWindow.h"
#import "TGIcons.h"
#import "TGChatViewControllerInternal.h"
#import "TGClient.h"
#import "TGTheme.h"
#import "TGLocalization.h"
#import "TGDayCalendarView.h"
#import "TGPopupMenu.h"
#import "TGMosaicLayout.h"
#import "TGClient+Search.h"
#import "TGMessageService.h"

static const NSInteger kDayJumpContextRows = 12;
static const NSTimeInterval kChatJumpHighlightDuration = 0.65;

@implementation TGChatViewController (Albums)

- (BOOL)messageCanTile:(TGMessagePresentation *)m {
	if (m.isService)
		return NO;
	NSString *album = m.albumId;
	if (!album.length)
		return NO;
	if (![m.messageId isKindOfClass:NSNumber.class])
		return NO;
	TDMessageContentKind kind = m.kind;
	return kind == TDMessageContentKindMessagePhoto ||
		kind == TDMessageContentKindMessageVideo ||
		kind == TDMessageContentKindMessageAnimation;
}

- (NSInteger)displayRowCount {
	return (NSInteger)self.displayRows.count;
}

- (TGMessagePresentation *)messageAtRow:(NSInteger)row {
	if (row < 0 || row >= (NSInteger)self.displayRows.count)
		return nil;
	NSInteger index = [self.displayRows[row] unsignedIntegerValue];
	return index < self.messages.count ? self.messages[index] : nil;
}

- (NSArray *)messagesAtRow:(NSInteger)row {
	NSArray *album = [self albumAtRow:row];
	if (album)
		return album;
	TGMessagePresentation *m = [self messageAtRow:row];
	return m ? @[ m ] : nil;
}

- (NSArray<TGMessagePresentation *> *)albumAtRow:(NSInteger)row {
	if (row < 0 || row >= (NSInteger)self.displayRows.count)
		return nil;
	return self.albumsByRow[@(row)];
}

- (NSInteger)rowForMessageId:(int64_t)messageId {
	NSNumber *row = self.rowByMessageId[@(messageId)];
	return row ? [row integerValue] : NSNotFound;
}

- (CGSize)mosaicBoundsFor:(TGMessagePresentation *)m {
	CGSize maxDimensions = TGChatIsPad() ? CGSizeMake(440, 440)
										 : CGSizeMake(300, 380);
	CGFloat budget = [self maxBubbleWidthFor:m] - 2 * kMessageLayoutPadH;
	if (budget < kMessageLayoutMosaicMinTileSide)
		budget = kMessageLayoutMosaicMinTileSide;
	CGFloat scale = MIN(1.0f, budget / MAX(1.0f, maxDimensions.width));
	return CGSizeMake(floor(maxDimensions.width * scale),
		floor(maxDimensions.height * scale));
}

- (NSDictionary *)mosaicForRow:(NSInteger)row {
	NSArray<TGMessagePresentation *> *album = [self albumAtRow:row];
	if (album.count < 2)
		return nil;

	NSNumber *key = album[0].messageId;
	if (![key isKindOfClass:NSNumber.class])
		return nil;
	NSDictionary *cached = self.mosaics[key];
	if (cached)
		return cached;

	CGSize sizes[kMosaicMaxItems];
	NSInteger count = MIN(album.count, (NSInteger)kMosaicMaxItems);
	for (NSInteger i = 0; i < count; i++) {
		CGSize declared = [self declaredPixelSizeFor:album[i]];
		if (declared.width < 1 || declared.height < 1)
			declared = CGSizeMake(256, 256);
		sizes[i] = declared;
	}

	TGMosaicTile tiles[kMosaicMaxItems];
	CGSize total = CGSizeZero;
	NSUInteger laid = TGMosaicLayoutTiles(sizes, count,
		[self mosaicBoundsFor:album[0]],
		kMessageLayoutAlbumGap, NO, [UIScreen mainScreen].scale,
		tiles, kMosaicMaxItems, &total);
	if (laid < 2)
		return nil;

	NSMutableArray *frames = [NSMutableArray arrayWithCapacity:laid];
	for (NSInteger i = 0; i < laid; i++) {
		[frames addObject:[NSValue valueWithCGRect:tiles[i].frame]];
		NSNumber *memberId = album[i].messageId;
		if ([memberId isKindOfClass:NSNumber.class])
			self.tileSizes[memberId] = [NSValue valueWithCGSize:tiles[i].frame.size];
	}

	NSDictionary *mosaic = @{@"size" : [NSValue valueWithCGSize:total],
		@"frames" : frames};
	self.mosaics[key] = mosaic;
	return mosaic;
}

- (CGSize)tileSizeForMessage:(TGMessagePresentation *)m {
	NSNumber *messageId = [m.messageId isKindOfClass:NSNumber.class] ? m.messageId : nil;
	if (!messageId)
		return CGSizeZero;
	NSValue *known = self.tileSizes[messageId];
	if (known)
		return [known CGSizeValue];
	NSNumber *row = self.rowByMessageId[messageId];
	if (!row || !self.albumsByRow[row])
		return CGSizeZero;
	[self mosaicForRow:[row integerValue]];
	known = self.tileSizes[messageId];
	return known ? [known CGSizeValue] : CGSizeZero;
}

- (CGSize)imageSizeForRow:(NSInteger)row {
	TGMessagePresentation *m = [self messageAtRow:row];
	return m ? [self imageSizeFor:m] : CGSizeZero;
}

- (BOOL)scrollToMessageId:(int64_t)messageId {
	NSInteger row = [self rowForMessageId:messageId];
	if (row == NSNotFound)
		return NO;

	NSIndexPath *path = [NSIndexPath indexPathForRow:row inSection:0];
	[self.table scrollToRowAtIndexPath:path
					  atScrollPosition:UITableViewScrollPositionMiddle
							  animated:YES];
	self.albumHighlightPending = @(row);
	return YES;
}

- (void)scrollViewDidEndScrollingAnimation:(UIScrollView *)scrollView {
	NSNumber *pending = self.albumHighlightPending;
	if (scrollView != self.table || !pending)
		return;
	self.albumHighlightPending = nil;
	if (self.actionsSheet)
		return;
	NSInteger row = pending.integerValue;
	[self setPressedRow:row];
	__weak typeof(self) weakSelf = self;
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(kChatJumpHighlightDuration * NSEC_PER_SEC)),
		dispatch_get_main_queue(), ^{
			TGChatViewController *strongSelf = weakSelf;
			if (strongSelf && strongSelf.pressedRow == row)
				[strongSelf setPressedRow:-1];
		});
}

- (BOOL)dayHeadersOpenTheCalendar {
	return self.chatId != 0 && self.threadId == 0 &&
		!self.selecting && self.messagesBeforePinnedList == nil;
}

- (void)openDayCalendarAroundDate:(NSTimeInterval)date fromRow:(NSInteger)row {
	if (![self dayHeadersOpenTheCalendar] || date <= 0)
		return;

	[self touchedMessageBackground];

	NSMutableArray *loadedDates = [NSMutableArray arrayWithCapacity:self.messages.count];
	for (TGMessagePresentation *m in self.messages) {
		if (!m.flat)
			continue;
		NSNumber *when = [m.date isKindOfClass:NSNumber.class] ? m.date : nil;
		if (when)
			[loadedDates addObject:when];
	}

	CGRect anchor = [self.table convertRect:[self.table rectForRowAtIndexPath:
		[NSIndexPath indexPathForRow:row inSection:0]] toView:self.view];

	__weak typeof(self) weakSelf = self;
	[TGDayCalendarView showForChat:self.chatId
					  savedTopicId:self.savedTopicId
			 directMessagesTopicId:self.directMessagesTopicId
						aroundDate:date
					   loadedDates:loadedDates
					reachesPresent:[self historyWindowHoldsTheNewest]
							inView:self.view
						 asPopover:TGChatIsPad()
						anchorRect:anchor
						 onPickDay:^(NSTimeInterval seek, NSTimeInterval dayStart) {
							 [weakSelf jumpToDayFrom:seek dayStart:dayStart];
						 }];
}

- (void)jumpToDayFrom:(NSTimeInterval)seek dayStart:(NSTimeInterval)dayStart {
	__weak typeof(self) weakSelf = self;
	void (^landed)(int64_t, TDError *) = ^(int64_t messageId, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error)
			return;
		[strongSelf landOnDatedMessage:messageId dayStart:dayStart];
	};
	if (self.savedTopicId != 0)
		[TGMessageService messageInSavedTopic:self.savedTopicId closestToDate:(NSInteger)seek completion:landed];
	else if (self.directMessagesTopicId != 0)
		[TGMessageService messageInDirectMessagesTopic:self.directMessagesTopicId inChat:self.chatId closestToDate:(NSInteger)seek completion:landed];
	else
		[TGMessageService messageInChat:self.chatId closestToDate:(NSInteger)seek completion:landed];
}

- (int64_t)firstLoadedMessageOnDayStartingAt:(NSTimeInterval)dayStart {
	for (TGMessagePresentation *m in self.messages) {
		if (!m.flat)
			continue;
		if (!TGTimestampFallsOnDayStartingAt(m.message.date, dayStart))
			continue;
		return m.message.identifier;
	}
	return 0;
}

- (BOOL)scrollToDayStartingAt:(NSTimeInterval)dayStart orMessage:(int64_t)messageId {
	int64_t opener = [self firstLoadedMessageOnDayStartingAt:dayStart];
	if (opener != 0 && [self scrollToMessageId:opener])
		return YES;
	return [self scrollToMessageId:messageId];
}

- (void)landOnDatedMessage:(int64_t)messageId dayStart:(NSTimeInterval)dayStart {
	if ([self scrollToDayStartingAt:dayStart orMessage:messageId])
		return;

	__weak typeof(self) weakSelf = self;
	void (^loaded)(NSArray *) = ^(NSArray *messages) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (messages.count) {
			strongSelf.messages = [strongSelf messagesMerging:messages];
			[strongSelf.table reloadData];
			[strongSelf fetchMissingImages];
			[strongSelf resolveUnknownSenders];
			[strongSelf resolveUnknownForwardOrigins];
			[strongSelf fetchMissingQuotes];
		}
		if ([strongSelf scrollToDayStartingAt:dayStart orMessage:messageId])
			return;
		[strongSelf loadDeeperHistoryAndScrollTo:messageId];
	};
	if (self.savedTopicId != 0)
		[TGMessageService historyForSavedTopic:self.savedTopicId aroundMessage:messageId newer:kDayJumpContextRows limit:kHistoryPageLimit completion:loaded];
	else if (self.directMessagesTopicId != 0)
		[TGMessageService historyForDirectMessagesTopic:self.directMessagesTopicId inChat:self.chatId aroundMessage:messageId newer:kDayJumpContextRows limit:kHistoryPageLimit completion:loaded];
	else
		[TGMessageService historyForChat:self.chatId thread:self.threadId aroundMessage:messageId newer:kDayJumpContextRows limit:kHistoryPageLimit onlyLocal:NO progress:nil completion:loaded];
}

@end
