#import "TGMediaViewControllerInternal.h"
#import "TGChatViewController.h"
#import "TGClient+Files.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGMediaFullscreenController.h"
#import "TGStickersViewController.h"

UIImage *TGMediaMinithumbImage(NSDictionary *item) {
	NSDictionary *minithumb = item[@"minithumb"];
	if (![minithumb isKindOfClass:NSDictionary.class])
		return nil;

	NSString *key = minithumb[@"data"];
	if (![key isKindOfClass:NSString.class] || key.length == 0)
		return nil;

	static NSCache *cache = nil;
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		cache = [[NSCache alloc] init];
		cache.countLimit = 64;
		[[NSNotificationCenter defaultCenter]
			addObserverForName:UIApplicationDidReceiveMemoryWarningNotification
						object:nil
						 queue:[NSOperationQueue mainQueue]
					usingBlock:^(NSNotification *__unused note) {
						[cache removeAllObjects];
					}];
	});

	UIImage *image = [cache objectForKey:key];
	if (image)
		return image;

	NSData *bytes = [[TGClient shared] minithumbnailData:minithumb];
	if (bytes.length == 0)
		return nil;
	image = [UIImage imageWithData:bytes];
	if (!image)
		return nil;

	[cache setObject:image forKey:key];
	return image;
}

@implementation TGMediaViewController (Table)

- (NSArray *)buildMediaSections {
	NSMutableArray *sections = [NSMutableArray array];

	if (self.bannerVisible) {
		TGTableHostedViewData *banner = [[TGTableHostedViewData alloc] init];
		banner.hostedView = self.banner;
		banner.height = kMediaBannerHeight;
		TGTableSection *bannerSection = [TGTableSection sectionWithIdentifier:@"media.banner" header:nil footer:nil];
		bannerSection.headerSlotData = banner;
		bannerSection.headerSlotHeight = kMediaBannerHeight;
		[sections addObject:bannerSection];
	}

	TGTableHostedViewData *scope = [[TGTableHostedViewData alloc] init];
	scope.hostedView = self.scopeBar;
	scope.height = kMediaScopeHeight;
	TGTableSection *items = [TGTableSection sectionWithIdentifier:@"media.items" header:nil footer:nil];
	items.headerSlotData = scope;
	items.headerSlotHeight = kMediaScopeHeight;
	[items addRows:TGMediaScopeIsGrid(self.scope) ? [self mediaGridRows] : [self mediaListRows]];

	__weak typeof(self) weakSelf = self;
	items.hasMore = self.canLoadMore;
	items.loadMoreAction = ^{
		[weakSelf loadNextPage];
	};
	items.loading = self.loading || self.canLoadMore;
	[sections addObject:items];
	return sections;
}

- (NSArray *)mediaGridRows {
	NSMutableArray *rows = [NSMutableArray array];
	NSInteger perRow = self.itemsPerRow < 1 ? 1 : self.itemsPerRow;
	NSInteger count = (NSInteger)self.items.count;
	for (NSInteger base = 0; base < count; base += perRow) {
		NSInteger end = MIN(base + perRow, count);
		TGMediaGridRowData *data = [[TGMediaGridRowData alloc] init];
		data.items = [self.items subarrayWithRange:NSMakeRange(base, end - base)];
		data.baseIndex = base;
		data.recycler = self.recycler;
		data.gridDelegate = self;
		data.instantThumbnailProvider = ^UIImage *(NSDictionary *item) {
			return TGMediaMinithumbImage(item);
		};
		NSString *identifier = [NSString stringWithFormat:@"media.row.%lld",
			((TDMessage *)self.items[base][@"message"]).identifier];
		[rows addObject:[TGTableRow componentRowWithIdentifier:identifier
														height:(NSInteger)kMediaRowHeight
														  data:data]];
	}
	return rows;
}

- (NSArray *)mediaListRows {
	__weak typeof(self) weakSelf = self;
	NSMutableArray *rows = [NSMutableArray array];
	for (NSDictionary *item in self.items) {
		NSString *detail = item[@"detail"];
		NSString *mime = item[@"mime"];
		if (self.scope == TGMediaScopeFiles && [mime isKindOfClass:NSString.class] && mime.length) {
			NSString *known = self.extensionCache[mime];
			if (known.length)
				detail = [NSString stringWithFormat:@"%@ · %@", [known uppercaseString], detail];
			else if (!known)
				[self loadExtensionForMime:mime];
		}

		NSString *identifier = [NSString stringWithFormat:@"media.item.%lld",
			((TDMessage *)item[@"message"]).identifier];
		TGTableRow *row = [TGTableRow subtitleRowWithIdentifier:identifier
														  title:item[@"title"]
													   subtitle:detail
														 action:^{
			[weakSelf openItem:item];
		}];
		if (self.scope != TGMediaScopeLinks)
			row = [row longPressedWith:^{
				[weakSelf showDetailsForItem:item];
			}];
		[rows addObject:row];
	}
	return rows;
}

