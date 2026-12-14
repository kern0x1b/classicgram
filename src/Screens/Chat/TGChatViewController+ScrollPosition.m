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
#import "TGClient+MessageContent.h"
#import "TGClient+Files.h"
#import "TGClient+Reactions.h"
#import "TGClient+SecretChats.h"
#import "TGWebLinkService.h"
#import "TGClient+WebLinks.h"
#import "TGFileDownloadService.h"
#import "TGAccountManager.h"
#import "TGChatPositionKey.h"
#import "TGLinkPreviewFetchDecision.h"
#import "TGChatUpgradeMarkerFilter.h"
#import "TGAnimatedStickerFormat.h"
#import "TGImageRender.h"
#import "TGChatOverlayLayout.h"
#import "TGChatMapArtwork.h"
#import "TGContactsService.h"
#import "TGMessageService.h"
#import "TGChatService.h"

static const NSInteger kUnreadContextRows = 12;
static const NSInteger kRestoreContextRows = 25;
static const NSInteger kUnreadSlack = 4;
static const NSTimeInterval kHistorySpinnerGrace = 0.4;

@implementation TGChatViewController (ScrollPosition)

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
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(kHistorySpinnerGrace * NSEC_PER_SEC)),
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


@end
