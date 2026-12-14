#import "TGClient+Messages.h"
#import "TGMessageLayoutBuilder.h"
#import "TDError.h"
#import "TGChatViewController.h"
#import "TGChatHistoryCache.h"
#import "TGChatViewControllerInternal.h"
#import "TGChatHistoryMerge.h"
#import "TGChatOpenAnchor.h"
#import "TGMessageModel.h"
#import "TGMessageMedia.h"
#import "TGChatMessageText.h"
#import "TGMessageStamp.h"
#import "TGClient+Private.h"
#import "TGTheme.h"
#import "TGClient.h"
#import "TGClient+ChatState.h"
#import "TGClient+ChatList.h"
#import "TGIcons.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGPreferenceFlags.h"
#import "TGPreferences.h"
#import "TGLinkPreviewView.h"
#import "TGLinkPreviewPresentation.h"
#import "TGReactionPickerView.h"
#import "TGImageDecode.h"
#import "AppDelegate.h"
#import "TGClient+MessageContent.h"
#import "TGClient+Files.h"
#import "TGClient+Reactions.h"
#import "TGClient+SecretChats.h"
#import "TGWebLinkService.h"
#import "TGClient+WebLinks.h"
#import "TGFileDownloadService.h"
#import "TGAccountManager.h"
#import "TGChatPositionKey.h"
#import "TGLiveLocationRehydration.h"
#import "TGLinkPreviewFetchDecision.h"
#import "TGChatUpgradeMarkerFilter.h"
#import "TGAnimatedStickerFormat.h"
#import "TGImageRender.h"
#import "TGContactsService.h"
#import "TGMessageService.h"
#import "TGChatService.h"

@implementation TGChatViewController (Data)

- (void)showHistorySpinnerAfterGrace {
	if (self.historySpinner)
		return;
	self.historySpinner = [[UIActivityIndicatorView alloc]
		initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleGray];
	self.historySpinner.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin |
		UIViewAutoresizingFlexibleRightMargin |
		UIViewAutoresizingFlexibleTopMargin |
		UIViewAutoresizingFlexibleBottomMargin;
	self.historySpinner.hidesWhenStopped = YES;
	[self.view insertSubview:self.historySpinner aboveSubview:self.table];

	__weak typeof(self) weakSelf = self;
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.4 * NSEC_PER_SEC)),
		dispatch_get_main_queue(), ^{
			TGChatViewController *strongSelf = weakSelf;
			if (!strongSelf || !strongSelf.historySpinner || strongSelf.messages.count)
				return;
			CGRect history = strongSelf.table.frame;
			strongSelf.historySpinner.center = CGPointMake(
				floor(CGRectGetMidX(history)),
				floor(CGRectGetMidY(history) + strongSelf.pinnedBannerInset / 2));
			[strongSelf.historySpinner startAnimating];
		});
}

- (void)hideHistorySpinner {
	[self.historySpinner stopAnimating];
	[self.historySpinner removeFromSuperview];
	self.historySpinner = nil;
}

NSString *const TGChatScrollPositionsKey = @"TGChatScrollPositions";
static const NSUInteger kChatPositionsLimit = 64;

static NSDictionary *TGStoredChatPosition(int64_t chatId, int64_t threadId) {
	NSDictionary *all = [[NSUserDefaults standardUserDefaults]
		dictionaryForKey:[TGAccountManager defaultsKey:TGChatScrollPositionsKey]];
	id entry = all[TGChatPositionKey(chatId, threadId)];
	return [entry isKindOfClass:NSDictionary.class] ? entry : nil;
}

static void TGRememberChatPosition(int64_t chatId, int64_t threadId, int64_t messageId, CGFloat delta) {
	NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
	NSDictionary *known = [defaults dictionaryForKey:[TGAccountManager defaultsKey:TGChatScrollPositionsKey]];
	NSString *key = TGChatPositionKey(chatId, threadId);
	NSDictionary *entry = [known[key] isKindOfClass:NSDictionary.class] ? known[key] : nil;

	if (messageId == 0) {
		if (!entry)
			return;
	} else if ([entry[@"m"] longLongValue] == messageId &&
		fabs([entry[@"d"] floatValue] - (float)delta) < 1.0f) {
		return;
	}

	NSMutableDictionary *all = known ? [known mutableCopy] : [NSMutableDictionary dictionary];
	if (messageId == 0) {
		[all removeObjectForKey:key];
	} else {
		all[key] = @{@"m" : @(messageId),
			@"d" : @((float)delta),
			@"t" : @([NSDate timeIntervalSinceReferenceDate])};
	}

	while (all.count > kChatPositionsLimit) {
		NSString *oldest = nil;
		NSTimeInterval when = 0;
		for (NSString *each in all) {
			NSTimeInterval stamp = [all[each][@"t"] doubleValue];
			if (!oldest || stamp < when) {
				oldest = each;
				when = stamp;
			}
		}
		if (!oldest)
			break;
		[all removeObjectForKey:oldest];
	}

	[defaults setObject:all forKey:[TGAccountManager defaultsKey:TGChatScrollPositionsKey]];
	[defaults synchronize];
}

+ (NSDictionary *)forgetStoredScrollPositions {
	NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
	NSString *key = [TGAccountManager defaultsKey:TGChatScrollPositionsKey];
	NSDictionary *removed = [defaults dictionaryForKey:key];
	[defaults removeObjectForKey:key];
	[defaults synchronize];
	return removed;
}

- (void)resolveOpenAnchor {
	if (self.unreadOnOpenKnown)
		return;
	self.unreadOnOpenKnown = YES;
	self.cachedUnreadRow = NSNotFound;
	self.cachedUnreadKey = nil;

	self.unreadOnOpen = [TGChatService unreadCountInChat:self.chatId];
	self.lastReadInboxOnOpen = [TGMessageService lastReadIncomingMessageInChat:self.chatId];

	if (self.unreadOnOpen == 0 && self.directMessagesTopicId == 0 &&
		[TGChatService isChatMarkedAsUnread:self.chatId])
		[TGChatService setChat:self.chatId markedAsUnread:NO completion:nil];

	NSDictionary *stored = TGStoredChatPosition(self.chatId, self.threadId);
	int64_t remembered = [stored[@"m"] longLongValue];
	TGChatOpenAnchorKind kind = TGChatOpenAnchorKindFor(self.focusMessageId != 0 || self.threadId != 0,
		self.unreadOnOpen, remembered != 0);
	if (kind == TGChatOpenAnchorUnread) {
		NSInteger newer = self.unreadOnOpen + kUnreadSlack;
		if (newer > kHistoryPageLimit - kUnreadContextRows)
			newer = kHistoryPageLimit - kUnreadContextRows;
		self.openAnchorFetchId = self.lastReadInboxOnOpen;
		self.openAnchorNewerWanted = newer;
		self.openAnchorIsUnread = YES;
		return;
	}
	if (kind != TGChatOpenAnchorRemembered)
		return;
	self.openAnchorFetchId = remembered;
	self.openAnchorRestoreId = remembered;
	self.openAnchorRestoreDelta = (CGFloat)[stored[@"d"] floatValue];
	self.openAnchorNewerWanted = kRestoreContextRows;
}

- (BOOL)historyStraddlesOpenAnchor:(NSArray *)messages {
	if (self.openAnchorFetchId == 0 || self.initialPlacementDone)
		return YES;
	BOOL atOrUnder = NO, over = NO;
	for (TGMessagePresentation *m in messages) {
		if (![m.messageId isKindOfClass:NSNumber.class])
			continue;
		if (m.message.identifier > self.openAnchorFetchId)
			over = YES;
		else
			atOrUnder = YES;
		if (atOrUnder && over)
			return YES;
	}
	return NO;
}

- (int64_t)topVisibleMessageIdWithDelta:(CGFloat *)delta {
	if (delta)
		*delta = 0;
	if (!self.table || ![self displayRowCount])
		return 0;

	CGFloat top = self.table.contentOffset.y + self.table.contentInset.top;
	NSIndexPath *path = [self.table indexPathForRowAtPoint:CGPointMake(0, top + 1)];
	if (!path)
		path = [[self.table indexPathsForVisibleRows] firstObject];
	if (!path)
		return 0;

	TGMessagePresentation *m = [self messageAtRow:path.row];
	if (![m.messageId isKindOfClass:NSNumber.class])
		return 0;
	if (delta)
		*delta = top - [self.table rectForRowAtIndexPath:path].origin.y;
	return m.message.identifier;
}

