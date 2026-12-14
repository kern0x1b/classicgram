#import "TDLib.h"
#import "TGNotificationCatalog.h"
#import "TGUnreadSummaryKey.h"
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
#import "TGActionsMenu.h"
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
	for (id entry in [self folderList]) {
		NSDictionary *folder = TGReplyDictionary(entry);
		NSNumber *listId = [folder[@"id"] isKindOfClass:[NSNumber class]] ? folder[@"id"] : @0;
		NSString *title = TGReplyString(folder[@"title"]) ?: TGStr_ChatListFolder_DefaultTitle();
		[entries addObject:[self folderStripEntryWithTitle:title folder:listId]];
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
								  [TGSnackbar showInView:innerSelf.navigationController.view
													text:TGStr_ChatList_Context_MarkAsReadFailed()
												 seconds:2
												onCommit:nil];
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

@end
