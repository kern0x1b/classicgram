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

static const CGFloat kOlderHistoryTriggerOffset = 400.0f;

@implementation TGChatViewController (HistoryPaging)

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

- (void)scrollViewWillBeginDragging:(UIScrollView *)scrollView {
	if (scrollView != self.table)
		return;
	_userScrolledSinceOpen = YES;
	self.anchorToBottom = NO;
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

@end
