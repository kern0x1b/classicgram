#import "TGMediaViewControllerInternal.h"
#import "TGChatViewController.h"
#import "TGNotificationCatalog.h"
#import "TGClient+Files.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGMediaFullscreenController.h"
#import "TGStickersViewController.h"

UIImage *TGMediaMinithumbImage(NSDictionary *item) {
	NSData *bytes = TGMediaMinithumbForItem(item).data;
	if (bytes.length == 0)
		return nil;

	static NSCache *cache = nil;
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		cache = [[NSCache alloc] init];
		cache.countLimit = 64;
		[TGApplicationDidReceiveMemoryWarning observeOnMainQueue:^{
			[cache removeAllObjects];
		}];
	});

	UIImage *image = [cache objectForKey:bytes];
	if (image)
		return image;

	image = [UIImage imageWithData:bytes];
	if (!image)
		return nil;

	[cache setObject:image forKey:bytes];
	return image;
}

@implementation TGMediaViewController (Table)

- (NSDictionary *)itemWithMessageId:(int64_t)messageId {
	for (NSDictionary *item in self.items) {
		if (((TDMessage *)item[@"message"]).identifier == messageId)
			return item;
	}
	return nil;
}

- (void)openItemWithMessageId:(int64_t)messageId {
	NSDictionary *item = [self itemWithMessageId:messageId];
	if (item)
		[self openItem:item];
}

- (void)showDetailsForItemWithMessageId:(int64_t)messageId {
	NSDictionary *item = [self itemWithMessageId:messageId];
	if (item)
		[self showDetailsForItem:item];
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
