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
#import "TGChatListViewController+Scrolling.h"
#import "TGChatListListBridge.h"
#import "TGChatListRowModel.h"
#import "TGChatListViewController+RowModels.h"
#import "TGChatListRowCell.h"
#import "TGSettingsService.h"
#import "TGMessageService.h"
#import "TGChatService.h"

@implementation TGChatListViewController (Scrolling)

- (void)scrollViewWillBeginDragging:(UIScrollView *)scrollView {
	[self closeOpenSwipeCellAnimated:YES];
	self.scrollAnchor = scrollView.contentOffset.y + scrollView.contentInset.top;
}

- (BOOL)searchBarActive {
	return self.searchResults != nil || self.searchBar.text.length > 0 ||
		[self.searchBar isFirstResponder];
}

- (void)revealSearchBarIfPulled:(UIScrollView *)scrollView {
	if (self.searchBarRevealed || !scrollView.dragging)
		return;
	if (self.scrollAnchor < kSearchBarHeight - 0.5f)
		return;
	if (scrollView.contentOffset.y + scrollView.contentInset.top > kSearchBarHeight / 2)
		return;
	self.searchBarRevealed = YES;
}

- (void)hideSearchBarIfScrolledPast:(UIScrollView *)scrollView {
	if (!self.searchBarRevealed || [self searchBarActive])
		return;
	if (scrollView.contentOffset.y + scrollView.contentInset.top < kSearchBarHeight + 0.5f)
		return;
	self.searchBarRevealed = NO;
}

- (CGFloat)restingSearchBarOffset {
	return ([self searchBarActive] || self.searchBarRevealed) ? 0 : kSearchBarHeight;
}

- (void)snapSearchBar:(UIScrollView *)scrollView {
	CGFloat top = scrollView.contentInset.top;
	CGFloat shown = scrollView.contentOffset.y + top;
	if (shown > kSearchBarHeight - 0.5f)
		return;

	CGFloat target = [self restingSearchBarOffset];
	if (fabs(shown - target) < 0.5f)
		return;

	[scrollView setContentOffset:CGPointMake(0, target - top) animated:YES];
}

- (void)resetSearchBarRevealOnAppear {
	if ([self searchBarActive])
		return;
	self.searchBarRevealed = NO;
	UITableView *table = self.tableView;
	if (table.dragging || table.tracking || table.decelerating)
		return;
	CGFloat top = table.contentInset.top;
	CGFloat shown = table.contentOffset.y + top;
	if (shown < -0.5f || shown >= kSearchBarHeight - 0.5f)
		return;
	CGFloat reachable = table.contentSize.height - table.bounds.size.height + top + table.contentInset.bottom;
	if (reachable < kSearchBarHeight)
		return;
	table.contentOffset = CGPointMake(0, kSearchBarHeight - top);
}

- (void)scrollViewDidScroll:(UIScrollView *)scrollView {
	if (self.emptyContainer && !self.emptyContainer.hidden)
		[self updateEmptyState];
	[self revealSearchBarIfPulled:scrollView];
	[self hideSearchBarIfScrolledPast:scrollView];
	[self revealArchiveIfPulled:scrollView];
	[self loadMoreIfNeeded];
	[self fetchMissingAvatarsThrottled];
}

- (void)scrollViewDidEndDragging:(UIScrollView *)scrollView willDecelerate:(BOOL)decelerate {
	if (!decelerate) {
		[self collapseArchiveIfScrolledPast];
		[self snapSearchBar:scrollView];
		[self fetchMissingAvatars];
		self.scrollAnchor = scrollView.contentOffset.y + scrollView.contentInset.top;
	}
}

- (void)scrollViewDidEndDecelerating:(UIScrollView *)scrollView {
	[self collapseArchiveIfScrolledPast];
	[self snapSearchBar:scrollView];
	[self fetchMissingAvatars];
	self.scrollAnchor = scrollView.contentOffset.y + scrollView.contentInset.top;
}

- (void)scrollViewDidEndScrollingAnimation:(UIScrollView *)scrollView {
	[self collapseArchiveIfScrolledPast];
	[self fetchMissingAvatars];
	self.scrollAnchor = scrollView.contentOffset.y + scrollView.contentInset.top;
}

@end