- (BOOL)placeRow:(NSInteger)row atTopWithDelta:(CGFloat)delta {
	if (row == NSNotFound || row < 0 || row >= [self displayRowCount])
		return NO;

	CGRect rect = [self.table rectForRowAtIndexPath:
			[NSIndexPath indexPathForRow:row inSection:0]];
	CGFloat lowest = self.table.contentSize.height + self.table.contentInset.bottom -
		self.table.bounds.size.height;
	CGFloat highest = -self.table.contentInset.top;
	CGFloat y = rect.origin.y + delta - self.table.contentInset.top;
	if (y > lowest)
		y = lowest;
	if (y < highest)
		y = highest;
	[self.table setContentOffset:CGPointMake(0, y) animated:NO];
	return YES;
}

- (NSInteger)rowAtOrAfterMessageId:(int64_t)messageId {
	NSInteger count = [self displayRowCount];
	for (NSInteger i = 0; i < count; i++) {
		TGMessagePresentation *m = [self messageAtRow:i];
		if ([m.messageId isKindOfClass:NSNumber.class] &&
			m.message.identifier >= messageId)
			return i;
	}
	return NSNotFound;
}

- (void)readWhatIsOnScreenSoon {
	__weak typeof(self) weakSelf = self;
	dispatch_async(dispatch_get_main_queue(), ^{
		[weakSelf markVisibleMessagesRead];
	});
}

- (void)placeOpenAnchorFinal:(BOOL)final {
	if (self.focusMessageId != 0) {
		[self scrollToBottomAnimated:NO];
		if (final)
			self.initialPlacementDone = YES;
		return;
	}

	BOOL anchored = (self.openAnchorFetchId != 0 || self.openAnchorIsUnread);
	if (anchored) {
		NSInteger row = self.openAnchorIsUnread
			? [self unreadDividerRow]
			: [self rowAtOrAfterMessageId:self.openAnchorRestoreId];
		CGFloat delta = self.openAnchorIsUnread ? 0 : self.openAnchorRestoreDelta;
		if ([self placeRow:row atTopWithDelta:delta]) {
			self.initialPlacementDone = YES;
			self.openAnchorFetchId = 0;
			self.anchorToBottom = NO;
			self.openedOnAnAnchor = YES;
			[self updateScrollDownButton];
			[self readWhatIsOnScreenSoon];
			return;
		}
		if (!final)
			return;
		self.openAnchorFetchId = 0;
	}

	self.initialPlacementDone = YES;
	self.openedOnAnAnchor = anchored;
	[self scrollToBottomAnimated:NO];
	[self readWhatIsOnScreenSoon];
}

- (void)settleScrollFinal:(BOOL)final
			   keepingTop:(int64_t)keepId
					delta:(CGFloat)keepDelta
				 atBottom:(BOOL)wasAtBottom {
	if (!self.initialPlacementDone) {
		[self placeOpenAnchorFinal:final];
		return;
	}
	if (wasAtBottom || keepId == 0 ||
		![self placeRow:[self rowAtOrAfterMessageId:keepId] atTopWithDelta:keepDelta])
		[self scrollToBottomAnimated:NO];
	[self updateScrollDownButton];
}

- (void)rememberScrollPosition {
	if (self.chatSearchBar || self.messagesBeforeSearch || self.messagesBeforePinnedList)
		return;
	if (![self displayRowCount] || [self historyIsAtBottom]) {
		TGRememberChatPosition(self.chatId, self.threadId, 0, 0);
		return;
	}
	CGFloat delta = 0;
	int64_t top = [self topVisibleMessageIdWithDelta:&delta];
	TGRememberChatPosition(self.chatId, self.threadId, top, delta);
}

- (void)reloadForChatIdentityChangedTo:(int64_t)newChatId {
	self.chatId = newChatId;
	self.messages = @[];
	self.openAnchorFetchId = 0;
	self.openAnchorRestoreId = 0;
	self.openAnchorNewerWanted = 0;
	self.openAnchorIsUnread = NO;
	self.unreadOnOpen = 0;
	self.cachedUnreadKey = nil;
	self.cachedUnreadRow = NSNotFound;
	self.pendingPartialHistory = nil;
	[self reload];
}

- (void)reload {
	int64_t requestedChatId = self.chatId;
	__weak typeof(self) weakSelf = self;
	self.localHistoryShown = NO;
	self.networkHistoryShown = NO;
	self.olderHistoryExhausted = NO;
	self.olderHistoryPending = NO;
	if (self.messages.count != 0) {
		[self reloadFromNetwork];
		return;
	}

	TGChatHistoryCache *historyCache = [TGChatHistoryCache shared];
	NSArray *remembered = [historyCache messagesForChat:self.chatId thread:self.threadId];
	if (remembered.count && self.openAnchorFetchId != 0 &&
		![self history:remembered holdsMessageId:self.openAnchorFetchId])
		remembered = nil;
	if (remembered.count) {
		TGMarkOpenStage([NSString stringWithFormat:@"%lu messages from the last visit",
			(unsigned long)remembered.count]);
		[self applyHistory:remembered final:NO partial:NO];
	}

	[self showHistorySpinnerAfterGrace];

	if (self.savedTopicId != 0 || self.directMessagesTopicId != 0) {
		[self reloadFromNetwork];
		return;
	}

	void (^onLocalHistory)(NSArray *) = ^(NSArray *messages) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf || strongSelf.chatId != requestedChatId ||
			!messages.count || strongSelf.networkHistoryShown ||
			![strongSelf historyStraddlesOpenAnchor:messages])
			return;
		strongSelf.localHistoryShown = YES;
		TGMarkOpenStage([NSString stringWithFormat:@"%lu cached messages drawn",
			(unsigned long)messages.count]);
		[strongSelf applyHistory:messages final:NO partial:NO];
	};

	void (^onPrefetched)(NSArray *) = ^(NSArray *messages) {
		TGMarkOpenStage(@"prefetched local history attached");
		onLocalHistory(messages);
	};
	BOOL attachedToPrefetch = self.threadId == 0 &&
		[TGMessageService attachToPrefetchedHistoryForChat:self.chatId
								   aroundMessage:self.openAnchorFetchId
										   newer:self.openAnchorNewerWanted
										   limit:kHistoryPageLimit
									  completion:onPrefetched];
	if (attachedToPrefetch) {
		[self reloadFromNetwork];
		return;
	}

	void (^partial)(NSArray *) = ^(NSArray *messages) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf || strongSelf.chatId != requestedChatId ||
			!messages.count || strongSelf.networkHistoryShown ||
			messages.count <= strongSelf.messages.count ||
			![strongSelf historyStraddlesOpenAnchor:messages])
			return;
		[strongSelf schedulePartialHistory:messages];
	};

	[TGMessageService historyForChat:self.chatId
							   thread:self.threadId
						aroundMessage:self.openAnchorFetchId
								newer:self.openAnchorNewerWanted
								limit:kHistoryPageLimit
							onlyLocal:YES
							 progress:partial
						   completion:onLocalHistory];
	[self reloadFromNetwork];
}

- (void)schedulePartialHistory:(NSArray *)messages {
	self.pendingPartialHistory = messages;
	if (self.partialHistoryScheduled)
		return;
	self.partialHistoryScheduled = YES;
	__weak typeof(self) weakSelf = self;
	dispatch_async(dispatch_get_main_queue(), ^{
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.partialHistoryScheduled = NO;
		NSArray *latest = strongSelf.pendingPartialHistory;
		strongSelf.pendingPartialHistory = nil;
		if (!latest.count || strongSelf.networkHistoryShown ||
			latest.count <= strongSelf.messages.count)
			return;
		strongSelf.localHistoryShown = YES;
		TGMarkOpenStage([NSString stringWithFormat:@"%lu of the cached messages drawn",
			(unsigned long)latest.count]);
		[strongSelf applyHistory:latest final:NO partial:YES];
	});
}

- (void)reloadFromNetwork {
	int64_t requestedChatId = self.chatId;
	__weak typeof(self) weakSelf = self;

	if (self.savedTopicId != 0) {
		[TGMessageService historyForSavedTopic:self.savedTopicId
										  limit:kHistoryPageLimit
									 completion:^(NSArray *messages) {
										 TGChatViewController *strongSelf = weakSelf;
										 if (!strongSelf || strongSelf.chatId != requestedChatId)
											 return;
										 if (!messages) {
											 [strongSelf hideHistorySpinner];
											 return;
										 }
										 strongSelf.networkHistoryShown = YES;
										 [strongSelf applyHistory:messages final:YES partial:NO];
									 }];
		return;
	}

	if (self.directMessagesTopicId != 0) {
		[TGMessageService historyForDirectMessagesTopic:self.directMessagesTopicId
									   inChat:self.chatId
										limit:kHistoryPageLimit
								   completion:^(NSArray *messages) {
									   TGChatViewController *strongSelf = weakSelf;
									   if (!strongSelf || strongSelf.chatId != requestedChatId)
										   return;
									   if (!messages) {
										   [strongSelf hideHistorySpinner];
										   return;
									   }
									   strongSelf.networkHistoryShown = YES;
									   [strongSelf applyHistory:messages final:YES partial:NO];
								   }];
		return;
	}

	[TGMessageService historyForChat:self.chatId
							   thread:self.threadId
						aroundMessage:self.openAnchorFetchId
								newer:self.openAnchorNewerWanted
								limit:kHistoryPageLimit
							onlyLocal:NO
							 progress:nil completion:^(NSArray *messages) {
								 TGChatViewController *strongSelf = weakSelf;
								 if (!strongSelf || strongSelf.chatId != requestedChatId)
									 return;
								 if (!messages) {
									 [strongSelf hideHistorySpinner];
									 return;
								 }
								 if (strongSelf.localHistoryShown && messages.count < strongSelf.messages.count)
									 return;
								 strongSelf.networkHistoryShown = YES;
								 TGMarkOpenStage([NSString stringWithFormat:@"%lu messages from TDLib",
									 (unsigned long)messages.count]);
								 [strongSelf applyHistory:messages final:YES partial:NO];
							 }];
}

