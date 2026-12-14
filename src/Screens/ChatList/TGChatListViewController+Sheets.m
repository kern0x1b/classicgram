#import "TDLib.h"
#import "TGNotificationCatalog.h"
#import "TGUnreadSummary.h"
#import "TDError.h"
#import "TGStringTruncation.h"
#import "TGDateUtils.h"
#import "TGChatDateKind.h"
#import "TGClient+ChatManagement.h"
#import "TGChatListViewControllerInternal.h"
#import "TGAvatarArrivalCoalescer.h"
#import "TGActionSheetIndexBuilder.h"
#import "TGActionSheet.h"
#import "TGChatFolderLinkPreviewViewController.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "RootViewController.h"
#import "TGChatViewController.h"
#import "TGClient+ChatList.h"
#import "TGClient+Notifications.h"
#import "TGFlattenChatList.h"
#import "TGClient+Stories.h"
#import "TGStoryService.h"
#import "TGChatService.h"
#import "TGFriendlyError.h"
#import "TGClient+Files.h"
#import "TGClient+SecretChats.h"
#import "TGFileDownloadService.h"
#import "TGSettingsService.h"
#import "TGChatDerivation.h"
#import "TGChatFolderDerivation.h"
#import "TGFolderListViewController.h"
#import "TGStoryComposer.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGContactsViewController.h"
#import "TGPopupMenu.h"
#import "TGSnackbar.h"
#import "TGSearchViewController.h"
#import "TGSwipeGestureRecognizer.h"
#import "TGEmoji.h"
#import "TGSavedMessagesViewController.h"
#import "TGPreferenceFlags.h"
#import "TGPreferences.h"
#import "UIView+SafeTint.h"
#import "TGDiskCache.h"
#import "TGImageDecode.h"
#import "AppDelegate.h"
#import <QuartzCore/QuartzCore.h>

#import "TGAlertView.h"
#import "TGChatListHelpers.h"
#import "TGChatCell.h"
#import "TGStoriesViewController.h"
#import "TGImageRender.h"
#import "TGContactsService.h"
@implementation TGChatListViewController (Sheets)

- (void)composeTapped:(UIView *)source {
	[self anchorSheetToView:source];
	[self closeOpenSwipeCellAnimated:NO];
	self.sheetItems = @[
		@{@"kind" : @"newMessage", @"title" : TGStr_Compose_NewMessage()},
		@{@"kind" : @"addStory", @"title" : TGStr_StoryFeed_ContextAddStory()},
	];
	[self presentSheetForItemsWithTitle:TGStr_VoiceOver_Navigation_Compose() cancelTitle:TGStr_Common_Cancel()];
}

- (void)presentSheet:(UIActionSheet *)sheet {
	UITabBar *tabBar = [self.tabBarController isKindOfClass:UITabBarController.class]
		? self.tabBarController.tabBar
		: nil;
	if (tabBar && UI_USER_INTERFACE_IDIOM() != UIUserInterfaceIdiomPad)
		[sheet showFromTabBar:tabBar];
	else
		[sheet tg_showFromRect:self.sheetAnchorRect inView:self.view];
}

- (void)anchorSheetToView:(UIView *)view {
	self.sheetAnchorRect = [view convertRect:view.bounds toView:self.view];
}

- (void)anchorSheetToRowAtIndexPath:(NSIndexPath *)path {
	self.sheetAnchorRect = [self.tableView convertRect:[self.tableView rectForRowAtIndexPath:path] toView:self.view];
}

- (void)anchorSheetToRowWithIdentifier:(NSString *)identifier {
	self.sheetAnchorRect = [self.tableView convertRect:[self rectForRowWithIdentifier:identifier] toView:self.view];
}

- (void)presentSheetForItemsWithTitle:(NSString *)title cancelTitle:(NSString *)cancelTitle {
	NSMutableArray *otherTitles = [NSMutableArray array];
	for (NSDictionary *item in self.sheetItems)
		[otherTitles addObject:item[@"title"]];
	NSInteger destructiveButtonIndex, cancelButtonIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:title
					  delegate:self
				   otherTitles:otherTitles
			  destructiveIndex:-1
				   cancelTitle:cancelTitle
		destructiveButtonIndex:&destructiveButtonIndex
			 cancelButtonIndex:&cancelButtonIndex];
	sheet.tag = 1;
	[self presentSheet:sheet];
}

- (void)foldersTapped:(UIView *)source {
	[self anchorSheetToView:source];
	NSArray *folders = [self folderList];

	NSMutableArray *items = [NSMutableArray array];
	[items addObject:@{@"kind" : @"list",
		@"title" : [NSString stringWithFormat:@"%@%@%@",
			(self.folderId == 0 ? @"✓ " : @""),
			TGStr_ChatList_Tabs_AllChats(),
			[self unreadSuffixForList:TGChatListMain]],
		@"folder" : @0}];
	for (TDChatFolderInfo *folder in folders) {
		NSInteger listId = folder.identifier;
		if (!listId)
			continue;
		NSString *name = TGChatFolderTitle(folder);
		[items addObject:@{@"kind" : @"list",
			@"title" : [NSString stringWithFormat:@"%@%@%@",
				(self.folderId == listId ? @"✓ " : @""), name,
				[self unreadSuffixForList:(TGChatListId)listId]],
			@"folder" : @(listId)}];
	}
	[items addObject:@{@"kind" : @"folderLink", @"title" : TGStr_ChatList_AddFolderFromLink()}];
	[items addObject:@{@"kind" : @"editFolders", @"title" : TGStr_ChatList_EditFolders()}];
	self.sheetItems = items;

	NSString *sheetTitle = TGStr_ChatList_ThisAccountHasNoChatFolders();
	if (folders.count)
		sheetTitle = TGStr_ChatListFolder_SelectorTitle();
	[self presentSheetForItemsWithTitle:sheetTitle cancelTitle:TGStr_Common_Cancel()];
}

