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
#import "TGChatListViewController+Folders.h"
#import "TGChatListListBridge.h"
#import "TGChatListRowModel.h"
#import "TGChatListViewController+RowModels.h"
#import "TGChatListRowCell.h"
#import "TGSettingsService.h"
#import "TGMessageService.h"
#import "TGChatService.h"

@implementation TGChatListViewController (Folders)

- (void)folderLayoutChanged {
	[self applyTitleView];
	[self rebuildTableHeader];
}

- (void)foldersChanged {
	[self.foldersPumped removeAllObjects];
	if (self.folderId != 0 && ![self folderExists:self.folderId])
		self.folderId = 0;
	[self applyTitleView];
	[self rebuildTableHeader];
	[self reload];
}

- (BOOL)folderExists:(NSInteger)folderId {
	for (id entry in [self folderList])
		if ([TGReplyDictionary(entry)[@"id"] integerValue] == folderId)
			return YES;
	return NO;
}

- (NSArray *)folderList {
	return TGReplyArray([TGSettingsService folders]);
}

- (BOOL)hasFolders {
	return [self folderList].count > 0;
}

- (BOOL)usesFolderStrip {
	return !self.showsArchive && [self hasFolders] &&
		![TGPreferenceFlags chatListShowsFolderChooser];
}

- (BOOL)usesFolderChooser {
	return !self.showsArchive && [self hasFolders] &&
		[TGPreferenceFlags chatListShowsFolderChooser];
}

- (void)openFolder:(NSInteger)identifier {
	TGFolderEditorViewController *editor = [[TGFolderEditorViewController alloc] initWithFolderId:identifier];
	[self.navigationController pushViewController:editor animated:YES];
}

- (void)refreshFolderNewChats {
	if (self.showsArchive || self.folderId == 0) {
		if (self.folderNewChats.count) {
			self.folderNewChats = nil;
			self.folderNewChatsFolderId = 0;
			[self rebuildTableHeader];
		}
		return;
	}

	NSInteger folderId = self.folderId;
	static NSTimeInterval lastSweep = 0;
	static NSInteger lastFolder = 0;
	NSTimeInterval now = [NSDate timeIntervalSinceReferenceDate];
	if (folderId == lastFolder && now - lastSweep < 30.0)
		return;
	lastSweep = now;
	lastFolder = folderId;

	__weak typeof(self) weakSelf = self;
	[TGFolderService newChatsInFolder:folderId completion:^(NSArray *reply, TDError *error) {
		TGChatListViewController *strongSelf = weakSelf;
		if (!strongSelf || strongSelf.folderId != folderId || error)
			return;
		NSArray *rows = reply;
		BOOL had = strongSelf.folderNewChats.count > 0 && strongSelf.folderNewChatsFolderId == folderId;
		strongSelf.folderNewChats = rows;
		strongSelf.folderNewChatsFolderId = folderId;
		if (had || rows.count)
			[strongSelf rebuildTableHeader];
	}];
}

- (void)addNewFolderChats {
	NSInteger folderId = self.folderNewChatsFolderId;
	NSArray *rows = self.folderNewChats;
	if (!folderId || !rows.count)
		return;

	NSMutableArray *ids = [NSMutableArray array];
	NSMutableDictionary *titles = [NSMutableDictionary dictionary];
	for (TDChat *chat in rows) {
		NSNumber *key = @(chat.identifier);
		[ids addObject:key];
		NSString *name = chat.title;
		if (name.length)
			titles[key] = name;
	}
	if (!ids.count)
		return;

	TGChatIdPickerViewController *picker = [[TGChatIdPickerViewController alloc] init];
	picker.title = TGStr_BusinessMessageSetup_Recipients_CategoryNewChats();
	picker.prompt = TGStr_ChatListFolder_NewChatsPrompt();
	picker.confirmTitle = TGStr_Channel_JoinChannel();
	picker.chatIds = ids;
	picker.titles = titles;
	__weak typeof(self) weakSelf = self;
	picker.onConfirm = ^(NSArray *picked) {
		TGChatListViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[TGFolderService addNewChats:(picked.count ? picked : nil) toFolder:folderId
							completion:^(TDError *error) {
								TGChatListViewController *innerSelf = weakSelf;
								if (!innerSelf)
									return;
								if (error) {
									[[[TGAlertView alloc] initWithTitle:TGStr_Error_ChatList_AddToFolder() message:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError()) delegate:nil cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil] show];
									return;
								}
								innerSelf.folderNewChats = nil;
								[innerSelf rebuildTableHeader];
								[innerSelf reload];
							}];
	};
	[self.navigationController pushViewController:picker animated:YES];
}

- (void)dismissNewFolderChats {
	NSInteger folderId = self.folderNewChatsFolderId;
	NSArray *dismissed = self.folderNewChats;
	self.folderNewChats = nil;
	[self rebuildTableHeader];
	if (!folderId)
		return;
	__weak typeof(self) weakSelf = self;
	[TGFolderService addNewChats:nil
						  toFolder:folderId
						completion:^(TDError *error) {
							TGChatListViewController *strongSelf = weakSelf;
							if (!strongSelf || !error)
								return;
							strongSelf.folderNewChats = dismissed;
							[strongSelf rebuildTableHeader];
						}];
}

@end