- (void)refreshCommentThreadStateIfStale {
	if (!self.messages.count)
		return;
	BOOL isChannel = NO;
	for (TGMessagePresentation *m in self.messages) {
		if (m.message.isChannelPost) {
			isChannel = YES;
			break;
		}
	}
	if (!isChannel)
		return;
	[self reloadFromNetwork];
}

- (BOOL)history:(NSArray *)messages holdsMessageId:(int64_t)messageId {
	for (TGMessagePresentation *m in messages)
		if (m.message.identifier == messageId)
			return YES;
	return NO;
}

- (void)applyHistory:(NSArray *)messages final:(BOOL)final partial:(BOOL)partial {
	messages = TGMessagesWithChatUpgradeMarkersRemoved(messages);
	NSTimeInterval startedAt = TGPerfLogging()
		? [NSDate timeIntervalSinceReferenceDate]
		: 0;
	CGFloat keepDelta = 0;
	BOOL keepBottom = ![self displayRowCount] || [self historyIsAtBottom];
	int64_t keepTop = [self topVisibleMessageIdWithDelta:&keepDelta];
	BOOL changed = messages.count == 0 || ![messages isEqualToArray:self.messages];
	if (messages.count)
		[self hideHistorySpinner];
	self.messages = messages;
	if (changed) {
		[self warmMinithumbnailsFor:messages];
		[self.reactionChipsRequested removeAllObjects];
		[self.reactionChips removeAllObjects];
		[self.chipsRowSizes removeAllObjects];
		[self.viewCounts removeAllObjects];
	}
	for (NSNumber *key in [self.sendStates allKeys]) {
		if ([self.sendStates[key] isEqualToString:@"sent"])
			continue;
		[self.sendStates removeObjectForKey:key];
		[self.sendStatesRequested removeObject:key];
	}
	self.anchorToBottom = (self.openAnchorFetchId == 0 && !self.openAnchorIsUnread &&
		self.openAnchorRestoreId == 0);
	__weak typeof(self) weakSelf = self;
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(6.0 * NSEC_PER_SEC)),
		dispatch_get_main_queue(), ^{ weakSelf.anchorToBottom = NO; });
	if (changed) {
		[self.table reloadData];
		[self updateShortContentInset];
		if (!self.liveLocationMessageId) {
			int64_t ownActiveLiveLocationMessageId = TGOwnActiveLiveLocationMessageId(messages,
				[NSDate timeIntervalSinceReferenceDate]);
			if (ownActiveLiveLocationMessageId)
				self.liveLocationMessageId = ownActiveLiveLocationMessageId;
		}
		[self refreshLiveLocationTimerState];
	}
	if (final && messages.count && ![TGContactsService isSecretChat:self.chatId])
		[[TGChatHistoryCache shared] setMessages:messages
										 forChat:self.chatId
										  thread:self.threadId];
	if (messages.count) {
		TGMarkOpenFrame([NSString stringWithFormat:@"FIRST FRAME with %lu messages",
			(unsigned long)messages.count]);
		if (!partial)
			TGMarkOpenSettledFrame([NSString stringWithFormat:
					@"SETTLED FRAME with %lu messages", (unsigned long)messages.count]);
	}
	if (changed) {
		[self updateEmptyState];
		[self settleScrollFinal:final keepingTop:keepTop delta:keepDelta
					   atBottom:keepBottom];
		[self fetchMissingImages];
		[self resolveUnknownSenders];
		[self resolveUnknownForwardOrigins];
		[self fetchMissingQuotes];
		[self fetchMissingVoiceFiles];
		if (self.selecting)
			[self fetchMissingSelectionPermissions];
	}
	if (startedAt > 0)
		NSLog(@"PERF applyHistory %@ %lu msgs %@ in %.0f ms",
			final ? @"final" : (partial ? @"partial" : @"local"),
			(unsigned long)messages.count, changed ? @"redrawn" : @"unchanged",
			([NSDate timeIntervalSinceReferenceDate] - startedAt) * 1000.0);

	if (self.focusMessageId && final) {
		int64_t wanted = self.focusMessageId;
		self.focusMessageId = 0;
		self.anchorToBottom = NO;
		if (![self scrollToMessageId:wanted])
			[self loadDeeperHistoryAndScrollTo:wanted];
	}
}

static void TGDrawMapPin(CGContextRef ctx, CGPoint tip, CGFloat side) {
	CGFloat headRadius = side * 0.30f;
	CGPoint head = CGPointMake(tip.x, tip.y - side * 0.66f);

	CGContextSaveGState(ctx);
	CGContextSetRGBFillColor(ctx, 0.0f, 0.0f, 0.0f, 0.18f);
	CGContextFillEllipseInRect(ctx, CGRectMake(tip.x - side * 0.26f, tip.y - side * 0.06f, side * 0.52f, side * 0.16f));

	CGContextSetRGBFillColor(ctx, 0.90f, 0.22f, 0.20f, 1.0f);
	CGContextMoveToPoint(ctx, tip.x, tip.y);
	CGContextAddQuadCurveToPoint(ctx, head.x - headRadius * 0.9f, head.y + headRadius * 0.8f,
		head.x - headRadius, head.y);
	CGContextAddArc(ctx, head.x, head.y, headRadius, (CGFloat)M_PI, (CGFloat)(2 * M_PI), 0);
	CGContextAddQuadCurveToPoint(ctx, head.x + headRadius * 0.9f, head.y + headRadius * 0.8f,
		tip.x, tip.y);
	CGContextClosePath(ctx);
	CGContextFillPath(ctx);

	CGContextSetRGBFillColor(ctx, 1.0f, 1.0f, 1.0f, 1.0f);
	CGContextFillEllipseInRect(ctx, CGRectMake(head.x - headRadius * 0.38f, head.y - headRadius * 0.38f, headRadius * 0.76f, headRadius * 0.76f));
	CGContextRestoreGState(ctx);
}

static UIImage *TGMapCardWithPin(UIImage *tile, CGSize points) {
	if (!tile || points.width < 1 || points.height < 1)
		return tile;
	UIImage *card = TGRenderImage(points, YES, 0, ^{
		[tile drawInRect:CGRectMake(0, 0, points.width, points.height)];
		TGDrawMapPin(UIGraphicsGetCurrentContext(),
			CGPointMake(points.width / 2, points.height / 2 + 8), 26.0f);
	});
	return card ?: tile;
}

- (UIImage *)mapCardForLatitude:(double)lat longitude:(double)lon {
	CGSize size = CGSizeMake(kMessageLayoutMapCardW, kMessageLayoutMapCardH);
	UIImage *card = TGRenderImage(size, YES, 0, ^{
		CGContextRef ctx = UIGraphicsGetCurrentContext();

		CGContextSetRGBFillColor(ctx, 0.90f, 0.91f, 0.87f, 1.0f);
		CGContextFillRect(ctx, CGRectMake(0, 0, size.width, size.height));

		CGContextSetRGBStrokeColor(ctx, 1.0f, 1.0f, 1.0f, 1.0f);
		CGContextSetLineWidth(ctx, 6);
		double seed = fabs(lat * 1000 + lon * 1000);
		for (NSInteger i = 0; i < 3; i++) {
			double y = 20 + fmod(seed * (i + 3), 90);
			CGContextMoveToPoint(ctx, 0, y);
			CGContextAddLineToPoint(ctx, size.width, y - 12 + fmod(seed * (i + 1), 24));
			CGContextStrokePath(ctx);

			double x = 20 + fmod(seed * (i + 5), 180);
			CGContextMoveToPoint(ctx, x, 0);
			CGContextAddLineToPoint(ctx, x - 10 + fmod(seed * (i + 2), 20), size.height);
			CGContextStrokePath(ctx);
		}

		CGContextSetRGBFillColor(ctx, 0.78f, 0.86f, 0.74f, 1.0f);
		CGContextFillEllipseInRect(ctx, CGRectMake(fmod(seed, 120), fmod(seed, 60), 70, 44));

		TGDrawMapPin(ctx, CGPointMake(size.width / 2, size.height / 2 + 8), 26.0f);

		NSString *coords = [NSString stringWithFormat:@"%.4f, %.4f", lat, lon];
		CGContextSetRGBFillColor(ctx, 0.25f, 0.27f, 0.24f, 1.0f);
		[coords drawAtPoint:CGPointMake(8, size.height - 18)
				   withFont:[UIFont systemFontOfSize:12]];
	});
	return card;
}

