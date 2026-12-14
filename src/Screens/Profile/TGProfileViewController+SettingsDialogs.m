#import "TDLib.h"
#import "TGGroupInfo.h"
#import "TGListBackground.h"
#import "TGBusinessOpenState.h"
#import "TGBusinessOpeningDay.h"
#import "TGProfileViewController.h"
#import "TGProfileViewControllerInternal.h"
#import "TGProfileButtonsCell.h"
#import "TGProfilePermissionsController.h"
#import "TGProfileStatisticsViewController.h"
#import "TGProfileBoostsViewController.h"
#import "TGProfileCommonGroupsController.h"
#import "TGProfileLinkJoinsController.h"
#import "TGSupergroupUsernamesViewController.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGProfileService.h"
#import "TGContactsService.h"
#import "TGSecretChatService.h"
#import "TGFlattenContacts.h"
#import "TGFileDownloadService.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGPopupMenu.h"
#import "TGActionSheet.h"
#import "TGDirectMessagesViewController.h"
#import "TGDirectMessagesSettingsViewController.h"
#import "TGForwardPicker.h"
#import "UIView+SafeTint.h"
#import "TGImageDecode.h"
#import "TGGroupCallViewController.h"
#import "TGChatBackgroundViewController.h"
#import "TGChatThemeViewController.h"
#import "TGGroupMembersViewController.h"
#import "TGInviteLinksViewController.h"
#import "TGChatEventsViewController.h"
#import "TGChatViewController.h"
#import "TGContactsViewController.h"
#import "TGStoriesViewController.h"
#import "TGLazyFramework.h"
#import <AVFoundation/AVFoundation.h>
#import <AddressBook/AddressBook.h>
#import <ImageIO/ImageIO.h>
#import <QuartzCore/QuartzCore.h>
#import <CoreText/CoreText.h>
#import "TGEmoji.h"
#import "TGDateLabel.h"
#import "TGDateUtils.h"
#import "TGAlertView.h"
#import "TGActionSheetIndexBuilder.h"
#import "TGImageRender.h"
#import "TGProfileViewControllerDirectMessagesCategories.h"

@implementation TGProfileViewController (SettingsDialogs)

- (void)showUnrestrictBoostActions {
	NSMutableArray *titles = [NSMutableArray arrayWithObject:TGStr_PrivacySettings_PasscodeOff()];
	for (NSInteger count = 1; count <= 8; count++)
		[titles addObject:TGStr_GroupInfo_Permissions_BoostCount(count)];
	NSInteger cancelIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:TGStr_GroupInfo_Permissions_DontRestrictBoostersInfo()
					  delegate:self
				   otherTitles:titles
			  destructiveIndex:-1
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:NULL
			 cancelButtonIndex:&cancelIndex];
	sheet.tag = 95;
	[sheet tg_showFromRect:CGRectMake(CGRectGetMidX(self.view.bounds), CGRectGetMidY(self.view.bounds), 1, 1) inView:self.view];
}

- (void)showChannelMainProfileTabActions {
	NSInteger cancelIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:TGStr_Profile_WhichTabDoesThisChannelS()
					  delegate:self
				   otherTitles:@[ TGStr_ChatList_Search_FilterGlobalPosts(),
					   TGStr_PeerInfo_PaneGifts() ]
			  destructiveIndex:-1
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:NULL
			 cancelButtonIndex:&cancelIndex];
	sheet.tag = 98;
	[sheet tg_showFromRect:CGRectMake(CGRectGetMidX(self.view.bounds), CGRectGetMidY(self.view.bounds), 1, 1) inView:self.view];
}

- (void)promptForChatTitle {
	UIAlertView *rename = [[TGAlertView alloc]
			initWithTitle:nil
				  message:(self.channelChat ? TGStr_GroupInfo_ChannelListNamePlaceholder() : TGStr_GroupInfo_GroupNamePlaceholder())
		delegate:self
		cancelButtonTitle:TGStr_Common_Cancel()
		otherButtonTitles:TGStr_Common_Done(), nil];
	rename.tag = 73;
	if ([rename respondsToSelector:@selector(setAlertViewStyle:)]) {
		rename.alertViewStyle = UIAlertViewStylePlainTextInput;
		[rename textFieldAtIndex:0].text = TGProfileText(self.name);
	}
	[rename show];
}

- (void)showChatPhotoActions {
	NSInteger cancelIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:nil
					  delegate:self
				   otherTitles:@[ TGStr_Common_ChoosePhoto(),
					   TGStr_UserInfo_RemoveCustomPhoto() ]
			  destructiveIndex:-1
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:NULL
			 cancelButtonIndex:&cancelIndex];
	sheet.tag = 87;
	[sheet tg_showFromRect:CGRectMake(CGRectGetMidX(self.view.bounds), CGRectGetMidY(self.view.bounds), 1, 1) inView:self.view];
}

