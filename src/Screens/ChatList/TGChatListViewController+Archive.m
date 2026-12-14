#import "TGClient+ChatManagement.h"
#import "TGNotificationCatalog.h"
#import "TGClient+ChatStore.h"
#import "TGSearchBarPin.h"
#import "TGFriendlyError.h"
#import "TGClient+ChatState.h"
#import "TGChatDerivation.h"
#import "TGChatListViewController.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "RootViewController.h"
#import "TGClient+Account.h"
#import "TGClient+ChatList.h"
#import "TGClient+Stories.h"
#import "TGStoryService.h"
#import "TGStoryDerivation.h"
#import "TGClient+Sessions.h"
#import "TGClient+TDSenders.h"
#import "TGClient+Contacts.h"
#import "TGContactsService.h"
#import "TGFolderService.h"
#import "TGSessionsService.h"
#import "TDLib.h"
#import "TGClient+Network.h"
#import "TGClient+SecretChats.h"
#import "TGAccountManager.h"
#import "TGChatViewController.h"
#import "TGFolderEditorViewController.h"
#import "TGPreferenceFlags.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGPopupMenu.h"
#import "TGSnackbar.h"
#import "TGSwipeGestureRecognizer.h"
#import "TGEmoji.h"
#import "TGActionsMenu.h"
#import "UIView+SafeTint.h"
#import "TGDiskCache.h"
#import "TGImageDecode.h"
#import "TGLaunchTiming.h"
#import <QuartzCore/QuartzCore.h>
#import "TGAlertView.h"
#import "TGChatListHelpers.h"
#import "TGChatListArchiveVisibility.h"
#import "TGFlattenContacts.h"
#import "TGPerfSlow.h"
#import "TGChatIdPickerViewController.h"
#import "TGChatCell.h"
#import "TGChatListViewControllerInternal.h"
#import "TGChatListViewController+Archive.h"
#import "TGChatListListBridge.h"
#import "TGChatListRowModel.h"
#import "TGChatListViewController+RowModels.h"
#import "TGChatListRowCell.h"
#import "TGSettingsService.h"
#import "TGMessageService.h"
#import "TGChatService.h"

@implementation TGChatListViewController (Archive)

- (BOOL)archiveBannerAllowed {
	return !self.showsArchive && self.folderId == 0 && self.searchResults == nil &&
		!self.tableView.editing;
}

- (void)revealArchiveIfPulled:(UIScrollView *)scrollView {
	if (self.archiveRevealed || !self.archiveAvailable || !TGArchiveHiddenByDefault())
		return;
	if (![self archiveBannerAllowed] || !scrollView.dragging)
		return;
	if (self.scrollAnchor > kSearchBarHeight + 0.5f)
		return;
	if (scrollView.contentOffset.y + scrollView.contentInset.top > -kArchivePullThreshold)
		return;

	CGPoint offset = scrollView.contentOffset;
	self.archiveRevealed = YES;
	[self rebuildTableHeader];
	if (!CGPointEqualToPoint(scrollView.contentOffset, offset))
		scrollView.contentOffset = offset;

	UIView *row = self.archiveRowView;
	if (row) {
		row.alpha = 0;
		[UIView animateWithDuration:0.25 animations:^{
			row.alpha = 1;
		}];
	}
}

- (void)collapseArchiveIfScrolledPast {
	if (!self.archiveRevealed || !TGArchiveHiddenByDefault() || ![self archiveBannerAllowed])
		return;
	UITableView *table = self.tableView;
	if (table.contentOffset.y + table.contentInset.top < self.archiveRowTop + kRowHeight)
		return;

	CGPoint offset = table.contentOffset;
	self.archiveRevealed = NO;
	[self rebuildTableHeader];
	offset.y -= kRowHeight;
	table.contentOffset = offset;
}

- (void)toggleArchiveHiddenByDefaultFromCell:(TGChatCell *)cell {
	if (cell) {
		[cell setSwipeActionsVisible:NO animated:YES];
		if (self.openSwipeCell == cell)
			self.openSwipeCell = nil;
	}

	BOOL hidden = !TGArchiveHiddenByDefault();
	TGSetArchiveHiddenByDefault(hidden);
	self.archiveRevealed = NO;
	[self rebuildTableHeader];
}

- (TGChatCell *)archiveHeaderRowWithWidth:(CGFloat)width top:(CGFloat)top count:(NSUInteger)__unused archivedCount {
	TGChatListRowCell *row = [TGChatListRowCell alloc];
	row = [row initWithStyle:UITableViewCellStyleDefault
			 reuseIdentifier:nil];
	row.frame = CGRectMake(0, top, width, kRowHeight);
	[row configureWithSlotData:[self dataForHeaderKind:@"archive" plain:NO]];
	NSInteger archiveUnread = [self.listUnread[@(TGChatListArchive)] integerValue];
	if (archiveUnread > 0) {
		row.badge.text = archiveUnread < 1000
			? [NSString stringWithFormat:@"%ld", (long)archiveUnread]
			: [NSString stringWithFormat:@"%ldK", (long)(archiveUnread / 1000)];
		row.badge.hidden = NO;
		row.badgeBackground.hidden = NO;
	}
	row.userInteractionEnabled = YES;

	row.swipeKinds = @[ @"archiveVisibility" ];
	row.swipeActions = @[ @{@"kind" : @"archiveVisibility",
		@"title" : (TGArchiveHiddenByDefault() ? TGStr_ChatList_ThreadUnhideAction() : TGStr_ChatList_ThreadHideAction())} ];
	__weak typeof(self) weakSelf = self;
	__weak TGChatCell *weakRow = row;
	row.onSwipeOpen = ^{
		[weakSelf closeOpenSwipeCellAnimated:YES];
		weakSelf.openSwipeCell = weakRow;
	};
	row.onSwipeAction = ^(NSString *__unused kind) {
		[weakSelf toggleArchiveHiddenByDefaultFromCell:weakRow];
	};

	UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc]
		initWithTarget:self
				action:@selector(archiveRowTapped)];
	tap.cancelsTouchesInView = NO;
	[row addGestureRecognizer:tap];
	[row setNeedsLayout];
	[row layoutIfNeeded];
	return row;
}

- (void)archiveRowTapped {
	if (self.openSwipeCell) {
		[self closeOpenSwipeCellAnimated:YES];
		return;
	}
	[self openArchive];
}

@end