- (BOOL)messageCarriesMapCard:(TGMessagePresentation *)m {
	return m.location != nil;
}

- (UIImage *)mapCardFor:(TGMessagePresentation *)m {
	if (![self messageCarriesMapCard:m])
		return nil;
	NSNumber *key = [m.messageId isKindOfClass:NSNumber.class] ? m.messageId : nil;
	UIImage *card = key ? self.maps[key] : nil;
	if (card)
		return card;
	card = [self mapCardForLatitude:m.location.latitude
						  longitude:m.location.longitude];
	if (key && card)
		self.maps[key] = card;
	if (key)
		[self fetchMapTileFor:m key:key];
	return card;
}

- (void)invalidateMapCacheForMessage:(TGMessagePresentation *)message {
	if (![message.message.content.typeName isEqualToString:@"messageLiveLocation"])
		return;
	NSNumber *key = [message.messageId isKindOfClass:NSNumber.class] ? message.messageId : nil;
	if (!key)
		return;
	[self.maps removeObjectForKey:key];
	[self.mapTilesRequested removeObject:key];
}

- (void)invalidateLinkPreviewForMessage:(TGMessagePresentation *)message {
	NSNumber *key = [message.messageId isKindOfClass:NSNumber.class] ? message.messageId : nil;
	if (!key)
		return;
	[self.linkPreviews removeObjectForKey:key];
	[self.linkPreviewsRequested removeObject:key];
}

- (void)fetchMapTileFor:(TGMessagePresentation *)m key:(NSNumber *)key {
	if (!self.mapTilesRequested)
		self.mapTilesRequested = [NSMutableSet set];
	if ([self.mapTilesRequested containsObject:key])
		return;
	[self.mapTilesRequested addObject:key];

	__weak typeof(self) weakSelf = self;
	[TGMessageService mapThumbnailForLatitude:m.location.latitude
						  longitude:m.location.longitude
							   zoom:16
							  width:(NSInteger)kMessageLayoutMapCardW
							 height:(NSInteger)kMessageLayoutMapCardH
							  scale:1
							 inChat:self.chatId
						 completion:^(TDFile *file, TDError *error) {
							 TGChatViewController *strongSelf = weakSelf;
							 if (!strongSelf || error)
								 return;
							 [TGFileDownloadService downloadFile:file.identifier completion:^(NSString *path) {
								 if (!path.length)
									 return;
								 CGFloat cardPixels = MAX(kMessageLayoutMapCardW, kMessageLayoutMapCardH) * [UIScreen mainScreen].scale;
								 dispatch_async(TGImageDecodeQueue(), ^{
									 UIImage *tile = TGDecodeThumbnail(path, cardPixels);
									 if (!tile)
										 return;
									 UIImage *pinned = TGImageDrawnAtPointSize(tile, CGSizeMake(kMessageLayoutMapCardW, kMessageLayoutMapCardH));
									 UIImage *card = TGMapCardWithPin(pinned, CGSizeMake(kMessageLayoutMapCardW, kMessageLayoutMapCardH));
									 dispatch_async(dispatch_get_main_queue(), ^{
										 TGChatViewController *innerSelf = weakSelf;
										 if (!innerSelf)
											 return;
										 innerSelf.maps[key] = card;
										 [innerSelf setNeedsTableReload];
									 });
								 });
							 }];
						 }];
}

- (void)setNeedsTableReload {
	if (self.tableReloadPending)
		return;
	self.tableReloadPending = YES;
	__weak typeof(self) weakSelf = self;
	dispatch_async(dispatch_get_main_queue(), ^{
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.tableReloadPending = NO;
		BOOL anchor = strongSelf.pendingReloadAnchors;
		strongSelf.pendingReloadAnchors = NO;
		BOOL follow = strongSelf.pendingReloadFollows;
		BOOL button = strongSelf.pendingScrollButtonUpdate;
		strongSelf.pendingReloadFollows = NO;
		strongSelf.pendingScrollButtonUpdate = NO;
		[strongSelf.table reloadData];
		if (follow)
			[strongSelf scrollToBottomAnimated:YES];
		else if (anchor && strongSelf.anchorToBottom)
			[strongSelf scrollToBottomAnimated:NO];
		if (button && !follow)
			[strongSelf updateScrollDownButton];
	});
}

- (void)setNeedsTableReloadKeepingBottom {
	self.pendingReloadAnchors = YES;
	[self setNeedsTableReload];
}

- (void)setNeedsTableReloadFollowingBottom:(BOOL)follow {
	if (follow)
		self.pendingReloadFollows = YES;
	else
		self.pendingScrollButtonUpdate = YES;
	[self setNeedsTableReload];
}

- (void)setNeedsFetchMissingImages {
	if (self.fetchImagesPending)
		return;
	self.fetchImagesPending = YES;
	__weak typeof(self) weakSelf = self;
	dispatch_async(dispatch_get_main_queue(), ^{
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.fetchImagesPending = NO;
		[strongSelf fetchMissingImages];
	});
}

- (void)resolveUnknownSenders {
	__weak typeof(self) weakSelf = self;
	NSMutableSet *wanted = [NSMutableSet set];
	for (TGMessagePresentation *m in self.messages) {
		int64_t sender = TGMessageSenderUserId(m);
		if (sender != 0 && ![TGContactsService nameForUserId:sender])
			[wanted addObject:@(sender)];

		int64_t viaBotId = m.message.viaBotUserId;
		if (viaBotId != 0 && ![TGContactsService usernameForUserId:viaBotId])
			[wanted addObject:@(viaBotId)];
	}

	for (NSNumber *uid in wanted) {
		[TGContactsService ensureUserName:uid.longLongValue completion:^{
			[weakSelf tg_invalidateLayoutForSenderNameArrived:uid.longLongValue];
			[weakSelf setNeedsTableReload];
		}];
	}
}

- (void)resolveUnknownForwardOrigins {
	__weak typeof(self) weakSelf = self;
	NSMutableSet *wanted = [NSMutableSet set];
	for (TGMessagePresentation *m in self.messages) {
		int64_t forwardChatId = m.forwardChatId;
		if (forwardChatId != 0 && ![TGChatService cachedTitleForChatId:forwardChatId].length)
			[wanted addObject:@(forwardChatId)];
	}

	for (NSNumber *originChatId in wanted) {
		[TGChatService titleForChatId:originChatId.longLongValue completion:^(NSString *title, TDError *error) {
			TGChatViewController *strongSelf = weakSelf;
			if (!strongSelf || !title.length)
				return;
			for (TGMessagePresentation *m in strongSelf.messages) {
				if (m.forwardChatId != originChatId.longLongValue)
					continue;
				NSNumber *messageId = [m.messageId isKindOfClass:NSNumber.class] ? m.messageId : nil;
				if (messageId)
					[strongSelf tg_invalidateLayoutForMessageId:messageId.longLongValue];
			}
			[strongSelf setNeedsTableReload];
		}];
	}
}

