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
#import "TGChatListViewController+TableHeader.h"
#import "TGChatListListBridge.h"
#import "TGChatListRowModel.h"
#import "TGChatListViewController+RowModels.h"
#import "TGChatListRowCell.h"
#import "TGSettingsService.h"
#import "TGMessageService.h"
#import "TGChatService.h"

@implementation TGChatListViewController (TableHeader)

- (void)rebuildTableHeader {
	CGFloat width = self.tableView.bounds.size.width;
	NSInteger archivedCount = [TGSettingsService archivedChats].count;
	BOOL hasArchive = !self.showsArchive && self.folderId == 0 && archivedCount > 0;
	if (!hasArchive)
		self.archiveRevealed = NO;
	BOOL archiveHidden = TGArchiveHiddenByDefault();
	BOOL showArchive = hasArchive && (!archiveHidden || self.archiveRevealed);
	BOOL showTray = !self.showsArchive && TGReplyArray(self.storyPosters).count > 0;
	BOOL showStrip = [self usesFolderStrip];
	BOOL showLogin = !self.showsArchive && self.unconfirmedSession != nil;
	BOOL showFolderBanner = !self.showsArchive && self.folderId != 0 &&
		self.folderNewChatsFolderId == self.folderId && self.folderNewChats.count > 0;
	BOOL showBirthday = !self.showsArchive && self.folderId == 0 &&
		[self todaysBirthdayUsers].count > 0;
	CGFloat loginHeight = showLogin ? kLoginBannerHeight : 0;
	CGFloat folderBannerHeight = showFolderBanner ? kFolderBannerHeight : 0;
	CGFloat birthdayHeight = showBirthday ? kBirthdayBannerHeight : 0;
	CGFloat trayHeight = showTray ? kStoryTrayHeight : 0;
	CGFloat stripHeight = showStrip ? kFolderStripHeight : 0;
	CGFloat rowsTop = kSearchBarHeight + loginHeight + folderBannerHeight + birthdayHeight + trayHeight + stripHeight;
	CGFloat height = rowsTop + (showArchive ? kRowHeight : 0);
	TDChat *topArchivedChat = [TGSettingsService archivedChats].firstObject;

	NSMutableString *signature = [NSMutableString stringWithFormat:
			@"%.1f|%lu|%d%d%d%d%d%d%d|%ld",
		width, (unsigned long)archivedCount,
		hasArchive, showArchive, showTray, showStrip, showLogin, showFolderBanner, showBirthday,
		(long)[self.listUnread[@(TGChatListArchive)] integerValue]];
	if (showTray)
		[signature appendFormat:@"|tray:%@", TGReplyArray(self.storyPosters)];
	if (showStrip)
		[signature appendFormat:@"|strip:%@|current:%ld|counts:%@",
			[self folderStripEntries], (long)self.folderId,
			[self folderStripCaptions]];
	if (showLogin)
		[signature appendFormat:@"|login:%lld", self.unconfirmedSession.identifier];
	if (showFolderBanner)
		[signature appendFormat:@"|banner:%@", self.folderNewChats];
	if (showBirthday)
		[signature appendFormat:@"|birthday:%@", [self todaysBirthdayUsers]];
	if (showArchive)
		[signature appendFormat:@"|top:%lld:%@:%@:%@:%ld",
			topArchivedChat.identifier,
			[TGMessageService previewTextForChat:topArchivedChat],
			[TGChatService chatActionPhraseForChatId:topArchivedChat.identifier],
			TGChatDraftText(topArchivedChat),
			(long)topArchivedChat.lastMessage.date];

	if (self.tableView.tableHeaderView != nil &&
		[signature isEqualToString:self.headerSignature])
		return;
	self.headerSignature = signature;
	self.headerBuiltWidth = width;

	UIView *header = [[UIView alloc] initWithFrame:CGRectMake(0, 0, width, height)];
	header.backgroundColor = [[TGTheme shared] listBackgroundColour];
	self.searchBar.frame = CGRectMake(0, 0, width, kSearchBarHeight);
	[header addSubview:self.searchBar];

	if (showLogin)
		[header addSubview:[self loginBannerWithWidth:width top:kSearchBarHeight]];
	if (showFolderBanner) {
		CGFloat top = kSearchBarHeight + loginHeight;
		[header addSubview:[self folderInviteBannerWithWidth:width top:top]];
	}
	if (showBirthday) {
		CGFloat top = kSearchBarHeight + loginHeight + folderBannerHeight;
		[header addSubview:[self birthdayBannerWithWidth:width top:top]];
	}
	if (showTray) {
		CGFloat top = kSearchBarHeight + loginHeight + folderBannerHeight + birthdayHeight;
		[header addSubview:[self storyTrayWithWidth:width top:top]];
	}
	if (showStrip) {
		CGFloat top = kSearchBarHeight + loginHeight + folderBannerHeight + birthdayHeight + trayHeight;
		[header addSubview:[self folderStripWithWidth:width top:top]];
	}

	if (showArchive) {
		TGChatCell *row = [self archiveHeaderRowWithWidth:width top:rowsTop count:archivedCount];
		[header addSubview:row];
		self.archiveRowView = row;

		UIView *hair = [UIView alloc];
		hair = [hair initWithFrame:
				CGRectMake(0, height - 0.5f, width, 0.5f)];
		hair.backgroundColor = [[TGTheme shared] separatorColour];
		[header addSubview:hair];
	} else {
		self.archiveRowView = nil;
	}

	BOOL hadHeader = self.tableView.tableHeaderView != nil;
	CGPoint priorOffset = self.tableView.contentOffset;
	self.tableView.tableHeaderView = header;
	if (hadHeader)
		self.tableView.contentOffset = priorOffset;
	self.headerHeight = height;
	self.archiveAvailable = hasArchive;
	self.archiveRowTop = rowsTop;
	[self pinHeaderIfSearchBarClipped];
	[self applyInitialScrollOffset];
}

- (void)pinHeaderIfSearchBarClipped {
	UITableView *table = self.tableView;
	if (table.dragging || table.decelerating || table.tracking)
		return;
	CGFloat top = table.contentInset.top;
	CGFloat target = [self restingSearchBarOffset];
	CGFloat shown = table.contentOffset.y + top;
	CGFloat reachable = table.contentSize.height - table.bounds.size.height + top + table.contentInset.bottom;
	if (!TGChatListShouldPinSearchBar(shown, target, kSearchBarHeight, reachable))
		return;
	table.contentOffset = CGPointMake(0, target - top);
}

- (void)applyInitialScrollOffset {
	if (self.initialScrollApplied || self.searchResults)
		return;
	UITableView *table = self.tableView;
	if (table.dragging || table.tracking || table.decelerating)
		return;
	if (table.bounds.size.height < 1)
		return;
	if (table.contentOffset.y + table.contentInset.top != 0)
		return;
	CGFloat reachable = table.contentSize.height - table.bounds.size.height + table.contentInset.top + table.contentInset.bottom;
	if (reachable < kSearchBarHeight)
		return;
	self.initialScrollApplied = YES;
	table.contentOffset = CGPointMake(0, kSearchBarHeight - table.contentInset.top);
}

@end
