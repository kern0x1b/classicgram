#import "TGMediaViewControllerInternal.h"
#import "TGNotificationCatalog.h"
#import "TGClient+Search.h"
#import "TGFileDownloadService.h"
#import "TGMessageService.h"
#import "TGMessageModel.h"
#import "TGTheme.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGSnackbar.h"
#import "TGFriendlyError.h"
#import "TGStorageDownloadsViewController.h"
#import "TDDownloadedFileCounts.h"

@implementation TGMediaViewController (Loading)

- (void)buildDownloadsBanner {
	self.banner = [[UIControl alloc] initWithFrame:
			CGRectMake(0, 0, self.view.bounds.size.width, kMediaBannerHeight)];
	self.banner.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	self.banner.backgroundColor = [[TGTheme shared] barColour];
	[self.banner addTarget:self action:@selector(bannerTapped)
		forControlEvents:UIControlEventTouchUpInside];

	CGFloat retinaPixel = ([UIScreen mainScreen].scale > 1.0f) ? 0.5f : 0.0f;

	self.bannerTitle = [[UILabel alloc] initWithFrame:
			CGRectMake(12 + retinaPixel, 2, self.view.bounds.size.width - 12 - 46, 18)];
	self.bannerTitle.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	self.bannerTitle.backgroundColor = [UIColor clearColor];
	self.bannerTitle.font = [UIFont boldSystemFontOfSize:14];
	self.bannerTitle.lineBreakMode = NSLineBreakByTruncatingTail;
	self.bannerTitle.textColor = [UIColor colorWithRed:0x36 / 255.0f green:0x3a / 255.0f
											  blue:0x40 / 255.0f
											 alpha:1.0f];
	self.bannerTitle.text = TGStr_ChatList_Search_FilterDownloads();
	[self.banner addSubview:self.bannerTitle];

	self.bannerDetail = [[UILabel alloc] initWithFrame:
			CGRectMake(12 + retinaPixel, 21 + retinaPixel,
				self.view.bounds.size.width - 12 - 46, 18)];
	self.bannerDetail.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	self.bannerDetail.backgroundColor = [UIColor clearColor];
	self.bannerDetail.font = [UIFont systemFontOfSize:14];
	self.bannerDetail.lineBreakMode = NSLineBreakByTruncatingTail;
	self.bannerDetail.textColor = [UIColor blackColor];
	[self.banner addSubview:self.bannerDetail];

	UIView *bannerLine = [[UIView alloc] initWithFrame:
			CGRectMake(0, kMediaBannerHeight - 1, self.view.bounds.size.width, 1)];
	bannerLine.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	bannerLine.backgroundColor = [[TGTheme shared] separatorColour];
	[self.banner addSubview:bannerLine];
}

- (void)loadNextPage {
	if (self.loading || !self.canLoadMore || self.chatId == 0)
		return;

	self.loading = YES;
	if (!self.loadedOnce)
		[self.spinner startAnimating];

	NSInteger token = self.loadToken;
	NSInteger scope = self.scope;

	__weak typeof(self) weakSelf = self;
	[[TGClient shared] sharedMediaInChat:self.chatId
								 topicId:self.topicId
								   query:self.query ?: @""
							  filterName:TGMediaFilterForScope(scope)
						   fromMessageId:self.lastMessageId
								   limit:kMediaPageSize
							  completion:^(NSDictionary *result, int64_t nextFromMessageId, TDError *error) {
								  typeof(self) strongSelf = weakSelf;
								  if (!strongSelf || strongSelf.loadToken != token)
									  return;
								  if (error != nil) {
									  [strongSelf applyPageResult:nil nextFromMessageId:nextFromMessageId scope:scope];
									  [TGSnackbar showInView:strongSelf.view text:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError()) seconds:2 onCommit:nil];
									  return;
								  }
								  [strongSelf applyPageResult:result
											 nextFromMessageId:nextFromMessageId
														 scope:scope];
							  }];
}

- (void)installMessageObserver {
	if (self.messageObserverToken)
		return;
	__weak typeof(self) weakSelf = self;
	self.messageObserverToken = [TGMessageDidChange
		observeOnMainQueue:^(TGMessageDidChangePayload *payload) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (payload.chatId != strongSelf.chatId)
			return;
		int64_t deletedId = payload.deletedId ? [payload.deletedId longLongValue] : 0;
		TGMessagePresentation *presentation = payload.message;
		NSDictionary *message = presentation.flat;
		if (presentation.message.schedulingState)
			return;

		if (!message) {
			if (deletedId)
				[strongSelf removeItemWithMessageId:deletedId];
			return;
		}

		int64_t newId = TGMessageModel(message).identifier;
		int64_t existingId = 0;
		if (deletedId && [strongSelf indexOfItemWithMessageId:deletedId] != NSNotFound)
			existingId = deletedId;
		else if (newId && [strongSelf indexOfItemWithMessageId:newId] != NSNotFound)
			existingId = newId;

		if (existingId) {
			[TGMessageService messageWithChatId:payload.chatId
										  messageId:(newId ?: existingId)
									  completion:^(TDMessage *message, TDError *error) {
				typeof(self) strongSelf2 = weakSelf;
				if (!strongSelf2 || strongSelf2.chatId != payload.chatId)
					return;
				if (!error && message.rawJSON)
					[strongSelf2 replaceItemAtMessageId:existingId withMessage:message.rawJSON];
				else
					[strongSelf2 removeItemWithMessageId:existingId];
			}];
			return;
		}

		if (newId)
			[strongSelf checkForMatchingNewMessageId:newId];
	}];
}