- (void)fetchMissingQuotes {
	__weak typeof(self) weakSelf = self;
	for (TGMessagePresentation *m in self.messages) {
		NSNumber *replyId = m.replyId;
		if (replyId && !(m.replyText.length || self.quotes[replyId] ||
				[self.quotesRequested containsObject:replyId])) {
			[self.quotesRequested addObject:replyId];

			int64_t replyChatId = m.replyChatId;
			if (!replyChatId)
				replyChatId = self.chatId;

			[TGMessageService messageWithId:replyId.longLongValue
									  inChat:replyChatId
								  completion:^(TGMessagePresentation *presented) {
									  NSDictionary *original = presented.flat;
									  TGChatViewController *strongSelf = weakSelf;
									  if (!strongSelf)
										  return;
									  if (!original) {
										  [strongSelf.quotesMissing addObject:replyId];
										  [strongSelf tg_invalidateLayoutForRepliesToMessageId:replyId.longLongValue];
										  [strongSelf.table reloadData];
										  return;
									  }
									  strongSelf.quotes[replyId] = original;
									  [strongSelf tg_invalidateLayoutForRepliesToMessageId:replyId.longLongValue];
									  [strongSelf setNeedsTableReload];
									  [strongSelf setNeedsFetchMissingImages];
								  }];
		}

		NSNumber *pinnedId = TGMessagePinnedTargetId(m);
		if (!pinnedId || ![pinnedId longLongValue] || self.quotes[pinnedId] ||
				[self.quotesRequested containsObject:pinnedId])
			continue;
		[self.quotesRequested addObject:pinnedId];

		[TGMessageService messageWithId:pinnedId.longLongValue
								  inChat:self.chatId
							  completion:^(TGMessagePresentation *presented) {
								  NSDictionary *original = presented.flat;
								  TGChatViewController *strongSelf = weakSelf;
								  if (!strongSelf)
									  return;
								  if (!original) {
									  [strongSelf.quotesMissing addObject:pinnedId];
									  [strongSelf tg_invalidateLayoutForRepliesToMessageId:pinnedId.longLongValue];
									  [strongSelf.table reloadData];
									  return;
								  }
								  strongSelf.quotes[pinnedId] = original;
								  [strongSelf tg_invalidateLayoutForRepliesToMessageId:pinnedId.longLongValue];
								  [strongSelf setNeedsTableReload];
							  }];
	}
}

- (void)fetchMissingVoiceFiles {
	__weak typeof(self) weakSelf = self;
	for (TGMessagePresentation *m in self.messages) {
		if (![m.kind isEqualToString:@"messageVoiceNote"])
			continue;
		NSNumber *docId = [TGMessageMedia mediaOf:m.message].fileId;
		if (!docId)
			continue;
		NSDictionary *state = [self fileStateFor:m];
		if ([state[@"local"] boolValue] || [state[@"active"] boolValue])
			continue;
		if ([self.voiceFilesRequested containsObject:docId])
			continue;
		[self.voiceFilesRequested addObject:docId];

		[TGFileDownloadService downloadFile:docId.longLongValue completion:^(NSString *path) {
			TGChatViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			[strongSelf.voiceFilesRequested removeObject:docId];
			NSNumber *messageId = [m.messageId isKindOfClass:NSNumber.class] ? m.messageId : nil;
			if (path.length && messageId)
				[strongSelf tg_invalidateLayoutForMessageId:messageId.longLongValue];
			[strongSelf setNeedsTableReload];
		}];
	}
}

- (void)interactionInfoChanged:(TGMessageInteractionInfoDidChangePayload *)payload {
	if (payload.chatId != self.chatId)
		return;
	NSNumber *messageId = @(payload.messageId);
	if (!messageId.longLongValue)
		return;

	NSArray *chips = payload.chips;
	self.reactionChips[messageId] = chips;
	[self.reactionChipsRequested removeObject:messageId];
	[self.chipsRowSizes removeObjectForKey:messageId];

	if (payload.views > 0)
		self.viewCounts[messageId] = @(payload.views);

	[self tg_invalidateLayoutForMessageId:messageId.longLongValue];
	[self setNeedsTableReload];
}

- (void)customReactionEmojiResolved {
	[self.reactionChipsRequested removeAllObjects];
	[self.chipsRowSizes removeAllObjects];
	for (TGMessagePresentation *m in self.messages) {
		NSNumber *messageId = [m.messageId isKindOfClass:NSNumber.class] ? m.messageId : nil;
		if (!messageId)
			continue;
		BOOL hasChips = self.reactionChips[messageId] || m.reactionChips.count;
		if (hasChips)
			[self tg_invalidateLayoutForMessageId:messageId.longLongValue];
	}
	[self setNeedsTableReload];
}

- (void)fetchMissingReactionChips {
	__weak typeof(self) weakSelf = self;
	for (TGMessagePresentation *m in self.messages) {
		NSNumber *messageId = [m.messageId isKindOfClass:NSNumber.class] ? m.messageId : nil;
		if (!messageId || !m.reactions.length)
			continue;
		if (m.reactionChips.count)
			continue;
		if (self.reactionChips[messageId] ||
			[self.reactionChipsRequested containsObject:messageId])
			continue;
		[self.reactionChipsRequested addObject:messageId];

		[TGMessageService reactionChipsForMessage:messageId.longLongValue
											inChat:self.chatId
										completion:^(NSArray *chips) {
											TGChatViewController *strongSelf = weakSelf;
											if (!strongSelf || !chips.count)
												return;
											strongSelf.reactionChips[messageId] = chips;
											[strongSelf.chipsRowSizes removeObjectForKey:messageId];
											[strongSelf tg_invalidateLayoutForMessageId:messageId.longLongValue];
											[strongSelf setNeedsTableReload];
										}];
	}
}

- (void)savedMessagesTagLabelsChanged {
	NSMutableArray *affected = [NSMutableArray array];
	for (TGMessagePresentation *m in self.messages) {
		NSNumber *messageId = [m.messageId isKindOfClass:NSNumber.class] ? m.messageId : nil;
		if (messageId && self.reactionChips[messageId])
			[affected addObject:messageId];
	}
	[self.reactionChips removeObjectsForKeys:affected];
	[self.chipsRowSizes removeObjectsForKeys:affected];
	[self.reactionChipsRequested removeAllObjects];
	for (NSNumber *messageId in affected)
		[self tg_invalidateLayoutForMessageId:messageId.longLongValue];
	[self fetchMissingReactionChips];
	[self setNeedsTableReload];
}

- (void)fetchMissingLinkPreviews {
	if (![TGPreferences secretChatLinkPreviewsEnabled] &&
		[TGContactsService isSecretChat:self.chatId])
		return;
	__weak typeof(self) weakSelf = self;
	for (TGMessagePresentation *m in self.messages) {
		NSNumber *messageId = [m.messageId isKindOfClass:NSNumber.class] ? m.messageId : nil;
		if (!messageId || m.isService)
			continue;
		if (![m.message.content.typeName isEqualToString:@"messageText"])
			continue;
		NSString *text = m.text;
		if (!TGLinkPreviewFetchCandidateText(text))
			continue;
		NSDictionary *linkPreviewOptions = m.linkPreviewOptions;
		if (TGLinkPreviewOptionsAreDisabled(linkPreviewOptions))
			continue;
		if (self.linkPreviews[messageId] ||
			[self.linkPreviewsRequested containsObject:messageId])
			continue;
		[self.linkPreviewsRequested addObject:messageId];

		NSDictionary *optionValues = TGLinkPreviewOptionValuesFromMessage(linkPreviewOptions);
		TDLinkPreviewOptions *previewOptions = [TGClient linkPreviewOptionsDisabled:NO
																		 url:optionValues[TGLinkPreviewOptionURL]
															 forceSmallMedia:[optionValues[TGLinkPreviewOptionForceSmallMedia] boolValue]
															 forceLargeMedia:[optionValues[TGLinkPreviewOptionForceLargeMedia] boolValue]
															   showAboveText:[optionValues[TGLinkPreviewOptionShowAboveText] boolValue]];

		TDFormattedText *formatted = [[TDFormattedText alloc] initWithText:text entities:@[]];
		[TGWebLinkService linkPreviewWithText:formatted linkPreviewOptions:previewOptions completion:^(TDLinkPreview *result, TDError *error) {
			TGChatViewController *strongSelf = weakSelf;
			if (!strongSelf || error != nil)
				return;
			TGLinkPreviewPresentation *preview = [TGLinkPreviewPresentation presentationWithLinkPreview:result];
			if (!preview.url.length)
				return;
			strongSelf.linkPreviews[messageId] = preview;
			NSNumber *photo = preview.photoFileId;
			if (photo && photo.integerValue != 0 &&
				!strongSelf.images[photo] && ![strongSelf.imagesRequested containsObject:photo]) {
				[strongSelf.imagesRequested addObject:photo];
				CGFloat limit = [strongSelf pictureDecodeLimit];
				[TGFileDownloadService downloadFile:photo.integerValue completion:^(NSString *path) {
					TGChatViewController *innerSelf = weakSelf;
					if (!path.length) {
						[innerSelf.imagesRequested removeObject:photo];
						return;
					}
					dispatch_async(TGImageDecodeQueue(), ^{
						UIImage *image = TGDecodeThumbnail(path, limit);
						dispatch_async(dispatch_get_main_queue(), ^{
							TGChatViewController *inner = weakSelf;
							if (!inner)
								return;
							if (!image) {
								[inner.imagesRequested removeObject:photo];
								return;
							}
							[inner storeImage:image forFile:photo];
							[inner tg_invalidateLayoutForMessageId:messageId.longLongValue];
							[inner setNeedsTableReload];
						});
					});
				}];
			}
			[strongSelf tg_invalidateLayoutForMessageId:messageId.longLongValue];
			[strongSelf setNeedsTableReload];
		}];
	}
}

