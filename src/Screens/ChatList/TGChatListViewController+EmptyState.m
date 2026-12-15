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
#import "TGChatListViewController+EmptyState.h"
#import "TGChatListListBridge.h"
#import "TGChatListRowModel.h"
#import "TGChatListViewController+RowModels.h"
#import "TGChatListRowCell.h"
#import "TGSettingsService.h"
#import "TGMessageService.h"
#import "TGChatService.h"

@implementation TGChatListViewController (EmptyState)

- (void)buildOverscrollFiller {
	if (self.overscrollFiller)
		return;
	UIView *filler = [UIView alloc];
	filler = [filler initWithFrame:
			CGRectMake(0, -500, self.tableView.bounds.size.width, 500)];
	filler.backgroundColor = [UIColor colorWithRed:0xe4 / 255.0f green:0xe9 / 255.0f
											  blue:0xf0 / 255.0f
											 alpha:1.0f];
	filler.opaque = YES;
	filler.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	self.overscrollFiller = filler;
	[self.tableView addSubview:filler];
}

- (void)buildEmptyContainer {
	[self buildOverscrollFiller];

	self.emptyContainer = [[TGEmptyStateView alloc] initWithFrame:CGRectMake(0, 0, 250, 0)];
	self.emptyContainer.userInteractionEnabled = YES;
	self.emptyContainer.hidden = YES;

	self.emptyContainer.iconView.image = [UIImage imageNamed:@"NoMessages.png"];

	[self.emptyContainer.actionButton addTarget:self action:@selector(emptyActionButtonTapped)
							   forControlEvents:UIControlEventTouchUpInside];

	[self.tableView addSubview:self.emptyContainer];
}

- (void)updateEmptyState {
	if (!self.emptyContainer)
		return;

	NSInteger rows = [self visibleChats].count + [self headerRows].count;
	if (rows > 0) {
		self.emptyContainer.hidden = YES;
		return;
	}

	NSDictionary *wording = [self emptyStateWording];
	self.emptyContainer.titleLabel.text = wording[@"title"];
	self.emptyContainer.bodyLabel.text = wording[@"text"];
	[self.emptyContainer.actionButton setTitle:wording[@"button"] forState:UIControlStateNormal];

	[self layoutEmptyContent];
}

- (NSDictionary *)emptyStateWording {
	if (self.loadErrorText && self.chats.count == 0) {
		return @{
			@"title" : TGStr_Error_ChatList_LoadChats(),
			@"text" : self.loadErrorText,
			@"button" : TGStr_Common_Retry(),
		};
	}
	if (self.searchResults) {
		return @{
			@"title" : TGStr_ChatList_Search_NoResults(),
			@"text" : TGStr_ChatList_Search_NoResultsDescription(),
		};
	}
	if (self.showsArchive) {
		return @{
			@"title" : TGStr_ArchiveInfo_Title(),
			@"text" : TGStr_ArchiveInfo_ChatsText(),
		};
	}
	if (self.folderId != 0) {
		return @{
			@"title" : TGStr_ChatList_EmptyChatListFilterTitle(),
			@"text" : TGStr_ChatList_EmptyChatListFilterText(),
			@"button" : TGStr_ChatList_EmptyChatListEditFilter(),
		};
	}
	if ([TGSettingsService connectionState] != TGConnectionStateReady) {
		return @{
			@"title" : TGStr_Channel_NotificationLoading(),
			@"text" : @"",
		};
	}
	return @{
		@"title" : TGStr_DialogList_NoMessagesTitle(),
		@"text" : TGStr_DialogList_NoMessagesText(),
		@"button" : TGStr_ChatList_EmptyChatListNewMessage(),
	};
}

- (void)emptyActionButtonTapped {
	if (self.loadErrorText && self.chats.count == 0) {
		self.loadErrorText = nil;
		[self reload];
		return;
	}
	if (self.folderId != 0) {
		[self openFolder:self.folderId];
		return;
	}
	if (!self.showsArchive && self.searchResults == nil)
		[self composeTapped:self.emptyContainer.actionButton];
}

- (void)layoutEmptyContent {
	[self.emptyContainer centerInBounds:self.tableView.bounds width:250];
	if (self.emptyContainer.hidden) {
		self.emptyContainer.hidden = NO;
		[self.tableView bringSubviewToFront:self.emptyContainer];
	}
}

@end
