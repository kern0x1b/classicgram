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
#import "TGChatOverlayLayout.h"
#import "TGChatMapArtwork.h"
#import "TGContactsService.h"
#import "TGMessageService.h"
#import "TGChatService.h"

@implementation TGChatViewController (Data)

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