- (TGLinkPreviewPresentation *)richPreviewFor:(TGMessagePresentation *)m {
	NSNumber *coverFileId = m.richCoverFileId;
	NSString *subtitle = m.richSubtitle;
	NSString *snippet = m.richSnippet;
	int64_t messageId = m.message.identifier;
	return [[TGLinkPreviewPresentation alloc]
		initWithURL:[NSString stringWithFormat:@"tg-rich-message:%lld", messageId]
		 displayUrl:nil
		   siteName:m.richKicker
			  title:m.richTitle.length ? m.richTitle : TGStr_Attachment_Article()
		   bodyText:subtitle.length ? [NSString stringWithFormat:@"%@\n%@", subtitle, snippet] : snippet
		photoFileId:coverFileId
	 hasInstantView:YES
	  hasLargeMedia:coverFileId != nil
	 showLargeMedia:YES
  showMediaAboveDescription:YES
	 showAboveText:NO];
}

- (TGLinkPreviewPresentation *)previewFor:(TGMessagePresentation *)m {
	if ([m.message.content.typeName isEqualToString:@"messageRichMessage"])
		return [self richPreviewFor:m];
	NSNumber *messageId = [m.messageId isKindOfClass:NSNumber.class] ? m.messageId : nil;
	return messageId ? self.linkPreviews[messageId] : nil;
}

- (void)fetchMissingRichMessageCovers {
	for (TGMessagePresentation *m in self.messages) {
		if (![m.message.content.typeName isEqualToString:@"messageRichMessage"])
			continue;
		NSNumber *photo = m.richCoverFileId;
		if (!photo || photo.integerValue == 0)
			continue;
		if (self.images[photo] || [self.imagesRequested containsObject:photo])
			continue;
		[self.imagesRequested addObject:photo];

		int64_t messageId = m.message.identifier;
		__weak typeof(self) weakSelf = self;
		CGFloat limit = [self pictureDecodeLimit];
		[TGFileDownloadService downloadFile:photo.integerValue completion:^(NSString *path) {
			TGChatViewController *strongSelf = weakSelf;
			if (!path.length) {
				[strongSelf.imagesRequested removeObject:photo];
				return;
			}
			dispatch_async(TGImageDecodeQueue(), ^{
				UIImage *image = TGDecodeThumbnail(path, limit);
				dispatch_async(dispatch_get_main_queue(), ^{
					TGChatViewController *innerSelf = weakSelf;
					if (!innerSelf)
						return;
					if (!image) {
						[innerSelf.imagesRequested removeObject:photo];
						return;
					}
					[innerSelf storeImage:image forFile:photo];
					[innerSelf tg_invalidateLayoutForMessageId:messageId];
					[innerSelf setNeedsTableReload];
				});
			});
		}];
	}
}

- (UIImage *)previewImageFor:(TGLinkPreviewPresentation *)preview {
	NSNumber *photo = preview.photoFileId;
	return photo ? self.images[photo] : nil;
}

- (CGSize)previewSizeFor:(TGMessagePresentation *)m {
	TGLinkPreviewPresentation *preview = [self previewFor:m];
	if (!preview)
		return CGSizeZero;

	return [TGLinkPreviewView sizeForPreview:preview
									   image:[self previewImageFor:preview]
									maxWidth:[self maxBubbleWidthFor:m] - 2 * kMessageLayoutPadH];
}

- (NSArray *)chipsFor:(TGMessagePresentation *)m {
	if (m.isService)
		return nil;
	NSNumber *messageId = [m.messageId isKindOfClass:NSNumber.class] ? m.messageId : nil;
	NSArray *fresher = messageId ? self.reactionChips[messageId] : nil;
	if (fresher)
		return [TGClient resolvedChips:fresher];
	return [TGClient resolvedChips:m.reactionChips];
}

- (CGSize)chipsRowSizeFor:(TGMessagePresentation *)m {
	NSArray *chips = [self chipsFor:m];
	if (!chips.count)
		return CGSizeZero;

	CGFloat maxW = [self maxBubbleWidthFor:m] - 2 * kMessageLayoutPadH;
	CGFloat floorW = [TGReactionChipsView rowHeight] * 2;
	if (maxW < floorW)
		maxW = floorW;

	NSNumber *messageId = [m.messageId isKindOfClass:NSNumber.class] ? m.messageId : nil;
	NSArray *cached = messageId ? self.chipsRowSizes[messageId] : nil;
	if (cached.count == 2 && fabs([cached[0] floatValue] - maxW) < 0.5f)
		return [cached[1] CGSizeValue];

	CGSize size = [TGReactionChipsView sizeForChips:chips width:maxW];
	if (size.width < 1 || size.height < 1)
		return CGSizeZero;
	if (messageId)
		self.chipsRowSizes[messageId] = @[ @(maxW), [NSValue valueWithCGSize:size] ];
	return size;
}

- (void)fetchMissingImages {
	__weak typeof(self) weakSelf = self;
	[self fetchMissingReactionChips];
	[self fetchMissingLinkPreviews];
	[self fetchMissingRichMessageCovers];

	for (TGMessagePresentation *m in self.messages) {
		TGMessageMedia *media = [TGMessageMedia mediaOf:m.message];
		if (!media.isAnimatedSticker)
			continue;
		NSNumber *docId = media.fileId;
		if (!docId || self.lottiePaths[docId])
			continue;
		if ([self.imagesRequested containsObject:docId])
			continue;
		[self.imagesRequested addObject:docId];

		[TGFileDownloadService downloadFile:[docId longLongValue] completion:^(NSString *path) {
			TGChatViewController *strongSelf = weakSelf;
			if (!strongSelf || !path)
				return;
			strongSelf.lottiePaths[docId] = path;
			int64_t messageId = m.message.identifier;
			if (messageId)
				[strongSelf tg_invalidateLayoutForMessageId:messageId];
			[strongSelf setNeedsTableReloadKeepingBottom];
		}];
	}

	self.photoWindow = NSMakeRange(NSNotFound, 0);
	[self fetchVisiblePictures];
}

- (void)updateShortContentInset {
	if (!self.table)
		return;
	UIEdgeInsets insets = self.table.contentInset;
	CGFloat fixed = insets.top - self.shortContentInset;
	CGFloat room = self.table.bounds.size.height - fixed - insets.bottom;
	NSInteger rows = [self displayRowCount];
	if (self.shortContentInset <= 0 && rows * kMessageLayoutSystemPlateHeight > room)
		return;
	CGFloat pad = rows ? room - self.table.contentSize.height : 0;
	if (pad < 0)
		pad = 0;
	if (fabs(pad - self.shortContentInset) < 0.5f)
		return;
	insets.top = fixed + pad;
	self.shortContentInset = pad;
	self.table.contentInset = insets;
	self.table.scrollIndicatorInsets = insets;
}

- (void)scrollToBottomAnimated:(BOOL)animated {
	if (![self displayRowCount])
		return;
	NSIndexPath *last = [NSIndexPath indexPathForRow:[self displayRowCount] - 1
										   inSection:0];
	[self.table scrollToRowAtIndexPath:last
					  atScrollPosition:UITableViewScrollPositionBottom
							  animated:animated];
	[self updateScrollDownButton];
}

static const CGFloat kEmptyPlateWidth = 122.0f;
static const CGFloat kEmptyPlateHeight = 116.0f;

- (void)centreEmptyPlate {
	if (!self.emptyPlate)
		return;
	CGRect history = self.table.frame;
	if (history.size.height < 1)
		return;
	self.emptyPlate.frame = CGRectMake(
		floor((history.size.width - kEmptyPlateWidth) / 2),
		CGRectGetMinY(history) + self.pinnedBannerInset +
			floor((history.size.height - self.pinnedBannerInset -
					   kEmptyPlateHeight) /
				2),
		kEmptyPlateWidth, kEmptyPlateHeight);
}

