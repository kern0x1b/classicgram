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
#import "TGSearchViewController.h"
#import "TGSwipeGestureRecognizer.h"
#import "TGEmoji.h"
#import "TGSavedMessagesViewController.h"
#import "TGPreferenceFlags.h"
#import "TGPreferences.h"
#import "UIView+SafeTint.h"
#import "TGDiskCache.h"
#import "TGImageDecode.h"
#import <QuartzCore/QuartzCore.h>

#import "TGAlertView.h"
#import "TGChatListHelpers.h"
#import "TGChatCell.h"
#import "TGStoriesViewController.h"
#import "TGImageRender.h"
#import "TGContactsService.h"
#import "TGFolderService.h"
#import "TGFolderEditorViewController.h"
#import "TGChatIdPickerViewController.h"
#import "TGChatListViewController+Folders.h"
@implementation TGChatListViewController (Folders)

- (UIView *)folderStripWithWidth:(CGFloat)width top:(CGFloat)top {
	TGChatListFolderStrip *strip = [[TGChatListFolderStrip alloc] initWithWidth:width
																		   top:top
																	   entries:[self folderStripEntries]
																	selectedListId:self.folderId];
	strip.delegate = self;
	return strip;
}

- (NSArray *)folderStripEntries {
	NSMutableArray *entries = [NSMutableArray array];
	[entries addObject:[self folderStripEntryWithTitle:TGStr_ChatList_Tabs_AllChats() folder:@0]];
	for (TDChatFolderInfo *folder in [self folderList]) {
		[entries addObject:[self folderStripEntryWithTitle:TGChatFolderTitle(folder) folder:@(folder.identifier)]];
	}
	return entries;
}

- (NSDictionary *)folderStripEntryWithTitle:(NSString *)title folder:(NSNumber *)folder {
	NSInteger listId = [folder integerValue];
	return @{@"caption" : [title stringByAppendingString:
				[self unreadSuffixForList:(TGChatListId)(listId ?: TGChatListMain)]],
		@"folder" : folder};
}

- (void)folderStrip:(TGChatListFolderStrip *)strip didSelectListId:(NSInteger)listId {
	if (self.folderId == listId)
		return;
	self.folderId = listId;
	self.folderLimit = 60;
	[self applyTitleView];
	[self rebuildTableHeader];
	[self reload];
}

- (void)folderStrip:(TGChatListFolderStrip *)strip didHoldListId:(NSInteger)listId anchor:(CGRect)anchor {
	UIView *host = self.navigationController.view ?: self.view;
	CGRect hostAnchor = [strip convertRect:anchor toView:host];
	CGPoint where = CGPointMake(CGRectGetMidX(hostAnchor), CGRectGetMaxY(hostAnchor));

	NSArray *items = @[
		@{@"title" : TGStr_ChatList_Context_MarkAllAsRead(), @"icon" : @"chat"},
		@{@"title" : TGStr_ChatList_AddFolderFromLink(), @"icon" : @"folder"},
		@{@"title" : TGStr_ChatList_EditFolders(), @"icon" : @"folder"},
	];
	__weak typeof(self) weakSelf = self;
	[TGPopupMenu showItems:items atPoint:where inView:host
				  onChoice:^(NSInteger choice, NSString *title) {
					  TGChatListViewController *strongSelf = weakSelf;
					  if (!strongSelf)
						  return;
					  if (choice == 0) {
						  [TGChatService markListAsRead:(TGChatListId)listId completion:^(TDError *error) {
							  TGChatListViewController *innerSelf = weakSelf;
							  if (!innerSelf)
								  return;
							  if (error) {
								  [[[TGAlertView alloc] initWithTitle:TGStr_Error_ChatList_MarkAsRead() message:nil delegate:nil cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil] show];
								  return;
							  }
							  [innerSelf reload];
						  }];
					  } else if (choice == 1) {
						  [strongSelf askFolderInviteLink];
					  } else if (choice == 2) {
						  [strongSelf openFolderManagement];
					  }
				  }];
}

- (NSString *)folderStripCaptions {
	NSMutableString *out = [NSMutableString string];
	for (NSDictionary *entry in [self folderStripEntries]) {
		NSInteger listId = [entry[@"folder"] integerValue];
		[out appendFormat:@"%ld=%@;", (long)listId,
			[self unreadSuffixForList:(TGChatListId)(listId ?: TGChatListMain)]];
	}
	return out;
}


- (void)askFolderInviteLink {
	TGAlertView *alert = [TGAlertView alloc];
	alert = [alert initWithTitle:TGStr_ChatList_AddFolder()
						 message:TGStr_ChatListFolder_PasteLink()
						delegate:self
			   cancelButtonTitle:TGStr_Common_Cancel()
			   otherButtonTitles:TGStr_ChatListFolder_Check(), nil];
	alert.alertViewStyle = UIAlertViewStylePlainTextInput;
	UITextField *field = [alert textFieldAtIndex:0];
	field.keyboardType = UIKeyboardTypeURL;
	field.autocapitalizationType = UITextAutocapitalizationTypeNone;
	field.autocorrectionType = UITextAutocorrectionTypeNo;
	alert.tag = 21;
	[alert show];
}

- (void)checkFolderInviteLink:(NSString *)link {
	[TGChatFolderLinkPreviewViewController presentForInviteLink:link
									   fromNavigationController:self.navigationController];
}

- (void)showFolderFromSheetItem:(NSDictionary *)item {
	self.folderId = [item[@"folder"] integerValue];
	self.folderLimit = 60;
	[self applyTitleView];
	[self rebuildTableHeader];
	[self reload];
}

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
	for (TDChatFolderInfo *folder in [self folderList])
		if (folder.identifier == folderId)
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