- (void)checkForMatchingNewMessageId:(int64_t)messageId {
	if (messageId == 0)
		return;
	for (NSDictionary *item in self.items) {
		if (((TDMessage *)item[@"message"]).identifier == messageId)
			return;
	}

	NSInteger scope = self.scope;
	NSInteger token = self.loadToken;
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] sharedMediaInChat:self.chatId
								 topicId:self.topicId
								   query:self.query ?: @""
							  filterName:TGMediaFilterForScope(scope)
						   fromMessageId:0
								   limit:1
							  completion:^(NSDictionary *result, int64_t nextFromMessageId, TDError *error) {
								  (void)nextFromMessageId;
								  typeof(self) strongSelf = weakSelf;
								  if (!strongSelf || strongSelf.loadToken != token)
									  return;
								  if (error != nil) {
									  [TGSnackbar showInView:strongSelf.view text:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError()) seconds:2 onCommit:nil];
									  return;
								  }
								  NSArray *messages = result[@"messages"];
								  NSDictionary *top = [messages isKindOfClass:NSArray.class]
									  ? messages.firstObject
									  : nil;
								  if ([top[@"id"] longLongValue] != messageId)
									  return;
								  [strongSelf prependMatchedMessage:top scope:scope];
							  }];
}

- (void)prependMatchedMessage:(NSDictionary *)message scope:(NSInteger)scope {
	int64_t messageId = TGMessageModel(message).identifier;
	for (NSDictionary *item in self.items) {
		if (((TDMessage *)item[@"message"]).identifier == messageId)
			return;
	}

	NSDictionary *item = TGMediaScopeIsGrid(scope)
		? TGMediaItemFromMessage(message)
		: TGMediaListItemFromMessage(message, scope);
	if (!item)
		return;

	[self.items insertObject:item atIndex:0];
	[self refreshScreen];
}

- (NSInteger)indexOfItemWithMessageId:(int64_t)messageId {
	for (NSInteger i = 0; i < (NSInteger)self.items.count; i++) {
		if (((TDMessage *)self.items[i][@"message"]).identifier == messageId)
			return i;
	}
	return NSNotFound;
}

- (BOOL)replaceItemAtMessageId:(int64_t)messageId withMessage:(NSDictionary *)message {
	NSInteger index = [self indexOfItemWithMessageId:messageId];
	if (index == NSNotFound)
		return NO;

	NSDictionary *item = TGMediaScopeIsGrid(self.scope)
		? TGMediaItemFromMessage(message)
		: TGMediaListItemFromMessage(message, self.scope);
	if (item)
		[self.items replaceObjectAtIndex:(NSUInteger)index withObject:item];
	else
		[self.items removeObjectAtIndex:(NSUInteger)index];

	[self refreshScreen];
	return YES;
}

- (void)applyPageResult:(NSDictionary *)result
	   nextFromMessageId:(int64_t)nextFromMessageId
				   scope:(NSInteger)scope {
	self.loading = NO;
	[self.spinner stopAnimating];

	if (!result) {
		[self refreshScreen];
		return;
	}

	self.loadedOnce = YES;

	NSArray *messages = result[@"messages"];
	if (![messages isKindOfClass:NSArray.class])
		messages = @[];

	NSInteger added = 0;
	for (NSDictionary *message in messages) {
		if (![message isKindOfClass:NSDictionary.class])
			continue;
		NSDictionary *item = TGMediaScopeIsGrid(scope)
			? TGMediaItemFromMessage(message)
			: TGMediaListItemFromMessage(message, scope);
		if (item) {
			[self.items addObject:item];
			added++;
		}
	}

	self.lastMessageId = nextFromMessageId;
	self.canLoadMore = (nextFromMessageId != 0);

	[self refreshScreen];

	if (added == 0 && self.canLoadMore)
		[self loadNextPage];
}

- (void)refreshDownloadsBanner {
	__weak typeof(self) weakSelf = self;
	[TGFileDownloadService searchDownloadsWithQuery:@""
									 onlyActive:NO
								  onlyCompleted:NO
										 offset:@""
										  limit:1
									 completion:^(TDFoundFileDownloads *found, TDError *error) {
										 typeof(self) strongSelf = weakSelf;
										 if (!strongSelf || !strongSelf.isViewLoaded)
											 return;

										 TDDownloadedFileCounts *page = found.totalCounts;
										 NSInteger active = page.activeCount;
										 NSInteger paused = page.pausedCount;
										 NSInteger completed = page.completedCount;
										 NSInteger total = active + paused + completed;

										 if (!page) {
											 strongSelf.bannerDetail.text = TGStr_Settings_ValueUnavailable();
											 strongSelf.bannerVisible = YES;
											 [strongSelf refreshScreen];
											 return;
										 }

										 if (total == 0) {
											 strongSelf.bannerVisible = NO;
											 [strongSelf refreshScreen];
											 return;
										 }

										 NSMutableArray *parts = [NSMutableArray array];
										 if (active > 0)
											 [parts addObject:TGStr_Media_DownloadsActiveCount(active)];
										 if (paused > 0)
											 [parts addObject:TGStr_Media_DownloadsPausedCount(paused)];
										 if (completed > 0)
											 [parts addObject:TGStr_Media_DownloadsReadyCount(completed)];

										 strongSelf.bannerDetail.text = [parts componentsJoinedByString:@", "];
										 strongSelf.bannerVisible = YES;
										 [strongSelf refreshScreen];
									 }];
}

- (void)bannerTapped {
	TGStorageDownloadsViewController *downloads = [[TGStorageDownloadsViewController alloc] init];
	if (self.navigationController)
		[self.navigationController pushViewController:downloads animated:YES];
}

@end