- (void)updateEmptyState {
	BOOL wanted = (self.messages.count == 0);
	if (!wanted && !self.emptyPlate)
		return;

	if (!self.emptyPlate) {
		self.emptyPlate = [[UIView alloc]
			initWithFrame:
				CGRectMake(0, 0, kEmptyPlateWidth, kEmptyPlateHeight)];
		self.emptyPlate.backgroundColor = TGSystemPlateColour();
		self.emptyPlate.layer.cornerRadius = 10;
		self.emptyPlate.userInteractionEnabled = NO;
		self.emptyPlate.alpha = 0.0f;
		self.emptyPlate.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin |
			UIViewAutoresizingFlexibleRightMargin |
			UIViewAutoresizingFlexibleTopMargin |
			UIViewAutoresizingFlexibleBottomMargin;
		[self.view insertSubview:self.emptyPlate aboveSubview:self.wallpaperView];

		UIImage *glyph = [UIImage imageNamed:@"ConversationIconPlain.png"];
		if (!glyph)
			glyph = [self plainConversationGlyph];
		self.emptyGlyph = [[UIImageView alloc] initWithImage:glyph];
		self.emptyGlyph.frame = CGRectMake(
			floor((kEmptyPlateWidth - glyph.size.width) / 2), 23,
			glyph.size.width, glyph.size.height);
		[self.emptyPlate addSubview:self.emptyGlyph];

		self.emptyLabel = [[UILabel alloc] init];
		self.emptyLabel.numberOfLines = 0;
		self.emptyLabel.lineBreakMode = NSLineBreakByWordWrapping;
		self.emptyLabel.textAlignment = NSTextAlignmentCenter;
		self.emptyLabel.font = [UIFont boldSystemFontOfSize:13];
		self.emptyLabel.textColor = [UIColor whiteColor];
		self.emptyLabel.backgroundColor = [UIColor clearColor];
		self.emptyLabel.userInteractionEnabled = NO;
		[self.emptyPlate addSubview:self.emptyLabel];
	}

	self.emptyLabel.text = self.chatSearchBar
		? TGStr_Conversation_SearchNoResults()
		: TGStr_Conversation_EmptyPlaceholder();
	CGSize fits = [self.emptyLabel sizeThatFits:CGSizeMake(110, 1000)];
	self.emptyLabel.frame = CGRectMake(floor((kEmptyPlateWidth - fits.width) / 2),
		kEmptyPlateHeight - fits.height - 8,
		fits.width, fits.height);
	[self centreEmptyPlate];

	BOOL shown = (!self.emptyPlate.hidden && self.emptyPlate.alpha > 0.01f);
	if (wanted == shown)
		return;
	if (wanted) {
		self.emptyPlate.hidden = NO;
		[UIView animateWithDuration:0.3 delay:0.0
							options:UIViewAnimationOptionBeginFromCurrentState
						 animations:^{ self.emptyPlate.alpha = 1.0f; }
						 completion:nil];
		return;
	}
	[UIView animateWithDuration:0.3 delay:0.0
		options:UIViewAnimationOptionBeginFromCurrentState
		animations:^{ self.emptyPlate.alpha = 0.0f; }
		completion:^(BOOL finished) {
			if (finished && self.emptyPlate.alpha < 0.01f)
				self.emptyPlate.hidden = YES;
		}];
}

- (UIImage *)plainConversationGlyph {
	CGSize size = CGSizeMake(47, 39);
	UIImage *image = TGRenderImage(size, NO, 0.0f, ^{
		CGContextRef ctx = UIGraphicsGetCurrentContext();
		CGContextSetRGBStrokeColor(ctx, 1.0f, 1.0f, 1.0f, 1.0f);
		CGContextSetRGBFillColor(ctx, 1.0f, 1.0f, 1.0f, 1.0f);
		CGContextSetLineWidth(ctx, 1.5f);
		CGContextSetLineJoin(ctx, kCGLineJoinRound);

		CGRect body = CGRectMake(1, 1, 45, 30);
		CGFloat radius = 6;
		CGContextBeginPath(ctx);
		CGContextMoveToPoint(ctx, CGRectGetMinX(body) + radius, CGRectGetMinY(body));
		CGContextAddArcToPoint(ctx, CGRectGetMaxX(body), CGRectGetMinY(body),
			CGRectGetMaxX(body), CGRectGetMaxY(body), radius);
		CGContextAddArcToPoint(ctx, CGRectGetMaxX(body), CGRectGetMaxY(body),
			CGRectGetMinX(body), CGRectGetMaxY(body), radius);
		CGContextAddArcToPoint(ctx, CGRectGetMinX(body), CGRectGetMaxY(body),
			CGRectGetMinX(body), CGRectGetMinY(body), radius);
		CGContextAddArcToPoint(ctx, CGRectGetMinX(body), CGRectGetMinY(body),
			CGRectGetMaxX(body), CGRectGetMinY(body), radius);
		CGContextClosePath(ctx);
		CGContextStrokePath(ctx);

		CGContextBeginPath(ctx);
		CGContextMoveToPoint(ctx, 11, 30.5f);
		CGContextAddLineToPoint(ctx, 23, 30.5f);
		CGContextAddLineToPoint(ctx, 12, 38.5f);
		CGContextClosePath(ctx);
		CGContextFillPath(ctx);
	});
	return image;
}

- (void)setFloatingButton:(UIButton *)button shown:(BOOL)shown {
	if (!button)
		return;
	BOOL onScreen = (!button.hidden && button.alpha > 0.01f);
	if (onScreen == shown)
		return;
	if (shown) {
		button.alpha = 0.0f;
		button.hidden = NO;
		[UIView animateWithDuration:0.3 delay:0.0
							options:UIViewAnimationOptionBeginFromCurrentState
						 animations:^{ button.alpha = 1.0f; }
						 completion:nil];
		return;
	}
	__weak typeof(self) weakSelf = self;
	[UIView animateWithDuration:0.2 delay:0.0
		options:UIViewAnimationOptionBeginFromCurrentState
		animations:^{ button.alpha = 0.0f; }
		completion:^(BOOL finished) {
			if (!finished || button.alpha > 0.01f)
				return;
			button.hidden = YES;
			[weakSelf layoutFloatingButtons];
		}];
}

- (void)layoutFloatingButtons {
	CGFloat right = self.view.bounds.size.width - kFloatingButtonSide - kFloatingButtonGap;
	CGFloat bottom = CGRectGetMinY(self.inputBar.frame) - self.composeBannerInset -
		self.actionBarInset - kFloatingButtonGap;
	NSArray *column = @[ self.scrollDownButton ?: (id)[NSNull null],
		self.mentionButton ?: (id)[NSNull null],
		self.reactionButton ?: (id)[NSNull null] ];
	for (id entry in column) {
		if (![entry isKindOfClass:UIButton.class])
			continue;
		UIButton *button = entry;
		if (button.hidden && button.alpha < 0.01f)
			continue;
		bottom -= kFloatingButtonSide;
		button.frame = CGRectMake(right, bottom,
			kFloatingButtonSide, kFloatingButtonSide);
		bottom -= kFloatingButtonGap;
		[self.view bringSubviewToFront:button];
	}
}

- (void)updateScrollDownButton {
	BOOL wanted = (self.messages.count > 0) &&
		(![self historyIsAtBottom] || [self historyStopsShortOfTheNewest]);

	if (!wanted && !self.scrollDownButton)
		return;

	if (!self.scrollDownButton) {
		self.scrollDownButton = [UIButton buttonWithType:UIButtonTypeCustom];
		self.scrollDownButton.frame = CGRectMake(0, 0, kFloatingButtonSide,
			kFloatingButtonSide);

		[self.scrollDownButton setBackgroundImage:
				[TGIcons floatingPlateOfSide:kFloatingButtonSide chevron:YES pressed:NO]
										 forState:UIControlStateNormal];
		[self.scrollDownButton setBackgroundImage:
				[TGIcons floatingPlateOfSide:kFloatingButtonSide chevron:YES pressed:YES]
										 forState:UIControlStateHighlighted];
		self.scrollDownButton.showsTouchWhenHighlighted = NO;
		self.scrollDownButton.adjustsImageWhenHighlighted = NO;
		self.scrollDownButton.layer.shadowColor = [UIColor blackColor].CGColor;
		self.scrollDownButton.layer.shadowOffset = CGSizeMake(0, 1);
		self.scrollDownButton.layer.shadowRadius = 1.0f;
		self.scrollDownButton.layer.shadowOpacity = 0.25f;
		self.scrollDownButton.layer.shadowPath =
			[UIBezierPath bezierPathWithOvalInRect:
					CGRectMake(0, 0, kFloatingButtonSide, kFloatingButtonSide)]
				.CGPath;
		self.scrollDownButton.hidden = YES;
		self.scrollDownButton.alpha = 0.0f;
		self.scrollDownButton.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin |
			UIViewAutoresizingFlexibleTopMargin;
		[self.scrollDownButton addTarget:self action:@selector(scrollDownTapped)
						forControlEvents:UIControlEventTouchUpInside];
		[self.view addSubview:self.scrollDownButton];
	}
	[self setFloatingButton:self.scrollDownButton shown:wanted];
	[self updateScrollDownBadge:(wanted ? [self unreadMessagesStillBelow] : 0)];
	[self layoutFloatingButtons];
}