- (void)promptForChatDescription {
	UIAlertView *editor = [[TGAlertView alloc]
			initWithTitle:nil
				  message:TGStr_Channel_Edit_AboutItem()
				 delegate:self
		cancelButtonTitle:TGStr_Common_Cancel()
		otherButtonTitles:TGStr_Common_Done(), nil];
	editor.tag = 91;
	if ([editor respondsToSelector:@selector(setAlertViewStyle:)]) {
		editor.alertViewStyle = UIAlertViewStylePlainTextInput;
		[editor textFieldAtIndex:0].text = self.chatDescription;
	}
	[editor show];
}

- (void)promptForStickerSet {
	UIAlertView *editor = [[TGAlertView alloc]
			initWithTitle:nil
				  message:TGStr_StickerPack_EditName_Title()
				 delegate:self
		cancelButtonTitle:TGStr_Common_Cancel()
		otherButtonTitles:TGStr_Common_Done(), nil];
	editor.tag = 90;
	if ([editor respondsToSelector:@selector(setAlertViewStyle:)])
		editor.alertViewStyle = UIAlertViewStylePlainTextInput;
	[editor show];
}

- (void)confirmUpgradeToSupergroup {
	TGAlertView *confirm = [TGAlertView alloc];
	confirm = [confirm initWithTitle:TGStr_GroupInfo_UpgradeButton()
							 message:TGStr_ConvertToSupergroup_HelpText()
							delegate:self
				   cancelButtonTitle:TGStr_Common_Cancel()
				   otherButtonTitles:TGStr_Gift_Upgrade_Upgrade(), nil];
	confirm.tag = 88;
	[confirm show];
}

- (void)confirmConvertToBroadcast {
	NSInteger cancelIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:TGStr_BroadcastGroups_ConfirmationAlert_Text()
					  delegate:self
				   otherTitles:@[ TGStr_GroupInfo_Permissions_BroadcastConvert() ]
			  destructiveIndex:0
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:NULL
			 cancelButtonIndex:&cancelIndex];
	sheet.tag = 89;
	[sheet tg_showFromRect:CGRectMake(CGRectGetMidX(self.view.bounds), CGRectGetMidY(self.view.bounds), 1, 1) inView:self.view];
}

- (void)confirmForumModeChange {
	if (self.forumChat) {
		[self setForumMode:NO];
		return;
	}
	TGAlertView *confirm = [TGAlertView alloc];
	confirm = [confirm initWithTitle:TGStr_ChatList_Search_FilterTopics()
							 message:TGStr_PeerInfo_Topics_EnableTopicsInfo()
							delegate:self
				   cancelButtonTitle:TGStr_Common_Cancel()
				   otherButtonTitles:TGStr_PeerInfo_Topics_EnableTopics(), nil];
	confirm.tag = 93;
	[confirm show];
}

- (void)showChatHistoryActions {
	NSInteger cancelIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:TGStr_GroupInfo_GroupHistory()
					  delegate:self
				   otherTitles:@[ TGStr_GroupInfo_GroupHistoryVisible(),
					   TGStr_GroupInfo_GroupHistoryHidden() ]
			  destructiveIndex:-1
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:NULL
			 cancelButtonIndex:&cancelIndex];
	sheet.tag = 79;
	[sheet tg_showFromRect:CGRectMake(CGRectGetMidX(self.view.bounds), CGRectGetMidY(self.view.bounds), 1, 1) inView:self.view];
}

- (void)showSlowModeActions {
	NSArray *presets = [TGProfileService slowModePresets];
	NSMutableArray *titles = [NSMutableArray array];
	for (id preset in presets) {
		NSInteger seconds = [preset isKindOfClass:[NSNumber class]]
			? [preset integerValue]
			: 0;
		[titles addObject:[self slowModeTitle:seconds]];
	}
	NSInteger cancelIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:TGStr_GroupInfo_Permissions_SlowmodeHeader()
					  delegate:self
				   otherTitles:titles
			  destructiveIndex:-1
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:NULL
			 cancelButtonIndex:&cancelIndex];
	sheet.tag = 74;
	[sheet tg_showFromRect:CGRectMake(CGRectGetMidX(self.view.bounds), CGRectGetMidY(self.view.bounds), 1, 1) inView:self.view];
}

- (void)editNote {
	UIAlertView *alert = [[TGAlertView alloc]
			initWithTitle:nil
				  message:TGStr_PeerInfo_AddNotesPlaceholder()
				 delegate:self
		cancelButtonTitle:TGStr_Common_Cancel()
		otherButtonTitles:TGStr_Common_Done(), nil];
	alert.tag = 81;
	if ([alert respondsToSelector:@selector(setAlertViewStyle:)]) {
		alert.alertViewStyle = UIAlertViewStylePlainTextInput;
		[alert textFieldAtIndex:0].text = self.profileNote;
	}
	[alert show];
}

@end