- (void)gridCell:(TGMediaGridCell *)cell tappedItemAtIndex:(NSInteger)index {
	if (index < 0 || index >= (NSInteger)self.items.count)
		return;

	TGMediaFullscreenController *viewer = [[TGMediaFullscreenController alloc]
		initWithItems:[self.items copy]
				index:index];
	viewer.chatId = self.chatId;

	__weak typeof(self) weakSelf = self;
	viewer.onMessageDeleted = ^(int64_t messageId) {
		[weakSelf removeItemWithMessageId:messageId];
	};
	viewer.onShowInChat = ^(int64_t messageId) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf dismissViewControllerAnimated:YES completion:^{
			[strongSelf openChatFocusingMessage:messageId];
		}];
	};
	viewer.onOpenStickerSet = ^(int64_t setId) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf || setId == 0)
			return;
		TGStickersViewController *pack = [[TGStickersViewController alloc] initWithPage:TGStickersPageSet];
		pack.setId = setId;
		[strongSelf.navigationController pushViewController:pack animated:YES];
	};

	[self presentViewController:viewer animated:YES completion:nil];
}

- (void)openChatFocusingMessage:(int64_t)messageId {
	for (UIViewController *existing in self.navigationController.viewControllers) {
		if (![existing isKindOfClass:[TGChatViewController class]])
			continue;
		TGChatViewController *chat = (TGChatViewController *)existing;
		if (chat.chatId != self.chatId)
			continue;
		[self.navigationController popToViewController:existing animated:YES];
		[chat scrollToMessageId:messageId];
		return;
	}

	if (self.chatId == 0 || !self.navigationController)
		return;
	TGChatViewController *controller = [[TGChatViewController alloc] init];
	controller.chatId = self.chatId;
	controller.chatTitle = self.chatTitle.length ? self.chatTitle : TGStr_ChatList_UnnamedChat();
	controller.focusMessageId = messageId;
	[self.navigationController pushViewController:controller animated:YES];
}

- (void)removeItemWithMessageId:(int64_t)messageId {
	NSInteger index = [self indexOfItemWithMessageId:messageId];
	if (index == NSNotFound)
		return;
	[self.items removeObjectAtIndex:(NSUInteger)index];
	[self refreshScreen];
}

- (void)scrollViewDidScroll:(UIScrollView *)scrollView {
	[super scrollViewDidScroll:scrollView];
	if (scrollView != self.tableView || self.items.count == 0)
		return;
	if (!scrollView.isDragging && !scrollView.isDecelerating)
		return;

	NSInteger itemsSection = (NSInteger)self.screen.sections.count - 1;
	NSIndexPath *top = nil;
	for (NSIndexPath *path in [self.tableView indexPathsForVisibleRows]) {
		if (path.section == itemsSection) {
			top = path;
			break;
		}
	}
	if (!top)
		return;

	NSInteger perRow = TGMediaScopeIsGrid(self.scope)
		? (self.itemsPerRow < 1 ? 1 : self.itemsPerRow)
		: 1;
	NSInteger index = top.row * perRow;
	if (index >= (NSInteger)self.items.count)
		index = (NSInteger)self.items.count - 1;

	NSString *month = TGMediaMonthForDate(((TDMessage *)self.items[index][@"message"]).date);
	if (month.length == 0)
		return;

	self.dateIndicator.text = month;
	if (self.dateIndicator.alpha < 1.0f) {
		[UIView animateWithDuration:0.15 animations:^{
			self.dateIndicator.alpha = 1.0f;
		}];
	}
}

- (void)hideDateIndicator {
	if (self.dateIndicator.alpha == 0.0f)
		return;
	[UIView animateWithDuration:0.25 animations:^{
		self.dateIndicator.alpha = 0.0f;
	}];
}

- (void)scrollViewDidEndDecelerating:(UIScrollView *)scrollView {
	[self hideDateIndicator];
}

- (void)scrollViewDidEndDragging:(UIScrollView *)scrollView willDecelerate:(BOOL)decelerate {
	if (!decelerate)
		[self hideDateIndicator];
}

@end