- (void)updateScrollDownBadge:(NSInteger)unread {
	if (unread <= 0) {
		self.scrollDownBadge.hidden = YES;
		return;
	}

	if (!self.scrollDownBadge) {
		self.scrollDownBadge = [[UILabel alloc] init];
		self.scrollDownBadge.font = [UIFont boldSystemFontOfSize:12];
		self.scrollDownBadge.textColor = [UIColor whiteColor];
		self.scrollDownBadge.textAlignment = NSTextAlignmentCenter;
		self.scrollDownBadge.backgroundColor = [[TGTheme shared] accentColour];
		self.scrollDownBadge.layer.cornerRadius = 9.0f;
		self.scrollDownBadge.clipsToBounds = YES;
		self.scrollDownBadge.userInteractionEnabled = NO;
		[self.scrollDownButton addSubview:self.scrollDownBadge];
	}

	self.scrollDownBadge.text = unread > 99 ? @"99+"
											: [NSString stringWithFormat:@"%ld", (long)unread];
	CGFloat width = MAX(18.0f, ceil([self.scrollDownBadge.text sizeWithFont:self.scrollDownBadge.font].width) + 10.0f);
	self.scrollDownBadge.frame = CGRectMake(
		(kFloatingButtonSide - width) / 2, -6, width, 18);
	self.scrollDownBadge.hidden = NO;
	[self.scrollDownButton bringSubviewToFront:self.scrollDownBadge];
}

- (BOOL)historyIsAtBottom {
	CGFloat fromBottom = self.table.contentSize.height -
		(self.table.contentOffset.y + self.table.bounds.size.height);
	return (fromBottom <= 220);
}

- (BOOL)historyWindowHoldsTheNewest {
	long long newest = [TGMessageService lastMessageIdInChat:self.chatId];
	if (newest == 0 || self.threadId != 0 || self.savedTopicId != 0 ||
		self.directMessagesTopicId != 0)
		return YES;
	TGMessagePresentation *last = [self messageAtRow:[self displayRowCount] - 1];
	if (![last.messageId isKindOfClass:NSNumber.class])
		return YES;
	return last.message.identifier >= newest;
}

- (BOOL)historyStopsShortOfTheNewest {
	return self.openedOnAnAnchor && ![self historyWindowHoldsTheNewest];
}

- (void)scrollDownTapped {
	if ([self historyWindowHoldsTheNewest]) {
		[self scrollToBottomAnimated:YES];
		return;
	}
	[self loadNewestHistoryAndShowIt];
}

- (void)loadNewestHistoryAndShowIt {
	if (self.deeperHistoryPending)
		return;
	self.deeperHistoryPending = YES;

	__weak typeof(self) weakSelf = self;
	[TGMessageService historyForChat:self.chatId
							   thread:self.threadId
								limit:kHistoryPageLimit
							onlyLocal:NO
						   completion:^(NSArray *messages) {
							   TGChatViewController *strongSelf = weakSelf;
							   if (!strongSelf)
								   return;
							   strongSelf.deeperHistoryPending = NO;
							   if (!messages.count) {
								   [strongSelf scrollToBottomAnimated:YES];
								   return;
							   }
							   strongSelf.openAnchorFetchId = 0;
							   strongSelf.openAnchorRestoreId = 0;
							   strongSelf.openAnchorIsUnread = NO;
							   strongSelf.openedOnAnAnchor = NO;
							   strongSelf.unreadOnOpen = 0;
							   strongSelf.cachedUnreadKey = nil;
							   strongSelf.cachedUnreadRow = NSNotFound;
							   strongSelf.messages = TGMessagesWithChatUpgradeMarkersRemoved(messages);
							   [strongSelf.table reloadData];
							   [strongSelf updateShortContentInset];
							   [strongSelf scrollToBottomAnimated:NO];
							   [strongSelf updateScrollDownButton];
							   [strongSelf fetchMissingImages];
							   [strongSelf resolveUnknownSenders];
							   [strongSelf fetchMissingQuotes];
							   [strongSelf readWhatIsOnScreenSoon];
						   }];
}

- (void)loadOlderHistoryIfNeeded {
	if (self.olderHistoryPending || self.olderHistoryExhausted)
		return;
	if (self.chatSearchBar || !self.messages.count)
		return;
	NSNumber *anchor = [[self.messages firstObject].messageId isKindOfClass:NSNumber.class]
		? [self.messages firstObject].messageId
		: nil;
	if (!anchor)
		return;

	self.olderHistoryPending = YES;
	long long anchorId = anchor.longLongValue;
	int64_t requestedChatId = self.chatId;
	__weak typeof(self) weakSelf = self;
	[TGMessageService historyForChat:self.chatId
							   thread:self.threadId
						aroundMessage:anchorId
								newer:0
								limit:kHistoryPageLimit
							onlyLocal:NO
							 progress:nil
						   completion:^(NSArray *messages) {
							   TGChatViewController *strongSelf = weakSelf;
							   if (!strongSelf || strongSelf.chatId != requestedChatId)
								   return;
							   strongSelf.olderHistoryPending = NO;
							   [strongSelf applyOlderHistoryPage:messages olderThan:anchorId];
						   }];
}

- (void)applyOlderHistoryPage:(NSArray *)messages olderThan:(long long)anchorId {
	NSArray *merged = TGHistoryWithOlderPagePrepended(self.messages, messages, anchorId);
	if (!merged) {
		self.olderHistoryExhausted = YES;
		return;
	}
	BOOL wasAnchoredToBottom = self.anchorToBottom;
	[self applyHistory:merged final:NO partial:NO];
	self.anchorToBottom = wasAnchoredToBottom;
}

- (void)scrollViewDidScroll:(UIScrollView *)scrollView {
	if (scrollView != self.table)
		return;
	[self updateScrollDownButton];
	[self markVisibleMessagesRead];
	[self fetchVisiblePictures];
	if (scrollView.contentOffset.y < kOlderHistoryTriggerOffset)
		[self loadOlderHistoryIfNeeded];
}

- (NSString *)quoteTextFor:(TGMessagePresentation *)m {
	NSNumber *replyId = [m.replyId isKindOfClass:NSNumber.class] ? m.replyId : nil;
	NSDictionary *fetched = replyId ? self.quotes[replyId] : nil;
	BOOL missing = replyId && [self.quotesMissing containsObject:replyId];
	return TGQuoteBodyTextFor(m, fetched, missing);
}

- (NSString *)quoteAuthorFor:(TGMessagePresentation *)m {
	NSNumber *replyId = m.replyId;
	if (!replyId)
		return nil;
	return TGQuoteAuthorText(m, self.quotes[replyId]);
}

- (NSString *)quoteDisplayTextFor:(TGMessagePresentation *)m {
	NSNumber *replyId = m.replyId;
	NSDictionary *original = replyId ? self.quotes[replyId] : nil;
	BOOL missing = replyId && [self.quotesMissing containsObject:replyId];
	return TGQuoteDisplayText(m, original, missing);
}

- (NSArray *)quoteEntitiesFor:(TGMessagePresentation *)m {
	NSString *fragment = m.replyText;
	if (!fragment.length)
		return nil;
	NSArray *entities = TGMessageReplyEntities(m.message);
	return entities.count ? entities : nil;
}

- (BOOL)quoteIsVideoNoteFor:(TGMessagePresentation *)m {
	NSNumber *replyId = m.replyId;
	if (!replyId)
		return NO;
	NSDictionary *original = self.quotes[replyId];
	return [original[@"kind"] isEqualToString:@"messageVideoNote"];
}

- (UIImage *)quoteThumbnailFor:(TGMessagePresentation *)m {
	NSNumber *replyId = m.replyId;
	if (!replyId)
		return nil;
	NSDictionary *original = self.quotes[replyId];
	if (!original)
		return nil;
	NSString *kind = [original[@"kind"] isKindOfClass:NSString.class]
		? original[@"kind"]
		: nil;
	if ([kind isEqualToString:@"messageSticker"] ||
		[kind isEqualToString:@"messageAnimatedEmoji"])
		return nil;
	NSNumber *fileId = [TGMessageMedia mediaOf:TGMessageModel(original)].thumbnailFileId;
	UIImage *loaded = fileId ? self.images[fileId] : nil;
	return loaded ?: [self minithumbnailImageFor:[TGMessagePresentation presentationOfFlat:original context:TGCurrentFlattenContext()]];
}

- (NSString *)viewCountTextFor:(TGMessagePresentation *)m {
	NSNumber *messageId = [m.messageId isKindOfClass:NSNumber.class] ? m.messageId : nil;
	NSNumber *fresherViews = messageId ? self.viewCounts[messageId] : nil;
	long long views = fresherViews ? fresherViews.longLongValue : m.message.interactionInfo.viewCount;
	return views > 0 ? TGMessageCompactCountText(views) : nil;
}

- (BOOL)messageBurnsOnOpening:(TGMessagePresentation *)m {
	return TGMessageBurnsOnOpening(m);
}

@end