- (void)listOptionsTapped {
	self.sheetItems = @[
		@{@"kind" : @"markAllRead", @"title" : TGStr_ChatList_Context_MarkAllAsRead()},
	];

	[self presentSheetForItemsWithTitle:[self defaultTitle] cancelTitle:TGStr_Common_Cancel()];
}

- (void)actionsTapped {
	[self closeOpenSwipeCellAnimated:NO];
	if (self.showsArchive) {
		[self archiveOptionsTapped];
		return;
	}
	[self listOptionsTapped];
}

- (void)archiveOptionsTapped {
	self.sheetItems = @[
		@{@"kind" : @"markAllRead", @"title" : TGStr_ChatList_Context_MarkAllAsRead()},
		@{@"kind" : @"archiveSettings", @"title" : TGStr_ChatList_Archive_ContextSettings()},
	];
	[self presentSheetForItemsWithTitle:TGStr_ChatList_ArchivedChatsTitle() cancelTitle:TGStr_Common_Cancel()];
}

- (void)showArchiveSettings {
	__weak typeof(self) weakSelf = self;
	[TGSettingsService archiveSettingsWithCompletion:^(NSDictionary *reply, TDError *error) {
		TGChatListViewController *strongSelf = weakSelf;
		if (!strongSelf || error)
			return;
		strongSelf.archiveSettings = TGReplyDictionary(reply) ?: @{};

		NSArray *keys = @[ @"archiveUnknownSenders", @"keepUnmutedArchived", @"keepFoldersArchived" ];
		NSArray *names = @[ TGStr_ChatList_Archive_ToggleArchiveUnknown(),
			TGStr_ChatList_Archive_ToggleKeepUnmutedArchived(),
			TGStr_ChatList_Archive_ToggleKeepFoldersArchived() ];
		NSMutableArray *items = [NSMutableArray array];
		for (NSInteger i = 0; i < keys.count; i++) {
			BOOL on = [strongSelf.archiveSettings[keys[i]] boolValue];
			[items addObject:@{@"kind" : @"toggleArchive",
				@"key" : keys[i],
				@"title" : [NSString stringWithFormat:@"%@%@",
					(on ? @"✓ " : @""), names[i]]}];
		}
		strongSelf.sheetItems = items;

		[strongSelf presentSheetForItemsWithTitle:TGStr_ChatList_Archive_ContextSettings() cancelTitle:TGStr_Common_Done()];
	}];
}

- (void)actionSheet:(UIActionSheet *)sheet didDismissWithButtonIndex:(NSInteger)index {
	if (sheet.tag == 2) {
		if (index == sheet.cancelButtonIndex) {
			self.chatPendingDeleteChoice = nil;
			return;
		}
		[self runChatDeleteChoiceAtIndex:index];
		return;
	}

	if (index == sheet.cancelButtonIndex)
		return;
	if (index < 0 || index >= (NSInteger)self.sheetItems.count)
		return;

	NSDictionary *item = self.sheetItems[index];
	NSString *kind = item[@"kind"];

	if ([kind isEqualToString:@"list"]) {
		[self showFolderFromSheetItem:item];
	} else if ([kind isEqualToString:@"markAllRead"]) {
		[self markCurrentListAsRead];
	} else if ([kind isEqualToString:@"editFolders"]) {
		[self openFolderManagement];
	} else if ([kind isEqualToString:@"newMessage"]) {
		[self startNewMessage];
	} else if ([kind isEqualToString:@"addStory"]) {
		[self addStory];
	} else if ([kind isEqualToString:@"folderLink"]) {
		[self askFolderInviteLink];
	} else if ([kind isEqualToString:@"archiveSettings"]) {
		[self showArchiveSettings];
	} else if ([kind isEqualToString:@"toggleArchive"]) {
		[self toggleArchiveSettingWithKey:item[@"key"]];
	}
}

- (void)toggleArchiveSettingWithKey:(NSString *)key {
	static NSDictionary *flags = nil;
	if (!flags)
		flags = @{@"archiveUnknownSenders" : @(TGArchiveChatListFlagUnknownSenders),
			@"keepUnmutedArchived" : @(TGArchiveChatListFlagUnmutedChats),
			@"keepFoldersArchived" : @(TGArchiveChatListFlagFolderChats)};
	NSNumber *flag = flags[key];
	if (!flag)
		return;

	BOOL on = ![self.archiveSettings[key] boolValue];
	__weak typeof(self) weakSelf = self;
	[TGSettingsService setArchiveChatListFlag:(TGArchiveChatListFlag)flag.integerValue on:on
								   completion:^(TDError *error) {
									   TGChatListViewController *strongSelf = weakSelf;
									   if (!strongSelf)
										   return;
									   if (error)
										   [[[TGAlertView alloc] initWithTitle:@"" message:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError()) delegate:nil cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil] show];
									   [strongSelf showArchiveSettings];
								   }];
}

@end
