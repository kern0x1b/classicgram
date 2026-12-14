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

@implementation TGChatViewController (TableReload)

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
		UITableView *table = strongSelf.table;
		CGFloat fromBottom = table.contentSize.height - (table.contentOffset.y + table.bounds.size.height);
		[table reloadData];
		if (follow)
			[strongSelf scrollToBottomAnimated:YES];
		else if (anchor && fromBottom <= 1.0f) {
			[table layoutIfNeeded];
			CGFloat y = table.contentSize.height - table.bounds.size.height - fromBottom;
			table.contentOffset = CGPointMake(table.contentOffset.x, MAX(0.0f, y));
		}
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

@end
